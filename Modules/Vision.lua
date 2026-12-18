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
function G.mark(kind,id)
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
        if node.last and now-node.last<=3600 then
            node.interval=math.min(node.interval or math.huge,now-node.last)
        end
        node.count=node.count+1
        node.last=now
    end
    if id then G.visit(map,node,x,y) end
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
function G.gatherLoot(id)
    local kind=ores[id] and "Ore" or herbs[id] and "Herb"
    if not kind or G.db.visionOff then return end
    if not G.pendingGather or G.pendingGather.session~=G.current or G.pendingGather.kind~=kind or GetTime()-G.pendingGather.at>8 then
        G.record("Vision","unmatched loot",id)
        return
    end
    G.resetCast()
    G.mark(kind,id)
end

-- Rank stops by straight-line yards when the zone dimensions are available.
function G.route(map,x,y,filter)
    local pool,route={},{}
    local w,h=G.mapSize(map)
    local function cost(n)
        if not w then return distance(n,x,y) end
        return ((n.x-x)*w)^2+((n.y-y)*h)^2
    end
    for _,n in ipairs(G.db.nodes and G.db.nodes[map] or {}) do
        if filter=="All" or n.kind==filter then pool[#pool+1]=n end
    end
    local count=#pool
    while #pool>0 and #route<5 do
        local best=1
        for i,n in ipairs(pool) do
            if cost(n)<cost(pool[best]) then best=i end
        end
        local n=table.remove(pool,best)
        route[#route+1]=n
        x,y=n.x,n.y
    end
    return route,count
end
