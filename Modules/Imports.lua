local G=GoldGoblin
-- Classic GatherMate2 resource type IDs to loot item IDs.
local gmIDs={
    [201]=2770,[202]=2771,[203]=2772,[204]=2775,[205]=2776,[206]=3858,
    [208]=7911,[212]=10620,[213]=10620,[214]=10620,[215]=10620,
    [401]=2447,[402]=765,[403]=2449,[404]=785,[405]=2450,[407]=3820,
    [408]=2453,[409]=3355,[410]=3369,[411]=3356,[412]=3357,[413]=3818,
    [414]=3821,[415]=3358,[416]=3819,[417]=4625,[418]=8831,[420]=8836,
    [421]=8838,[422]=8839,[423]=8845,[424]=8846,[425]=13464,[426]=13463,
    [427]=13465,[428]=13466,[429]=13467,[431]=13468
}
local kinds={}
for key,id in pairs(gmIDs) do kinds[id]=key>400 and "Herb" or "Ore" end

local function gatherMate(map,add)
    local ace=LibStub and LibStub("AceAddon-3.0",true)
    local gm=ace and ace:GetAddon("GatherMate2",true)
    if not gm then return false end
    for _,profession in ipairs({"Herb Gathering","Mining"}) do
        for coord,key in gm:GetNodesForZone(map,profession,true) do
            local x,y=gm:DecodeLoc(coord)
            add(map,gmIDs[key],x,y)
        end
    end
    return true
end

function G.importSpots(map,text,source)
    if not map or map~=G.position() then return "Reopen in the target zone." end
    local saved=G.db.nodes and G.db.nodes[map] or {}
    local pending,ignored={},0
    local function duplicate(list,id,x,y)
        for _,n in ipairs(list) do
            if n.kind==kinds[id] and (n.x-x)^2+(n.y-y)^2<.004^2 then return true end
        end
    end
    local function add(zone,id,x,y)
        if zone~=map or not kinds[id] or type(x)~="number" or type(y)~="number"
          or not (x>0 and x<1 and y>0 and y<1) or #pending>=500
          or duplicate(saved,id,x,y) or duplicate(pending,id,x,y) then
            ignored=ignored+1
            return
        end
        pending[#pending+1]={x=x,y=y,id=id,kind=kinds[id],count=0,
            imported=source or text and "CSV" or "GatherMate2"}
    end
    if text then
        for line in text:gmatch("[^\r\n]+") do
            local zone,id,x,y=line:match("^%s*(%d+)%s*,%s*(%d+)%s*,%s*([%d.]+)%s*,%s*([%d.]+)%s*$")
            add(tonumber(zone),tonumber(id),(tonumber(x) or 0)/100,(tonumber(y) or 0)/100)
        end
    else
        local ok,available=pcall(gatherMate,map,add)
        if not ok or not available then return "GatherMate2 unavailable or incompatible. Use CSV." end
    end
    G.db.nodes=G.db.nodes or {}
    G.db.nodes[map]=saved
    for _,n in ipairs(pending) do saved[#saved+1]=n end
    G.record("Import",map,#pending,ignored)
    return string.format("Added %d spots. Skipped %d.",#pending,ignored)
end

-- UnitPosition returns north, west, altitude and instance. Project relative
-- to the player so the client's zone scale sets the coordinate system.
function G.importStarter(map,filter)
    local current,x,y=G.position()
    if not map or map~=current then return "Reopen in the target zone." end
    local width,height=G.mapSize(map)
    local ok,north,west,_,world=pcall(UnitPosition,"player")
    if not ok or not north or not west or not G.starter[world] or not width
        or width>12000 or height>10000 or (north==0 and west==0) then
        return "No Classic projection here. Try GatherMate2 or CSV."
    end
    local rows={}
    for item,a,b in G.starter[world]:gmatch("(%d+) (%-?%d+) (%-?%d+)") do
        local id=tonumber(item)
        local u=x+(west-tonumber(b))/width
        local v=y+(north-tonumber(a))/height
        if (filter=="All" or kinds[id]==filter) and u>.02 and u<.98 and v>.02 and v<.98 then
            rows[#rows+1]={d=(u-x)^2+(v-y)^2,line=string.format("%d,%d,%.4f,%.4f",map,id,u*100,v*100)}
        end
    end
    table.sort(rows,function(a,b) return a.d<b.d end)
    local out={}
    for i=1,math.min(#rows,200) do out[i]=rows[i].line end
    return G.importSpots(map,table.concat(out,"\n"),"Classic")
end

function G.shareSpots(map,filter)
    local lines={}
    for _,n in ipairs(G.db.nodes and G.db.nodes[map] or {}) do
        if n.verified and n.id and (filter=="All" or n.kind==filter) then
            lines[#lines+1]=string.format("%d,%d,%.4f,%.4f",map,n.id,100*n.x,100*n.y)
        end
    end
    return table.concat(lines,"\n")
end
