local G=GoldGoblin
local herbs={
    Peacebloom=2447,Silverleaf=765,Earthroot=2449,Mageroyal=785,Briarthorn=2450,
    Stranglekelp=3820,Bruiseweed=2453,Wildsteelbloom=3355,["Grave Moss"]=3369,
    Kingsblood=3356,Liferoot=3357,Fadeleaf=3818,
    ["Khadgar's Whisker"]=3358,Goldthorn=3821,Wintersbite=3819,Firebloom=4625,
    ["Purple Lotus"]=8831,["Arthas' Tears"]=8836,Sungrass=8838,Blindweed=8839,
    ["Ghost Mushroom"]=8845,Gromsblood=8846,
    ["Golden Sansam"]=13464,Dreamfoil=13463,["Mountain Silversage"]=13465,
    Plaguebloom=13466,Icecap=13467,["Black Lotus"]=13468
}

local locked,stage=false,"Shift"
local function cursor(m)
    local cx,cy=m:GetCenter()
    local px,py=GetCursorPosition()
    local scale=m:GetEffectiveScale()
    local width,height=m:GetWidth(),m:GetHeight()
    if not (cx and cy and px and py and scale and width and height)
        or scale<=0 or width<=0 or height<=0 then return end
    local r=(px/scale-cx)*2/width
    local u=(py/scale-cy)*2/height
    if r*r+u*u<=1 then return r,u end
end

-- Use the same bounds for hit testing and coordinate conversion.
local function hoverPoint(m,r,u)
    stage="zone position"
    local map,x,y=G.position()
    local w,h=G.mapSize(map)
    if not w then return end
    stage="minimap scale"
    local radius,angle=G.minimapView(m)
    if not radius or not angle then return end
    local c,s=math.cos(angle),math.sin(angle)
    x=x+(r*c-u*s)*radius/w
    y=y-(u*c+r*s)*radius/h
    if x>=0 and x<=1 and y>=0 and y<=1 then return map,x,y end
end

local function poll()
    stage="Shift"
    if not IsShiftKeyDown() then locked=false return end
    if locked or not Minimap or not GameTooltip or not GameTooltip:IsShown() then return end
    stage="cursor"
    if Minimap.IsVisible and not Minimap:IsVisible() then return end
    local r,u=cursor(Minimap)
    if not r then return end
    stage="tooltip"
    for i=1,GameTooltip:NumLines() do
        local line=_G["GameTooltipTextLeft"..i]
        local raw=line and line:GetText()
        if type(raw)=="string" then
            local name=raw:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("^%s*(.-)%s*$")
            local id=herbs[name]
            if id then
                local map,x,y=hoverPoint(Minimap,r,u)
                if not map then error("position unavailable") end
                locked=true
                stage="navigation HUD"
                G.showHover(map,{x=x,y=y,id=id,name=name,kind="Herb"})
                G.record("Hover",id,map,string.format("%.2f %.2f",100*x,100*y))
                return
            end
        end
    end
end

local lastWarning
function G.pollHover()
    local previous=G.nav
    local ok,err=pcall(poll)
    if ok then return end
    locked=true
    if G.nav~=previous then
        G.nav=previous
        if not previous then G.hud:Hide() end
    end
    local now=GetTime()
    if lastWarning and now-lastWarning<3 then return end
    lastWarning=now
    G.logError("Hover "..stage,err)
    local where=tostring(err):match("([%w_]+%.lua:%d+)") or "client API"
    print("Gold Goblin • Shift-hover failed at "..stage.." ("..where.."). Release Shift and retry.")
end
local elapsed=0
CreateFrame("Frame"):SetScript("OnUpdate",function(_,dt)
    if not G.db or not G.db.hoverHerbs then return end
    elapsed=elapsed+dt
    if elapsed<.1 then return end
    elapsed=0
    G.pollHover()
end)
