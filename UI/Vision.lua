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
    label(18,14,153,"GameFontNormalLarge"):SetText("GOBLIN VISION")
    button(455,9,86,"Back",function() p:Hide() end)
    local status=label(18,48,524,"GameFontNormal")
    rect(20,84,304,260,.065,.13,.115):SetDrawLayer("BACKGROUND",-1)
    for i=1,9 do
        rect(20+i*30.4,84,1,260,.1,.2,.17)
        rect(20,84+i*26,304,1,.1,.2,.17)
    end
    local heading=label(341,82,195,"GameFontNormal")
    local rows,pins,numbers={},{},{}
    for i=1,5 do
        rows[i]=label(341,108+(i-1)*48,205)
        numbers[i]=label(0,0,15,"GameFontNormal")
        numbers[i]:SetText(tostring(i))
    end
    local refresh
    label(20,353,372):SetText("|cff70ff97Herbs|r   |cffffbc52Ore|r   |cff65dcffYou|r    * Unverified import")
    local competition=false
    button(406,346,134,"Heat: Gathers",function(self)
        competition=not competition
        self:SetText(competition and "Heat: Taken" or "Heat: Gathers")
        refresh()
    end)
    local advice=label(20,379,385)
    local filter="All"
    local prepared
    local function prepare(map)
        if prepared==map then return end
        prepared=map
        if G.discoveryStats(map,"All")==0 then G.importSpots(map,nil) end
    end
    local discover=button(406,373,134,"Start Discovery",function()
        G.db.routeMode="Discovery"
        refresh()
        G.navigate(filter)
    end)
    local insights=G.createInsights(p)
    button(173,9,90,"Insights",function() insights(filter) end)
    button(265,9,96,"Navigate",function() G.navigate(filter) end)
    local markers=button(363,9,90,"",function() G.db.pinsOff=not G.db.pinsOff refresh() end)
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
    local mini=button(240,449,148,"",function() G.db.miniPins=not G.db.miniPins refresh() end)
    local circuit=button(394,449,146,"",function()
        local nextLabel={A="B",B="C",C=false}
        local key=G.db.circuit or "Off"
        G.db.circuit=key=="Off" and "A" or nextLabel[key]
        if G.current then G.current.circuit=G.db.circuit end
        refresh()
    end)
    local heat={}
    for i=0,99 do
        heat[i]=rect(21+i%10*30.4,85+math.floor(i/10)*26,29,25,1,.49,.07)
        heat[i]:Hide()
    end
    local player=rect(0,0,8,8,.4,.86,1)
    player:SetDrawLayer("ARTWORK",5)
    local function place(t,x,y)
        t:ClearAllPoints()
        t:SetPoint("CENTER",p,"TOPLEFT",20+x*304,-84-y*260)
        t:Show()
    end
    refresh=function()
        discover:Hide()
        mini:SetText(G.db.miniPins and "Minimap: On" or "Minimap: Off")
        circuit:SetText("Circuit: "..(G.db.circuit or "Off"))
        heading:SetText("Route preview")
        advice:SetText("Estimated spots only. Choose a circuit to compare rates.")
        for _,cell in pairs(heat) do cell:Hide() end
        markers:SetText(G.db.pinsOff and "Map: Off" or "Map: On")
        cycle:SetText("Show "..filter)
        track:SetText(G.db.visionOff and "Auto mark: Off" or "Auto mark: On")
        city:SetText(G.db.cityPause and "City pause: On" or "City pause: Off")
        local map,x,y=G.position()
        player:Hide()
        for _,l in ipairs(numbers) do l:Hide() end
        for _,t in ipairs(pins) do t:Hide() end
        for _,r in ipairs(rows) do r:SetText("") end
        if not map then status:SetText("Player coordinates unavailable here.") return end
        prepare(map)
        place(player,x,y)
        local nav=G.nav
        local skip=nav and nav.map==map and nav.skip or nil
        local model=G.model(map)
        local route,count,retry,plan=G.route(map,x,y,filter,skip)
        local totals,best=G.circuitStats(G.zone())
        local rates={}
        for _,key in ipairs({"A","B","C"}) do
            local t=totals[key]
            if t then rates[#rates+1]=key.." "..G.rate(t.value,t.seconds) end
        end
        if #rates>0 then
            advice:SetText("Per hour   "..table.concat(rates,"   ")..(best and ("   Try "..best) or ""))
        end
        local known,verified,coverage=G.discoveryStats(map,filter)
        if known==0 then
            advice:SetText("Open Insights for Starter, GatherMate2 or CSV.")
        elseif coverage<50 or G.db.routeMode=="Discovery" then
            discover:Show()
            advice:SetText(string.format("%d%% checked   •   %d confirmed   •   %s",coverage,verified,
                G.db.routeMode=="Discovery" and "Discovery" or "Try Discovery"))
        end
        local cells,peak={},1
        status:SetText(string.format("%s   %.1f, %.1f   •   %d saved spots",G.zone(),100*x,100*y,count))
        if #route>0 then
            status:SetText(string.format("%s  •  %d spots  •  Next %d  ~%dm %02ds   %s",G.zone(),count,#route,
                math.floor(plan.seconds/60),math.floor(plan.seconds%60),
                plan.priced>0 and G.money(plan.value)..(plan.priced<#route and " partial" or "") or "No prices"))
        end
        local k=0
        for _,n in ipairs(G.db.nodes and G.db.nodes[map] or {}) do
            if filter=="All" or filter==n.kind then
                local index=math.min(9,math.floor(n.x*10))+10*math.min(9,math.floor(n.y*10))
                cells[index]=(cells[index] or 0)+(competition and (n.takenCount or 0) or (n.hits or 0))
                peak=math.max(peak,cells[index])
                k=k+1
                local t=pins[k] or p:CreateTexture(nil,"ARTWORK")
                pins[k]=t
                local size=4+math.min(8,n.count)
                t:SetSize(size,size)
                if n.kind=="Herb" then t:SetColorTexture(.44,1,.59,1) else t:SetColorTexture(1,.74,.32,1) end
                t:SetAlpha(G.readyAt(n)>time() and .3 or n.imported and not n.verified and .5 or 1)
                place(t,n.x,n.y)
            end
        end
        for index,hits in pairs(cells) do
            if hits>0 then
                heat[index]:SetColorTexture(1,competition and .1 or .49,.07)
                heat[index]:SetAlpha(.09+.48*hits/peak)
                heat[index]:Show()
            end
        end
        if #route==0 and retry then rows[1]:SetText("Next estimate in "..G.duration(math.max(0,retry-time()))) end
        if count==0 then rows[1]:SetText("No spots yet. Try Insights > Starter.") end
        for i,n in ipairs(route) do
            numbers[i]:ClearAllPoints()
            numbers[i]:SetPoint("LEFT",p,"TOPLEFT",25+n.x*304,-84-n.y*260)
            numbers[i]:Show()
            local chance,samples,ev=model(n)
            local name=G.db.names[n.id] or (n.id and ("Item "..n.id) or n.kind)
            local flag=n.imported and not n.verified and "* " or ""
            rows[i]:SetText(string.format("|cffffcf57%d. %s%s|r\n%s    %s",i,flag,name,
                G.forecastLabel(chance,samples),ev and G.money(ev) or "–"))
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
