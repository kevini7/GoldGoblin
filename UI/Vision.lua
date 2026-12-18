local G=GoldGoblin
function G.createVision(parent)
    local p=CreateFrame("Frame",nil,parent)
    p:SetAllPoints()
    p:SetFrameLevel(parent:GetFrameLevel()+20)
    p:EnableMouse(true)
    p:EnableMouseWheel(true)
    local function rect(x,y,w,h,r,g,b)
        local t=p:CreateTexture(nil,"BACKGROUND")
        t:SetPoint("TOPLEFT",x,-y)
        t:SetSize(w,h)
        t:SetColorTexture(r,g,b,1)
        return t
    end
    rect(0,0,560,494,.035,.065,.058):SetDrawLayer("BACKGROUND",-2)
    local function label(x,y,w,font)
        local l=p:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
        l:SetPoint("TOPLEFT",x,-y)
        l:SetWidth(w)
        l:SetJustifyH("LEFT")
        return l
    end
    local function button(x,y,w,title,fn)
        local b=CreateFrame("Button",nil,p,"UIPanelButtonTemplate")
        b:SetPoint("TOPLEFT",x,-y)
        b:SetSize(w,25)
        b:SetText(title)
        b:SetScript("OnClick",fn)
        return b
    end
    label(18,14,320,"GameFontNormalLarge"):SetText("GOBLIN VISION")
    button(455,9,86,"Back",function() p:Hide() end)
    local status=label(18,48,524,"GameFontNormal")
    rect(20,84,304,260,.065,.13,.115):SetDrawLayer("BACKGROUND",-1)
    for i=1,9 do
        rect(20+i*30.4,84,1,260,.1,.2,.17)
        rect(20,84+i*26,304,1,.1,.2,.17)
    end
    label(341,82,195,"GameFontNormal"):SetText("Suggested route")
    local rows,pins,numbers={},{},{}
    for i=1,5 do
        rows[i]=label(341,108+(i-1)*48,205)
        numbers[i]=label(0,0,15,"GameFontNormal")
        numbers[i]:SetText(tostring(i))
    end
    label(20,359,530):SetText("|cff70ff97Herbs|r   |cffffbc52Ore|r   |cff65dcffYou|r    Larger dots show more visits. North is up.")
    label(20,379,530):SetText("Past gathers only. Revisit times are estimates from your shortest return.")
    local filter="All"
    local refresh
    button(206,9,115,"Navigate",function() G.navigate(filter) end)
    local markers=button(325,9,121,"",function() G.db.pinsOff=not G.db.pinsOff refresh() end)
    local cycle=button(18,407,110,"All",function()
        filter=filter=="All" and "Herb" or filter=="Herb" and "Ore" or "All"
        G.db.visionFilter=filter
        refresh()
    end)
    for i,kind in ipairs({"Herb","Ore"}) do
        button(136+(i-1)*113,407,109,"Mark "..kind,function() G.mark(kind) refresh() end)
    end
    local track=button(365,407,175,"",function() G.db.visionOff=not G.db.visionOff refresh() end)
    local city=button(18,449,210,"",function() G.db.cityPause=not G.db.cityPause refresh() end)
    local hover=button(240,449,300,"",function() G.db.hoverHerbs=not G.db.hoverHerbs refresh() end)
    local player=rect(0,0,8,8,.4,.86,1)
    player:SetDrawLayer("ARTWORK",5)
    local function place(t,x,y)
        t:ClearAllPoints()
        t:SetPoint("CENTER",p,"TOPLEFT",20+x*304,-84-y*260)
        t:Show()
    end
    refresh=function()
        hover:SetText(G.db.hoverHerbs and "Shift-hover herbs: On" or "Shift-hover herbs: Off")
        markers:SetText(G.db.pinsOff and "Pins: Off" or "Pins: On")
        cycle:SetText("Show "..filter)
        track:SetText(G.db.visionOff and "Auto mark: Off" or "Auto mark: On")
        city:SetText(G.db.cityPause and "City pause: On" or "City pause: Off")
        local map,x,y=G.position()
        player:Hide()
        for _,l in ipairs(numbers) do l:Hide() end
        for _,t in ipairs(pins) do t:Hide() end
        for _,r in ipairs(rows) do r:SetText("") end
        if not map then status:SetText("Player coordinates unavailable here.") return end
        place(player,x,y)
        local route,count=G.route(map,x,y,filter)
        status:SetText(string.format("%s   %.1f, %.1f   •   %d saved spots",G.zone(),100*x,100*y,count))
        local k=0
        for _,n in ipairs(G.db.nodes and G.db.nodes[map] or {}) do
            if filter=="All" or filter==n.kind then
                k=k+1
                local t=pins[k] or p:CreateTexture(nil,"ARTWORK")
                pins[k]=t
                local size=4+math.min(8,n.count)
                t:SetSize(size,size)
                if n.kind=="Herb" then t:SetColorTexture(.44,1,.59,1) else t:SetColorTexture(1,.74,.32,1) end
                place(t,n.x,n.y)
            end
        end
        if count==0 then rows[1]:SetText("Start a session and gather, or mark your position below.") end
        for i,n in ipairs(route) do
            numbers[i]:ClearAllPoints()
            numbers[i]:SetPoint("LEFT",p,"TOPLEFT",25+n.x*304,-84-n.y*260)
            numbers[i]:Show()
            local eta=n.interval and math.max(0,n.last+n.interval-time())
            rows[i]:SetText(string.format("|cffffcf57%d. %s|r\n%.1f, %.1f   x%d%s",i,G.db.names[n.id] or n.kind,
                n.x*100,n.y*100,n.count,eta and ("  ~"..math.ceil(eta/60).."m") or ""))
        end
    end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then elapsed=0 refresh() end
    end)
    p:Hide()
    return function() filter=G.db.visionFilter or "All" p:Show() refresh() end
end
