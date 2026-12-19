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

function G.importSpots(map,text)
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
            imported=text and "CSV" or "GatherMate2"}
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
