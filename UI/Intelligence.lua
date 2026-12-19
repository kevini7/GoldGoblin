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
    local bar=panel:CreateTexture(nil,"ARTWORK")
    bar:SetPoint("TOPLEFT",18,-198)
    bar:SetColorTexture(.25,.85,.5,1)
    local mode=button(18,214,165,"",function()
        G.db.shadowOnly=not G.db.shadowOnly
        refresh()
    end)
    local explore=button(190,214,163,"",function()
        G.db.routeMode=({Profit="Balanced",Balanced="Research",Research="Discovery",Discovery="Profit"})[G.db.routeMode]
        refresh()
    end)
    local background=button(360,214,181,"",function()
        G.db.alwaysLearn=not G.db.alwaysLearn
        if not G.current then G.resetCast() end
        refresh()
    end)
    local sources=label(18,249,240)
    button(412,243,129,"Refresh stats",function() refresh() end)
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
    button(260,243,146,"Resource stats",function()
        local localStats=AI.state(map,kind).resources or {}
        local lines={}
        local function rate(r)
            if not r then return "-" end
            return string.format("%d/%d (%.0f%%)",r.wins,r.total,100*r.wins/r.total)
        end
        for id,r in pairs(G.db.sharedResources[kind]) do
            G.info(id)
            local name=G.db.names[id]
            if not name or not name:find("%S") then name="Item "..id end
            lines[#lines+1]=name.."    "..rate(localStats[id]).."    |    "..rate(r)
        end
        table.sort(lines)
        if kind=="Herb" then
            for _,id in ipairs({785,2450}) do
                local stat=G.db.secondary and G.db.secondary[id]
                if stat then
                    lines[#lines+1]=string.format("%s   Swiftthistle %d / %d gathers   +%s",
                        id==785 and "Mageroyal" or "Briarthorn",stat.units,stat.checks,G.money(math.floor(G.bonusValue(id)+.5)))
                end
            end
        end
        info:SetText("Found / visits     •     This zone   |   All zones     •     Includes incidental gathers")
        box:SetText(#lines>0 and table.concat(lines,"\n") or "No identified resources yet.")
        box:SetCursorPosition(0)
        box:ClearFocus()
    end)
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
    button(18,447,147,"Route results",function()
        local s=AI.state(map,kind)
        AI.evaluate(s)
        local h,dry,total,wins=AI.conditions(map,kind,time())
        local function auc(key) return s.auc[key] and string.format("%.3f",s.auc[key]) or "-" end
        local near=h.here.near or {total=0,wins=0}
        info:SetText("Retained routed checks   •   Elapsed time includes interruptions")
        box:SetText(string.format("%d/%d found   •   %.2f finds/min   •   Empty time %s\nNearby %d/%d   •   %s\nRanking AUC (higher is better)\nBase %s   Bayes %s   Logistic %s",
            wins,total,60*wins/math.max(1,h.travel),G.duration(h.missTime),near.wins,near.total,
            dry and "Dry streak - possible competition" or "No recent dry streak",auc("baseline"),auc("bayes"),auc("logistic")))
        local recovery=h.recovery
        local extra={string.format("Returns within 120s of Empty   %d",recovery.quick)}
        for i,label in ipairs({"Under 1m","1-2m","2-5m","5-15m"}) do
            local b=recovery.bins[i]
            extra[#extra+1]=string.format("%s after Empty   %d/%d routed finds",label,b[1],b[2])
        end
        box:SetText(box:GetText().."\n"..table.concat(extra,"\n"))
        box:SetCursorPosition(0)
        box:ClearFocus()
    end)
    button(169,447,175,"Export training CSV",function() rows=nil export(1) end)
    button(348,447,92,"Previous",function() export((page or 1)-1) end)
    button(444,447,97,"Next page",function() export((page or 0)+1) end)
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
        active:SetText(string.format("Map %d    •    %s    •    Learned weight %.0f%%",map,AI.labels[AI.active(s)],AI.active(s)=="baseline" and 0 or 100*s.influence))
        totals:SetText(string.format("%d training visits    •    %d found    •    %d empty    •    %d observed spots",s.trained,s.wins,s.trained-s.wins,spots))
        local count=#s.scores
        data:SetText(string.format("%d routed checks   •   Comparing the latest %d (%d found, %d empty)",s.checked,count,wins,count-wins))
        values:SetText(count==0 and "Use Navigate and check a stop to start comparing models." or
            string.format("Baseline   %.3f          Bayesian   %.3f          Logistic   %.3f",errors.baseline,errors.bayes,errors.logistic))
        gate:SetText((s.remaining and string.format("At least %d more checks for %.0f%% eligibility",s.remaining,s.nextPercent)
            or "Full sample requirement met").."   •   Auto needs lower error + better rank")
        bar:SetSize(524*math.min(count/100,1),4)
        if count>0 then bar:Show() else bar:Hide() end
        sources:SetText(string.format("%d replayed   •   %d background",s.replayed or 0,s.background or 0))
        background:SetText(G.db.alwaysLearn and "Always Learn: On" or "Always Learn: Off")
        mode:SetText(G.db.shadowOnly and "Model: Baseline" or "Model: Auto")
        explore:SetText("Route: "..G.db.routeMode)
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
