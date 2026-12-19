local G=GoldGoblin
local AI=G.AI
local cache={}

function AI.invalidate()
    cache={}
end

local function add(t,k,v)
    local b=t[k] or {wins=0,total=0}
    t[k]=b
    b.total=b.total+1
    if v.ok then b.wins=b.wins+1 end
end

-- Only evaluated stops supply availability rates. Incidental loot has no
-- corresponding missed checks and would introduce a selection bias.
local function history(map,kind)
    local key=map..kind
    if cache[key] then return cache[key] end
    local h={other={},here={},travel=0,missTime=0,recent={}}
    for zone,nodes in pairs(G.db.nodes or {}) do
        for _,n in ipairs(nodes) do
            if n.kind==kind then
                for _,v in ipairs(n.visits or {}) do
                    if v.routed then
                        local t=zone==map and h.here or h.other
                        add(t,"all",v)
                        if v.id then add(t,v.id,v) end
                        if v.near then add(t,"near",v) end
                        if v.age and v.age<=900 then add(t,"return"..math.floor(v.age/180),v) end
                        if zone==map then
                            h.travel=h.travel+(v.travel or 0)
                            if not v.ok then h.missTime=h.missTime+(v.travel or 0) end
                            h.recent[#h.recent+1]=v
                        end
                    end
                end
            end
        end
    end
    table.sort(h.recent,function(a,b) return a.at>b.at end)
    h.recovery=G.recoveryHistory(G.db.nodes and G.db.nodes[map] or {},kind)
    cache[key]=h
    return h
end

local function rate(b,prior,strength)
    if not b then return prior end
    return (b.wins+strength*prior)/(b.total+strength)
end

function AI.conditions(map,kind,now)
    local h=history(map,kind)
    local b=h.here.all
    local dry=#h.recent>=6 and now-h.recent[6].at<=600
    for i=1,math.min(6,#h.recent) do
        if h.recent[i].ok then dry=false end
    end
    return h,dry,b and b.total or 0,b and b.wins or 0
end

function AI.adjust(map,n,now,near,count,estimates)
    local h,dry=AI.conditions(map,n.kind,now)
    local global=rate(h.other.all,.5,8)
    local resource=rate(h.other[n.id],global,12)
    local zone=rate(h.here.all,resource,20)
    local prior=rate(h.here[n.id],zone,10)
    -- Replace the neutral prior more strongly when the node is unfamiliar.
    local weight=4/(6+count)
    local factor=1
    if near and h.here.near and h.here.near.total>=5 and rate(h.here.near,zone,8)<zone then
        local recent=rate(h.here.near,rate(h.other.near,zone,10),8)
        factor=math.max(.55,math.min(1,recent/math.max(.05,zone)))
    end
    local depleted=math.max(n.harvest or 0,n.takenAt or 0)
    if depleted>0 and now>=depleted and now-depleted<=900 then
        local k="return"..math.floor((now-depleted)/180)
        local recovery=rate(h.here[k],rate(h.other[k],zone,12),8)
        factor=factor*math.max(.65,math.min(1.15,recovery/math.max(.05,zone)))
    end
    if dry then factor=factor*.85 end
    local state=AI.state(map,n.kind)
    local miss=G.recentMiss(n)
    local correction=state.correction or {}
    for _,key in ipairs({"baseline","bayes","logistic"}) do
        local raw=estimates[key]
        estimates[key]=math.min(.99,math.max(.01,(raw*(1-weight)+prior*weight+math.max(-.15,math.min(.15,correction[key] or 0))*.5)*factor))
        if miss then estimates[key]=G.recoveryChance(h.recovery,now-miss,estimates[key]) end
    end
end

function G.discoveryStats(map,filter)
    local known,confirmed,checked=0,0,0
    for _,n in ipairs(G.db.nodes and G.db.nodes[map] or {}) do
        if filter=="All" or filter==n.kind then
            known=known+1
            if n.verified then confirmed=confirmed+1 end
            if n.visits and #n.visits>0 then checked=checked+1 end
        end
    end
    return known,confirmed,math.floor(100*checked/math.max(1,known))
end
