local G=GoldGoblin
local world,mini={},{}
local function hide(pool)
    for _,t in ipairs(pool) do t:Hide() end
end
local function place(pool,parent,i,n,x,y,size)
    local t=pool[i]
    if not t then
        t=parent:CreateTexture(nil,"OVERLAY")
        pool[i]=t
    end
    local icon=n.id and G.info(n.id).icon
    t:SetTexture(icon or (n.kind=="Herb" and 134400 or 134566))
    t:SetAlpha(n.imported and not n.verified and .45 or 1)
    t:SetSize(size,size)
    t:ClearAllPoints()
    t:SetPoint("CENTER",parent,"TOPLEFT",x,-y)
    t:Show()
end
local function matches(n)
    local filter=G.db.visionFilter or "All"
    return filter=="All" or n.kind==filter
end
function G.worldPins()
    hide(world)
    local frame=WorldMapFrame
    if G.db.pinsOff or not frame or not frame:IsShown() or not frame.GetCanvas or not frame.GetMapID then return end
    local canvas=frame:GetCanvas()
    local nodes=G.db.nodes and G.db.nodes[frame:GetMapID()]
    if not canvas or not nodes then return end
    local w,h=canvas:GetWidth(),canvas:GetHeight()
    local scale=frame.GetCanvasScale and frame:GetCanvasScale() or 1
    local i=0
    for _,n in ipairs(nodes) do
        if matches(n) then
            i=i+1
            place(world,canvas,i,n,n.x*w,n.y*h,16/math.max(.1,scale))
        end
    end
end

local outdoor={233.33,200,166.67,133.33,100,66.67}
local indoor={150,120,90,60,40,25}
function G.minimapView(m)
    local radius
    if C_Minimap and C_Minimap.GetViewRadius then
        local ok,value=pcall(C_Minimap.GetViewRadius)
        if ok then radius=tonumber(value) end
    end
    if not radius or radius<=0 then
        local sizes=IsIndoors and IsIndoors() and indoor or outdoor
        radius=sizes[m:GetZoom()+1]
    end
    if not radius then return end
    local rotate=GetCVar and GetCVar("rotateMinimap")=="1"
    if rotate and C_Minimap and C_Minimap.IsRotateMinimapIgnored then
        local ok,ignored=pcall(C_Minimap.IsRotateMinimapIgnored)
        if ok and ignored then rotate=false end
    end
    if rotate then return radius,GetPlayerFacing() end
    return radius,0
end
function G.miniPins()
    hide(mini)
    local m=Minimap
    if not G.db.miniPins or not m or not m:IsVisible() then return end
    local map,x,y=G.position()
    local nodes=G.db.nodes and G.db.nodes[map]
    if not nodes or not G.mapSize(map) then return end
    local radius,angle=G.minimapView(m)
    if not radius or not angle then return end
    local w,h=m:GetWidth()/2,m:GetHeight()/2
    local i=0
    for _,n in ipairs(nodes) do
        if matches(n) then
            local d,right,up=G.offset(map,x,y,n,angle)
            if d and d<radius*.88 then
                i=i+1
                place(mini,m,i,n,w+right*w/radius,h-up*h/radius,13)
            end
        end
    end
end

-- Isolate optional map integrations from loot tracking on custom clients.
local timer=CreateFrame("Frame")
local elapsed=0
local function render(key,fn,pool)
    local ok,err=pcall(fn)
    if not ok then
        hide(pool)
        G.logError(key,err)
        return false
    end
    return true
end
local worldEnabled,miniEnabled=true,true
timer:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed<.25 or not G.db or not G.db.nodes then return end
    elapsed=0
    if worldEnabled then worldEnabled=render("World pins",G.worldPins,world) end
    if miniEnabled then miniEnabled=render("Mini pins",G.miniPins,mini) end
end)
