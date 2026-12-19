local G=GoldGoblin
local AI=G.AI
function G.createIntelligence(parent)
    local panel=CreateFrame("Frame",nil,parent)
    panel:SetAllPoints()
    panel:SetFrameLevel(parent:GetFrameLevel()+10)
    panel:EnableMouse(true)
    local bg=panel:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.035,.065,.058,1)
    local function label(x,y,w,font)
        local l=panel:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
        l:SetPoint("TOPLEFT",x,-y)
        l:SetWidth(w)
        l:SetJustifyH("LEFT")
        return l
    end
    local function button(x,y,w,title,fn)
        local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
        b:SetPoint("TOPLEFT",x,-y)
        b:SetSize(w,25)
        b:SetText(title)
        b:SetScript("OnClick",fn)
        return b
    end
    local map,kind,refresh,rows,page
    label(18,14,312,"GameFontNormalLarge"):SetText("GOBLIN INTELLIGENCE")
    button(455,9,86,"Back",function() panel:Hide() end)
    local category=button(328,9,120,"",function()
        kind=kind=="Ore" and "Herb" or "Ore"
        refresh()
    end)
    local active=label(18,48,524,"GameFontNormal")
    local totals=label(18,77,524)
    local data=label(18,98,524)
    label(18,128,524,"GameFontNormal"):SetText("Prediction error   •   Lower is better")
    local values=label(18,153,524)
    local gate=label(18,177,524)
    local mode=button(18,214,165,"",function()
        G.db.shadowOnly=not G.db.shadowOnly
        refresh()
    end)
    local explore=button(190,214,163,"",function()
        G.db.explore=not G.db.explore
        refresh()
    end)
    button(360,214,181,"Refresh stats",function() refresh() end)
    label(18,248,524):SetText("Both models keep learning. Explore favors less-visited spots on the next route.")
    local economy=label(18,275,524,"GameFontNormal")
    local info=label(18,306,524)
    local scroll=CreateFrame("ScrollFrame","GoldGoblinLearningScroll",panel,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",20,-333)
    scroll:SetSize(485,94)
    local box=CreateFrame("EditBox",nil,scroll)
    box:SetSize(480,94)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(ChatFontNormal or GameFontHighlight)
    box:SetScript("OnEscapePressed",function() box:ClearFocus() end)
    scroll:SetScrollChild(box)
    local function export(index)
        rows=rows or AI.export(map,kind)
        local pages=math.max(1,math.ceil((#rows-1)/100))
        page=math.min(pages,math.max(1,index))
        local start=2+(page-1)*100
        local text={rows[1]}
        for i=start,math.min(#rows,start+99) do text[#text+1]=rows[i] end
        box:SetText(table.concat(text,"\n"))
        box:SetFocus()
        box:HighlightText()
        info:SetText(string.format("Page %d/%d   •   %d visits   •   Ctrl+C copies this page with headers.",page,pages,#rows-1))
    end
    button(18,447,220,"Export training CSV",function() rows=nil export(1) end)
    button(246,447,140,"Previous",function() export((page or 1)-1) end)
    button(394,447,147,"Next page",function() export((page or 0)+1) end)
    refresh=function()
        rows,page=nil,nil
        box:ClearFocus()
        box:SetText("")
        info:SetText("Export includes zone coordinates and visit times. Nothing is uploaded.")
        local s=AI.state(map,kind)
        local errors,wins=AI.evaluate(s)
        local spots=0
        for _,n in ipairs(G.db.nodes and G.db.nodes[map] or {}) do
            if n.kind==kind and n.visits and #n.visits>0 then spots=spots+1 end
        end
        category:SetText(kind=="Herb" and "Herbs" or "Ore")
        active:SetText(string.format("Map %d    •    Routing with %s",map,AI.labels[AI.active(s)]))
        totals:SetText(string.format("%d training visits    •    %d found    •    %d empty    •    %d observed spots",s.trained,s.wins,s.trained-s.wins,spots))
        local count=#s.scores
        data:SetText(string.format("%d routed checks   •   Comparing the latest %d (%d found, %d empty)",s.checked,count,wins,count-wins))
        values:SetText(count==0 and "Use Navigate and check a stop to start comparing models." or
            string.format("Baseline   %.3f          Bayesian   %.3f          Logistic   %.3f",errors.baseline,errors.bayes,errors.logistic))
        gate:SetText("Auto needs 100 checks, 15 of each outcome and a 0.010 improvement over baseline.")
        mode:SetText(G.db.shadowOnly and "Model: Baseline" or "Model: Auto")
        explore:SetText(G.db.explore and "Explore: On" or "Explore: Off")
        local best,seconds,value=nil,0,0
        for _,z in ipairs(G.rankings()) do
            seconds=seconds+z.seconds
            value=value+z.value
            if z.seconds>=600 and not best then best=z.name end
        end
        economy:SetText("All sessions   "..G.rate(value,seconds).." / hr    •    Best zone (10m+)   "..(best or "Learning"))
    end
    panel:SetScript("OnHide",function() box:ClearFocus() rows=nil end)
    panel:Hide()
    return function(filter)
        map=G.position()
        if not map then return end
        kind=filter=="Ore" and "Ore" or "Herb"
        refresh()
        panel:Show()
    end
end
