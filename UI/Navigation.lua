local G=GoldGoblin
local hud=CreateFrame("Frame","GoldGoblinNavigation",UIParent)
G.hud=hud
hud:SetSize(204,212)
hud:SetFrameStrata("HIGH")
hud:SetClampedToScreen(true)
hud:EnableMouse(true)
hud:SetMovable(true)
hud:RegisterForDrag("LeftButton")
hud:SetScript("OnDragStart",function() hud:StartMoving() end)
hud:SetScript("OnDragStop",function()
    hud:StopMovingOrSizing()
    local point,_,relative,x,y=hud:GetPoint()
    G.db.hudAnchor={point,relative,x,y}
end)
local function style()
    hud:SetScale(G.db.hudScale or 1)
    hud:SetAlpha(G.db.hudAlpha or 1)
    local a=G.db.hudAnchor or {"CENTER","CENTER",0,170}
    hud:ClearAllPoints()
    hud:SetPoint(a[1],UIParent,a[2],a[3],a[4])
end
local bg=hud:CreateTexture(nil,"BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(.025,.055,.045,.92)
local glow=hud:CreateTexture(nil,"ARTWORK")
glow:SetTexture("Interface\\Cooldown\\star4")
glow:SetBlendMode("ADD")
glow:SetSize(102,102)
glow:SetPoint("TOP",0,-14)
local function text(y,font)
    local t=hud:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
    t:SetPoint("TOP",0,-y)
    t:SetWidth(164)
    t:SetWordWrap(false)
    return t
end
local title=text(9,"GameFontNormal")
local range=text(105,"GameFontNormalLarge")
local detail=text(128)
local function button(x,y,w,name,fn)
    local b=CreateFrame("Button",nil,hud,"UIPanelButtonTemplate")
    b:SetSize(w,23)
    b:SetPoint("TOPLEFT",x,-y)
    b:SetText(name)
    b:SetScript("OnClick",fn)
    return b
end
button(179,4,22,"X",function() G.nav=nil hud:Hide() end)
local skip=button(7,151,93,"Skip",function()
    if G.nav.hover then G.endHover() return end
    if G.nav.route[G.nav.index] then G.advance() else G.startRoute(G.nav.filter) end
end)
local pause=button(104,151,93,"Pause",function() G.nav.paused=not G.nav.paused end)
button(7,180,55,"Size",function()
    local s=G.db.hudScale or 1
    G.db.hudScale=s>=1.4 and .8 or s+.2
    style()
end)
button(64,180,54,"Fade",function()
    local a=G.db.hudAlpha or 1
    G.db.hudAlpha=a<=.61 and 1 or a-.2
    style()
end)
local sound=button(120,180,77,"Sound",function() G.db.navSound=not G.db.navSound end)

-- Draw a directional chevron without relying on client-specific arrow art.
local lines={}
for i=1,3 do
    local line=hud:CreateLine(nil,"OVERLAY")
    line:SetThickness(6)
    lines[i]=line
end
local function arrow(x,y,r,g,b)
    local function segment(i,a,l,z,m)
        local line=lines[i]
        line:SetStartPoint("TOP",hud,a*x+l*y,-65+a*y-l*x)
        line:SetEndPoint("TOP",hud,z*x+m*y,-65+z*y-m*x)
        line:SetColorTexture(r,g,b,1)
        line:Show()
    end
    segment(1,-25,0,26,0)
    segment(2,28,0,7,20)
    segment(3,28,0,7,-20)
end
local function update()
    local nav=G.nav
    if not nav then hud:Hide() return end
    for _,l in ipairs(lines) do l:Hide() end
    glow:Hide()
    local n=nav.route[nav.index]
    skip:SetText(nav.hover and "Return" or n and "Skip" or "New route")
    pause:SetText(nav.paused and "Resume" or "Pause")
    sound:SetText(G.db.navSound and "Sound on" or "Sound off")
    range:SetTextColor(1,.82,.3)
    if not n then
        title:SetText("Route complete")
        detail:SetText("Choose New route to restart")
        range:SetText(#nav.route.." stops")
        return
    end
    title:SetText(n.name or n.id and G.itemLabel(n.id) or n.kind)
    detail:SetText(nav.hover and string.format("Hover ~ %.2f, %.2f",n.x*100,n.y*100) or string.format("%d/%d    %.2f, %.2f",nav.index,#nav.route,n.x*100,n.y*100))
    if nav.paused then range:SetText("Paused") return end
    local map,x,y=G.position()
    if map~=nav.map then range:SetText(map and "Outside zone" or "No position") return end
    local facing=GetPlayerFacing and GetPlayerFacing()
    local d,right,up=G.offset(map,x,y,n,facing or 0)
    if not d then range:SetText("No map scale") return end
    local r,g,b=G.band(d)
    glow:SetVertexColor(r,g,b,.38)
    glow:Show()
    range:SetTextColor(r,g,b)
    range:SetText(string.format("%.0f yards",d))
    if facing and d>=1 then arrow(right/d,up/d,r,g,b) end
    if d<15 and not nav.alerted then
        nav.alerted=true
        if G.db.navSound and PlaySound then pcall(PlaySound,8959,"SFX") end
    end
end
local elapsed=0
hud:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed>=.1 then elapsed=0 update() end
end)
hud:Hide()
function G.navigate(filter)
    if not G.startRoute(filter) then
        print("Gold Goblin • No saved stops for this filter or position unavailable.")
        return
    end
    style()
    hud:Show()
    update()
    G.frame:Hide()
end

function G.showHover(map,target)
    local previous=G.nav
    if previous and previous.hover then previous=previous.previous end
    G.nav={map=map,route={target},index=1,hover=true,previous=previous}
    style()
    hud:Show()
    update()
end
function G.endHover()
    G.nav=G.nav.previous
    update()
end
