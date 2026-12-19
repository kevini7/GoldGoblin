local G=GoldGoblin
local AI={}
G.AI=AI

-- One small model per map and profession, shared across the account.
function AI.state(map,kind)
    local db=G.db
    db.learning=db.learning or {}
    db.learning[map]=db.learning[map] or {}
    local zone=db.learning[map]
    if not zone[kind] then
        zone[kind]={trained=0,wins=0,buckets={},weights={},scores={},checked=0}
    end
    zone[kind].kind=kind
    return zone[kind]
end

local function band(age)
    if not age or age>3600 then return "unknown" end
    return age<300 and "early" or age<600 and "middle" or "late"
end

-- Inputs must be available at decision time. Price and quantity are used
-- separately for route value, never as evidence that a plant exists.
function AI.features(n,at,hour,day,near,base)
    local empty=n.lastEmpty
    if not empty then
        local visits=n.visits or {}
        for i=#visits,1,-1 do
            if not visits[i].ok then empty=visits[i].at break end
        end
    end
    if empty and n.takenAt and empty<=n.takenAt then empty=nil end
    local depleted=math.max(n.harvest or 0,n.takenAt or 0)
    local age=depleted>0 and at-depleted or nil
    local miss=empty and at-empty
    local bucket=band(age).."/"..band(miss)..(near and "/near" or "/alone")
    local x={
        bias=1,history=2*base-1,nearby=near and 1 or 0,
        ["hour"..hour]=1,["day"..day]=1,["resource"..(n.id or 0)]=1,
        ["cell"..math.floor(n.x*10).."/"..math.floor(n.y*10)]=1,
        [bucket]=1
    }
    return x,bucket,miss
end

function AI.predict(state,x,key,base,id)
    -- Beta-Bernoulli estimates shrink sparse contexts toward the zone rate.
    local prior=(state.wins+2)/(state.trained+4)
    if id then prior=AI.prior(state,id,prior) end
    local b=state.buckets[key]
    local context=b and (b.wins+8*prior)/(b.total+8) or prior
    local bayes=(context+base)/2
    local z=0
    for k,value in pairs(x) do z=z+value*(state.weights[k] or 0) end
    local logistic=1/(1+math.exp(-math.max(-20,math.min(z,20))))
    return {baseline=base,bayes=bayes,logistic=logistic}
end

function AI.train(state,x,key,probability,y)
    local b=state.buckets[key] or {total=0,wins=0}
    state.buckets[key]=b
    b.total=b.total+1
    b.wins=b.wins+y
    local rate=.08/math.sqrt(1+state.trained/500)
    for k,value in pairs(x) do
        local w=state.weights[k] or 0
        state.weights[k]=w+rate*((y-probability)*value-.002*w)
    end
    state.trained=state.trained+1
    state.wins=state.wins+y
end

local function increment(t,id,y)
    local r=t[id] or {total=0,wins=0}
    t[id]=r
    r.total=r.total+1
    r.wins=r.wins+y
end

function AI.resourceVisit(state,kind,id,y)
    if not id then return end
    state.resources=state.resources or {}
    increment(state.resources,id,y)
    increment(G.db.sharedResources[kind],id,y)
end

-- Exclude the current map when borrowing evidence. Local observations
-- gradually displace the other zones' prior for the same item.
function AI.prior(state,id,zoneRate)
    local shared=G.db.sharedResources[state.kind]
    local all=shared and shared[id]
    if not all then return zoneRate end
    local here=state.resources and state.resources[id]
    local localCount=here and here.total or 0
    local localWins=here and here.wins or 0
    local otherCount=all.total-localCount
    local otherRate=(all.wins-localWins+8*zoneRate)/(otherCount+8)
    return (localWins+8*otherRate)/(localCount+8)
end

function AI.routeValue(value,samples,p)
    local mode=G.db.routeMode
    if mode=="Profit" then return value end
    local uncertainty=4*p*(1-p)
    local bonus=(.5+.5*uncertainty)/math.sqrt(samples+1)
    if mode=="Research" then return math.sqrt(value+1)*(1+4*bonus) end
    return value*(1+.3*bonus)
end
