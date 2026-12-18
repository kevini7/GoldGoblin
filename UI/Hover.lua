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

-- Invert the minimap transform using the cursor in minimap-local units.
function G.hoverPoint(m)
    local map,x,y=G.position()
    local w,h=G.mapSize(map)
    if not w then return end
    local radius,angle=G.minimapView(m)
    local cx,cy=m:GetCenter()
    if not radius or not angle or not cx then return end
    local px,py=GetCursorPosition()
    local scale=m:GetEffectiveScale()
    local r=(px/scale-cx)*2/m:GetWidth()
    local u=(py/scale-cy)*2/m:GetHeight()
    if r*r+u*u>1 then return end
    local c,s=math.cos(angle),math.sin(angle)
    x=x+(r*c-u*s)*radius/w
    y=y-(u*c+r*s)*radius/h
    if x>=0 and x<=1 and y>=0 and y<=1 then return map,x,y end
end

local locked=false
function G.pollHover()
    if not IsShiftKeyDown() then locked=false return end
    if locked or not Minimap:IsMouseOver() or not GameTooltip:IsShown() then return end
    for i=1,GameTooltip:NumLines() do
        local line=_G["GameTooltipTextLeft"..i]
        local raw=line and line:GetText()
        local name=raw and raw:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("^%s*(.-)%s*$")
        local id=herbs[name]
        if id then
            local map,x,y=G.hoverPoint(Minimap)
            if not map then return end
            locked=true
            G.record("Hover",id,map,string.format("%.2f %.2f",100*x,100*y))
            G.showHover(map,{x=x,y=y,id=id,name=name,kind="Herb"})
            return
        end
    end
end
local elapsed=0
CreateFrame("Frame"):SetScript("OnUpdate",function(_,dt)
    if not G.db or not G.db.hoverHerbs then return end
    elapsed=elapsed+dt
    if elapsed<.1 then return end
    elapsed=0
    local ok,err=pcall(G.pollHover)
    if not ok then
        G.db.hoverHerbs=false
        G.logError("Hover",err)
        print("Gold Goblin • Shift-hover disabled after a minimap error.")
    end
end)
