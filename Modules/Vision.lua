local G=GoldGoblin
function G.resetCast() G.pendingGather=nil G.bonusLink=nil end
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
    local best=.004^2
    for _,n in ipairs(nodes) do
        if n.kind==kind then
            local d=distance(n,x,y)
            if d<best then node,best=n,d end
        end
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
        G.observe(map,node,"Gather",quantity or 1,now)
        node.units=(node.units or 0)+(quantity or 1)
        if not node.harvest or now-node.harvest>=60 then
            node.hits=(node.hits or 0)+1
            if node.harvest and (not node.takenAt or node.takenAt<node.harvest) and now-node.harvest<=3600 then
                node.repeatTime=math.min(node.repeatTime or math.huge,now-node.harvest)
            end
        end
        node.harvest=now
        node.emptyUntil=nil
        node.takenUntil=nil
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
function G.canGather()
    if G.db.visionOff then return false end
    if G.current then return not not G.current.last end
    return G.db.alwaysLearn
end
function G.gatherCast(unit,spell)
    if unit~="player" or not G.canGather() then return end
    local kind=spells[spell]
    if kind then G.bonusLink=nil G.pendingGather={session=G.current,kind=kind,at=GetTime()} end
end
function G.gatherLoot(id,quantity)
    local kind=ores[id] and "Ore" or herbs[id] and "Herb"
    if not kind or not G.canGather() then return end
    if not G.pendingGather or G.pendingGather.session~=G.current or G.pendingGather.kind~=kind or GetTime()-G.pendingGather.at>8 then
        G.record("Vision","unmatched loot",id)
        return
    end
    local bonus=G.pendingGather.bonus
    G.resetCast()
    G.bonusSample(id,bonus)
    return G.mark(kind,id,quantity)
end

-- Earlier builds saved manual and automatic marks together. Only confirmed
-- harvests start a wait. A short return is a proxy for availability.
function G.readyAt(n)
    local interval=G.waitFor(n)
    return math.max(n.foundUntil or 0,n.emptyUntil or 0,n.takenUntil or 0,n.harvest and n.harvest+interval or 0)
end

-- Compare expected copper per second over two stops. Restrict the
-- lookahead to the best direct candidates to bound the cost on dense maps.
local function choose(pool,x,y,w,h)
    local function travel(a,b,n)
        return 6+math.sqrt(((n.x-a)*w)^2+((n.y-b)*h)^2)/7
    end
    local shortlist={}
    for i,c in ipairs(pool) do
        c.seconds=travel(x,y,c.node)
        c.rate=c.value/c.seconds
        local j=#shortlist+1
        while j>1 and pool[shortlist[j-1]].rate<c.rate do j=j-1 end
        if j<=12 then
            table.insert(shortlist,j,i)
            shortlist[13]=nil
        end
    end
    local best,score
    for _,i in ipairs(shortlist) do
        local c=pool[i]
        local nextRate=0
        for _,j in ipairs(shortlist) do
            if i~=j then
                local other=pool[j]
                local seconds=c.seconds+travel(c.node.x,c.node.y,other.node)
                nextRate=math.max(nextRate,(c.value+other.value)/seconds)
            end
        end
        local rank=.65*c.rate+.35*nextRate
        if not best or rank>score then best,score=i,rank end
    end
    return best
end

-- Five suggestions fit on screen. Navigation requests a fresh stop after
-- every decision, so the preview length never limits the circuit.
function G.route(map,x,y,filter,skip,limit)
    local w,h=G.mapSize(map)
    local pool,route={},{}
    local model=G.model(map)
    local now,count,earliest=time(),0,nil
    local plan={seconds=0,value=0,priced=0}
    for _,n in ipairs(G.db.nodes and G.db.nodes[map] or {}) do
        if filter=="All" or filter==n.kind then
            count=count+1
            local ready=math.max(G.readyAt(n),skip and skip[n] or 0)
            if ready<=now then
                local p,samples,expected,_,estimates=model(n)
                -- Preserve a small exploration budget for unknown prices.
                local value=expected or 50*p
                if samples==0 then
                    local hits=(n.hits or 0)+(n.reports or 0)
                    value=value*2*(hits+2)/(hits+(n.misses or 0)+4)
                end
                if n.imported and not n.verified then value=value*.65 end
                -- Exploration changes ranking only.
                if G.db.routeMode=="Discovery" then
                    -- Short routes through unchecked spots, with a modest price preference.
                    value=(samples==0 and 5 or 1/math.sqrt(samples))*(1+math.log(1+value))*p
                else
                    value=G.AI.routeValue(value,samples,p)
                end
                local miss=G.recentMiss(n)
                if miss and now-miss<=180 and ((n.x-x)*(w or 3000))^2+((n.y-y)*(h or 2000))^2<=120^2 then
                    value=value*1.15
                end
                pool[#pool+1]={node=n,value=value,expected=expected,estimates=estimates}
            elseif not earliest or ready<earliest then earliest=ready end
        end
    end
    while #pool>0 and #route<(limit or 5) do
        local best=choose(pool,x,y,w or 3000,h or 2000)
        local stop=table.remove(pool,best)
        local n=stop.node
        if #route==0 then plan.estimates=stop.estimates end
        plan.seconds=plan.seconds+stop.seconds
        if stop.expected then
            plan.value=plan.value+stop.expected
            plan.priced=plan.priced+1
        end
        route[#route+1]=n
        x,y=n.x,n.y
    end
    return route,count,earliest,plan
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
