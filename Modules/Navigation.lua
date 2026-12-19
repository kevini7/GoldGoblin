local G=GoldGoblin
local sizes={}
local function worldSize(map)
    local convert=C_Map.GetWorldPosFromMapPos
    local continent,a=convert(map,CreateVector2D(0,0))
    local other,b=convert(map,CreateVector2D(1,1))
    if not a or not b or continent~=other then return end
    local north,west=a:GetXY()
    local south,east=b:GetXY()
    return math.abs(west-east),math.abs(north-south)
end
function G.mapSize(map)
    if not map or not C_Map then return end
    if not sizes[map] then
        local ok,w,h=pcall(C_Map.GetMapWorldSize,map)
        if not ok or not w or not h or w<=0 or h<=0 then
            ok,w,h=pcall(worldSize,map)
            if not ok or not w or not h or w<=0 or h<=0 then return end
        end
        sizes[map]={w,h}
    end
    return unpack(sizes[map])
end

-- Map y increases south. Facing starts north and increases counterclockwise.
function G.offset(map,x,y,node,facing)
    local w,h=G.mapSize(map)
    if not w then return end
    local east,north=(node.x-x)*w,(y-node.y)*h
    local c,s=math.cos(facing),math.sin(facing)
    return math.sqrt(east^2+north^2),east*c+north*s,north*c-east*s
end

function G.band(d)
    if d<15 then return .24,1,.44 end
    if d<50 then return 1,.88,.16 end
    if d<100 then return 1,.5,.09 end
    return 1,.24,.18
end

function G.replan(nav)
    local map,x,y=G.position()
    if map~=nav.map then return end
    local route,count,earliest,plan=G.route(map,x,y,nav.filter,nav.skip,1)
    G.AI.commit(nav,route[1],plan.estimates)
    nav.target,nav.retry,nav.alerted=route[1],earliest,nil
    nav.checked=GetTime()
    return count>0
end

function G.startRoute(filter)
    local map=G.position()
    if not map then return false end
    local nav={map=map,filter=filter,skip={},stops=0}
    if not G.replan(nav) then return false end
    G.nav=nav
    G.record("Navigation",map,filter)
    return true
end

function G.advance(result)
    local nav=G.nav
    if not nav or nav.paused or not nav.target then return end
    local n=nav.target
    local map,x,y=G.position()
    if map~=nav.map then return end
    if result=="Empty" or result=="Found" or result=="Taken" then
        local d=G.offset(map,x,y,n,0)
        if not d or d>30 then
            print("Gold Goblin • Move within 30 yards to report a stop, or use Skip.")
            return
        end
        if result=="Empty" then
            G.observe(map,n,"Empty")
            n.misses=(n.misses or 0)+1
            n.emptyUntil=time()+G.emptyDelay(n)
        elseif result=="Taken" then
            G.taken(n)
        else
            if nav.lastFound and GetTime()-nav.lastFound<2 then return end
            nav.lastFound=GetTime()
            G.observe(map,n,"Found")
            n.reports=(n.reports or 0)+1
            n.foundUntil=time()+G.waitFor(n)
        end
        G.record(result,map,n.id or n.kind)
    else
        nav.skip[n]=time()+90
    end
    nav.stops=nav.stops+1
    G.replan(nav)
end

-- Route-only confirmation. Never create a node or synthesize session loot.
function G.targetLoot(id)
    local nav=G.nav
    local n=nav and nav.target
    if not n or nav.paused or n.id~=id then return end
    local map,x,y=G.position()
    if map==nav.map and (G.offset(map,x,y,n,0) or math.huge)<=20 then
        G.advance("Found")
    end
end

function G.visit(map,node,x,y)
    local nav=G.nav
    if not nav or nav.paused or nav.map~=map then return end
    local n=nav.target
    if n and n.kind==node.kind and (n==node or
        ((not n.id or n.id==node.id) and (G.offset(map,x,y,n,0) or math.huge)<=20)) then
        nav.lastFound=GetTime()
        nav.skip[n]=G.readyAt(node)
        nav.stops=nav.stops+1
    end
    G.replan(nav)
end
