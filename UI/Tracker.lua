local G=GoldGoblin
local m=CreateFrame("Frame","GoldGoblinMini",UIParent)
G.mini=m
m:SetSize(264,132)
m:SetClampedToScreen(true)
m:SetMovable(true)
m:EnableMouse(true)
m:RegisterForDrag("LeftButton")
m:SetScript("OnDragStart",function() m:StartMoving() end)
m:SetScript("OnDragStop",function()
    m:StopMovingOrSizing()
    local x,y=m:GetCenter()
    local cx,cy=UIParent:GetCenter()
    G.db.miniPos={x-cx,y-cy}
end)
local bg=m:CreateTexture(nil,"BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(.02,.05,.04,.76)
local function text(x,y,w,font)
    local l=m:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    l:SetPoint("TOPLEFT",x,-y)
    l:SetSize(w,20)
    l:SetWordWrap(false)
    l:SetJustifyH("LEFT")
    return l
end
local zone=text(10,5,182,"GameFontNormal")
local state=text(10,28,240)
local value=text(10,51,248)
local rate=text(10,74,248)
local function control(title,x,w)
    local b=CreateFrame("Button",nil,m,"UIPanelButtonTemplate")
    b:SetSize(w,24)
    b:SetPoint("TOPLEFT",x,-100)
    b:SetText(title)
    return b
end
local action=control("Start",9,117)
local finish=control("End & save",134,120)
local function refresh()
    G.tick()
    local s=G.current
    action:SetText(s and (s.last and "Pause" or "Resume") or "Start")
    if s then finish:Enable() else finish:Disable() end
    zone:SetText(G.zone())
    state:SetText(s and ((s.last and "Recording" or "Paused").."   "..G.duration(s.seconds)) or "Ready")
    local v,n=0,0
    if s then v,n=G.value(s) end
    value:SetText("Total    "..G.money(v))
    rate:SetText("Hourly  "..G.rate(v,s and s.seconds or 0))
    if n>0 then state:SetText(state:GetText().."   "..n.." unpriced") end
end
action:SetScript("OnClick",function()
    if G.current then G.pause() else G.start() end
    refresh()
end)
finish:SetScript("OnClick",function() G.showResult(G.finish()) end)
local elapsed=0
m:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed>=.5 then elapsed=0 refresh() end
end)
m:Hide()
function G.showMini()
    G.frame:Hide()
    local p=G.db.miniPos or {0,180}
    m:ClearAllPoints()
    m:SetPoint("CENTER",UIParent,"CENTER",p[1],p[2])
    refresh()
    m:Show()
end
function G.toggle()
    if G.frame:IsShown() then G.frame:Hide()
    else m:Hide() G.draw() G.frame:Show() end
end
local open=CreateFrame("Button",nil,m,"UIPanelButtonTemplate")
open:SetSize(60,22)
open:SetPoint("TOPRIGHT",-6,-4)
open:SetText("Open")
open:SetScript("OnClick",G.toggle)
function G.mapButton()
    if not Minimap or G.map then return end
    local b=CreateFrame("Button","GoldGoblinMapButton",Minimap)
    G.map=b
    b:SetSize(30,30)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(Minimap:GetFrameLevel()+10)
    b:SetNormalTexture("Interface\\Icons\\INV_Misc_Coin_01")
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    local function place(angle)
        local r=Minimap:GetWidth()/2+4
        b:ClearAllPoints()
        b:SetPoint("CENTER",Minimap,"CENTER",r*math.cos(angle),r*math.sin(angle))
    end
    place(G.db.angle or -2.3)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnClick",function(_,key)
        if key=="RightButton" then G.showMini() else G.toggle() end
    end)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart",function()
        b:SetScript("OnUpdate",function()
            local x,y=GetCursorPosition()
            local cx,cy=Minimap:GetCenter()
            local scale=Minimap:GetEffectiveScale()
            G.db.angle=math.atan2(y/scale-cy,x/scale-cx)
            place(G.db.angle)
        end)
    end)
    b:SetScript("OnDragStop",function() b:SetScript("OnUpdate",nil) end)
    b:SetScript("OnEnter",function()
        GameTooltip:SetOwner(b,"ANCHOR_LEFT")
        GameTooltip:SetText("Gold Goblin")
        GameTooltip:AddLine("Click to toggle. Right-click for mini. Drag to move.",1,1,1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
