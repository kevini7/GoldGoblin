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
    local age=n.harvest and at-n.harvest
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

function AI.predict(state,x,key,base)
    -- Beta-Bernoulli estimates shrink sparse contexts toward the zone rate.
    local prior=(state.wins+2)/(state.trained+4)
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
