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

function G.startRoute(filter)
    local map,x,y=G.position()
    if not map then return false end
    local route=G.route(map,x,y,filter)
    if #route==0 then return false end
    G.nav={map=map,route=route,index=1,filter=filter}
    G.record("Navigation",map,filter,#route)
    return true
end

function G.advance()
    local nav=G.nav
    if not nav or nav.paused or not nav.route[nav.index] then return end
    nav.index=nav.index+1
    nav.alerted=nil
end

function G.visit(map,node,x,y)
    local nav=G.nav
    if not nav or nav.paused or nav.map~=map then return end
    local target=nav.route[nav.index]
    if not target or target.kind~=node.kind then return end
    local d=G.offset(map,x,y,target,0)
    if nav.hover then
        if d and d<=20 and target.id==node.id then
            G.endHover()
            G.visit(map,node,x,y)
        end
        return
    end
    if target==node or (d and d<15 and target.id==node.id) then G.advance() end
end
