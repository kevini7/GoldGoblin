local G=GoldGoblin
local function rate(wins,count)
    if count==0 then return "No visits" end
    return string.format("%d/%d   %.0f%%",wins,count,wins*100/count)
end

function G.createInsights(parent)
    local p=CreateFrame("Frame",nil,parent)
    p:SetAllPoints()
    p:SetFrameLevel(parent:GetFrameLevel()+10)
    p:EnableMouse(true)
    local bg=p:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.035,.065,.058,1)
    local function label(x,y,w,font)
        local l=p:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
        l:SetPoint("TOPLEFT",x,-y)
        l:SetWidth(w)
        l:SetJustifyH("LEFT")
        return l
    end
    local function button(x,y,w,name,fn)
        local b=CreateFrame("Button",nil,p,"UIPanelButtonTemplate")
        b:SetPoint("TOPLEFT",x,-y)
        b:SetSize(w,25)
        b:SetText(name)
        b:SetScript("OnClick",fn)
    end
    local title=label(18,15,293,"GameFontNormalLarge")
    local openAI=G.createIntelligence(p)
    button(316,9,134,"Intelligence",function() openAI(G.db.visionFilter) end)
    button(455,9,86,"Back",function() p:Hide() end)
    local summary=label(18,48,526,"GameFontNormal")
    label(18,78,238,"GameFontNormal"):SetText("Local time   •   Found / visits")
    label(285,78,246,"GameFontNormal"):SetText("Day   •   Found / visits")
    local hours,days={},{}
    for i=1,7 do
        days[i]=label(285,82+i*19,245)
        if i<=6 then hours[i]=label(18,82+i*19,244) end
    end
    local nearby=label(18,241,524)
    local accuracy=label(18,265,524)
    local instructions=label(18,301,524,"GameFontNormal")
    label(18,325,524):SetText("Paste one row per spot using map ID, item ID, X %, Y %. Only this zone is imported.")
    local scroll=CreateFrame("ScrollFrame","GoldGoblinImportScroll",p,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",20,-348)
    scroll:SetSize(488,59)
    local box=CreateFrame("EditBox",nil,scroll)
    box:SetSize(482,59)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(ChatFontNormal or GameFontHighlight)
    box:SetScript("OnEscapePressed",function() box:ClearFocus() end)
    scroll:SetScrollChild(box)
    local message=label(18,459,526)
    local map,filter
    local function refresh()
        local a=G.zoneEvidence(map,filter)
        summary:SetText(string.format("%s   •   %s   •   %d unverified imports",filter,rate(a.wins,a.count),a.imports))
        for i,l in ipairs(hours) do
            local b=a.hours[i-1]
            l:SetText(string.format("%02d–%02d      %s",(i-1)*4,i*4,b and rate(b.wins,b.count) or "–"))
        end
        local names={"Sun","Mon","Tue","Wed","Thu","Fri","Sat"}
        for i,l in ipairs(days) do
            local b=a.days[i]
            l:SetText(names[i].."      "..(b and rate(b.wins,b.count) or "–"))
        end
        nearby:SetText("After a nearby gather   "..rate(a.nearWins,a.near).."     Other visits   "..rate(a.wins-a.nearWins,a.count-a.near))
        accuracy:SetText(a.scored>0 and string.format("Forecast error %.3f across %d visits. Lower is better. A 50%% guess scores 0.250.",a.error/a.scored,a.scored)
            or "Forecast scoring starts after three observations at the same spot.")
    end
    local function import(text)
        box:ClearFocus()
        message:SetText(G.importSpots(map,text))
        refresh()
    end
    button(18,420,108,"Import CSV",function() import(box:GetText()) end)
    button(129,420,161,"Import GatherMate2",function() import(nil) end)
    button(293,420,91,"Starter",function()
        message:SetText(G.importStarter(map,filter))
        refresh()
    end)
    button(387,420,76,"Share",function()
        local rows=G.shareSpots(map,filter)
        box:SetText(rows)
        box:SetFocus()
        box:HighlightText()
        message:SetText(rows=="" and "No confirmed spots yet." or "Ctrl+C copies confirmed coordinates only. Nothing is sent.")
    end)
    button(466,420,76,"Clear",function() box:SetText("") end)
    p:SetScript("OnHide",function() box:ClearFocus() end)
    p:Hide()
    return function(selected)
        map=G.position()
        if not map then print("Gold Goblin • No zone coordinates available.") return end
        filter=selected
        title:SetText("Insights   •   "..G.zone())
        instructions:SetText("Import spots    •    Example format    "..map..",3356,23.37,48.58")
        message:SetText("Starter adds unverified Classic spots. Share copies confirmed spots to the box.")
        refresh()
        p:Show()
    end
end
