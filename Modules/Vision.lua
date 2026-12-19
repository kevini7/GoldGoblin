local G=GoldGoblin
function G.resetCast() G.pendingGather=nil end
local function position()
    local map=C_Map.GetBestMapForUnit("player")
    local p=map and C_Map.GetPlayerMapPosition(map,"player")
    if not p then return end
    local x,y=p:GetXY()
    if x and y and x>=0 and x<=1 and y>=0 and y<=1 and x+y>0 then
        return map,x,y
    end
end
function G.position()
    if not C_Map then return end
    local ok,map,x,y=pcall(position)
    if ok then return map,x,y end
end

local function distance(a,x,y)
    return (a.x-x)^2+(a.y-y)^2
end
function G.mark(kind,id,quantity)
    local map,x,y=G.position()
    if not map then
        G.record("Vision","no coordinates",kind)
        return false
    end
    G.db.nodes=G.db.nodes or {}
    local nodes=G.db.nodes[map] or {}
    G.db.nodes[map]=nodes
    local now=time()
    local node
    for _,n in ipairs(nodes) do
        if n.kind==kind and distance(n,x,y)<.004^2 then node=n break end
    end
    if not node then
        node={x=x,y=y,kind=kind,count=0}
        nodes[#nodes+1]=node
    end
    node.id=id or node.id
    -- Multiple strikes of the same vein are one visit.
    if not node.last or now-node.last>=60 then
        node.count=node.count+1
        node.last=now
    end
    if id then
        node.units=(node.units or 0)+(quantity or 1)
        if not node.harvest or now-node.harvest>=60 then
            node.hits=(node.hits or 0)+1
            if node.harvest and now-node.harvest<=3600 then
                node.repeatTime=math.min(node.repeatTime or math.huge,now-node.harvest)
            end
        end
        node.harvest=now
        node.emptyUntil=nil
        G.visit(map,node,x,y)
    end
    G.record("Vision",kind,id or "manual",map,string.format("%.2f %.2f",100*x,100*y))
    return true
end

local spells={[2366]="Herb",[2368]="Herb",[3570]="Herb",[11993]="Herb",
    [2575]="Ore",[2576]="Ore",[3564]="Ore",[10248]="Ore"}
local ores={}
for _,id in ipairs({2770,2771,2772,2775,2776,3858,7911,10620}) do ores[id]=true end
local herbs={}
for _,id in ipairs({765,785,2447,2449,2450,2453,3355,3356,3357,3358,3369,3818,3819,
    3820,3821,4625,8831,8836,8838,8839,8845,8846,13463,13464,13465,13466,13467,13468}) do herbs[id]=true end
function G.gatherCast(unit,spell)
    if unit~="player" or not G.current or not G.current.last then return end
    local kind=spells[spell]
    if kind then G.pendingGather={session=G.current,kind=kind,at=GetTime()} end
end
function G.gatherLoot(id,quantity)
    local kind=ores[id] and "Ore" or herbs[id] and "Herb"
    if not kind or G.db.visionOff then return end
    if not G.pendingGather or G.pendingGather.session~=G.current or G.pendingGather.kind~=kind or GetTime()-G.pendingGather.at>8 then
        G.record("Vision","unmatched loot",id)
        return
    end
    G.resetCast()
    return G.mark(kind,id,quantity)
end

-- Earlier builds saved manual and automatic marks together. Only confirmed
-- harvests start a wait. A short return is a proxy for availability.
function G.readyAt(n)
    local interval=math.max(120,math.min(n.repeatTime or 300,900))
    return math.max(n.foundUntil or 0,n.emptyUntil or 0,n.harvest and n.harvest+interval or 0)
end

local function weight(n,prices)
    local id=n.id
    if id and not prices[id] then prices[id]=G.estimate(id) or 0 end
    local hits=n.hits or 0
    local yield=hits>0 and n.units/hits or 1
    local value=(prices[id] or 0)*yield
    local successes=hits+(n.reports or 0)
    local reliability=(successes+2)/(successes+(n.misses or 0)+2)
    return math.sqrt(100+value)*reliability
end

-- Five suggestions fit on screen. Navigation requests a fresh stop after
-- every decision, so the preview length never limits the circuit.
function G.route(map,x,y,filter,skip,limit)
    local w,h=G.mapSize(map)
    local pool,route,prices={},{},{}
    local now,count,earliest=time(),0,nil
    for _,n in ipairs(G.db.nodes and G.db.nodes[map] or {}) do
        if filter=="All" or filter==n.kind then
            count=count+1
            local ready=math.max(G.readyAt(n),skip and skip[n] or 0)
            if ready<=now then
                pool[#pool+1]={node=n,weight=weight(n,prices)}
            elseif not earliest or ready<earliest then earliest=ready end
        end
    end
    while #pool>0 and #route<(limit or 5) do
        local best,score
        for i,candidate in ipairs(pool) do
            local n=candidate.node
            local yards=math.sqrt(((n.x-x)*(w or 3000))^2+((n.y-y)*(h or 2000))^2)
            local rank=candidate.weight/(50+yards)
            if not score or rank>score then best,score=i,rank end
        end
        local n=table.remove(pool,best).node
        route[#route+1]=n
        x,y=n.x,n.y
    end
    return route,count,earliest
end

function G.circuitStats(zone)
    local totals={}
    for _,s in ipairs(G.db.history) do
        local b=s.zones[zone]
        if s.circuit and b and b.seconds>0 then
            local t=totals[s.circuit] or {seconds=0,value=0,runs=0}
            totals[s.circuit]=t
            t.seconds=t.seconds+b.seconds
            t.value=t.value+b.value
            t.runs=t.runs+1
        end
    end
    local best,qualified=nil,0
    for _,key in ipairs({"A","B","C"}) do
        local t=totals[key]
        if t and t.seconds>=600 then
            qualified=qualified+1
            if not best or t.value/t.seconds>totals[best].value/totals[best].seconds then best=key end
        end
    end
    return totals,qualified>=2 and best or nil
end
