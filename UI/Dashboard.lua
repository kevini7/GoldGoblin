local G=GoldGoblin
local f=CreateFrame("Frame","GoldGoblinWindow",UIParent)
G.frame=f
f:SetSize(560,494)
f:SetPoint("CENTER")
f:SetFrameStrata("DIALOG")
f:SetClampedToScreen(true)
f:EnableMouse(true)
f:SetMovable(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart",function() f:StartMoving() end)
f:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
f:Hide()
local function bar(y,h,r,g,b)
    local t=f:CreateTexture(nil,"BACKGROUND")
    t:SetPoint("TOPLEFT",0,-y)
    t:SetSize(560,h)
    t:SetColorTexture(r,g,b,.98)
    t:SetDrawLayer("BACKGROUND",y==0 and -2 or 0)
end
bar(0,494,.035,.065,.058)
bar(1,2,.93,.68,.24)
bar(151,26,.12,.19,.15)
local function label(x,y,w,font)
    local l=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    l:SetPoint("TOPLEFT",x,-y)
    l:SetSize(w,20)
    l:SetJustifyH("LEFT")
    l:SetWordWrap(false)
    return l
end
local function button(title,x,y,w,fn)
    local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
    b:SetSize(w,25)
    b:SetPoint("TOPLEFT",x,-y)
    b:SetText(title)
    b:SetScript("OnClick",fn)
    return b
end
label(16,14,151,"GameFontNormalLarge"):SetText("GOLD GOBLIN")
button("Mini",425,10,78,function() G.showMini() end)
button("X",510,10,32,function() f:Hide() end)
local tab,page="Dashboard",1
local summary,confirm
local sorts={}
local function view() return summary and "Summary" or tab end
local function changeSummary(s)
    summary,confirm,page=s,nil,1
end
function G.firstPage() page=1 G.draw() end
local tabs={}
for i,name in ipairs({"Dashboard","History","Zones","Prices","Settings"}) do
    tabs[name]=button(name,18+(i-1)*105,44,101,function() changeSummary(nil) tab=name G.draw() end)
end
local status=label(20,78,526,"GameFontNormal")
local details=label(20,101,526)
local note=label(20,124,526)
local layout={20,245,330,470,545}
local function columns(y,font)
    local cells={}
    for i=1,5 do cells[i]=label(20,y,60,font) end
    return function(row)
        for i,l in ipairs(cells) do
            if layout[i+1] then
                l:ClearAllPoints()
                l:SetPoint("TOPLEFT",layout[i],-y)
                l:SetWidth(layout[i+1]-layout[i]-3)
                l:SetText(row and row[i] and tostring(row[i]) or "")
            else l:SetText("") end
        end
    end
end
local titles=columns(154,"GameFontNormal")
local heads={}
for i=1,5 do
    local b=CreateFrame("Button",nil,f)
    heads[i]=b
    b:SetHighlightTexture("Interface/QuestFrame/UI-QuestTitleHighlight")
    b:SetScript("OnClick",function()
        local old=sorts[view()]
        local desc=i~=1 and not (tab=="History" and not summary and i==2)
        if old and old.key==i then desc=not old.desc end
        sorts[view()]={key=i,desc=desc}
        G.firstPage()
    end)
end
local function header(names)
    if summary or tab=="Dashboard" then layout={20,222,271,398,473,546}
    elseif tab=="History" then layout={14,150,234,304,425,548}
    else layout={20,245,330,470,545} end
    local sort=sorts[view()]
    for i,b in ipairs(heads) do
        if names[i] then
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",layout[i],-151)
            b:SetSize(layout[i+1]-layout[i],26)
            b:Show()
            if sort and sort.key==i then names[i]=names[i]..(sort.desc and " v" or " ^") end
        else b:Hide() end
    end
    titles(names)
end
f:EnableMouseWheel(true)
f:SetScript("OnMouseWheel",function(_,delta)
    if tab~="Settings" then page=page-(delta>0 and 1 or -1) G.draw() end
end)
local lines={}
for i=1,9 do
    local y=180+(i-1)*25
    local hit=CreateFrame("Button",nil,f)
    G.bindTip(hit)
    hit:SetPoint("TOPLEFT",16,-y)
    hit:SetSize(528,23)
    hit:SetHighlightTexture("Interface/QuestFrame/UI-QuestTitleHighlight")
    hit:SetScript("OnClick",function()
        if hit.session then changeSummary(hit.session) G.draw()
        elseif hit.item then
            if tab~="Prices" then tab="Prices" page=1 G.draw() end
            G.select(hit.item)
        end
    end)
    lines[i]={set=columns(y),hit=hit}
end
local prev=button("<",19,410,40,function() page=page-1 G.draw() end)
local counter=label(72,413,86)
local nextPage=button(">",155,410,40,function() page=page+1 G.draw() end)
local start=button("Start",20,451,160,function() G.start() changeSummary(nil) tab="Dashboard" G.draw() end)
local pause=button("Pause",200,451,160,function() G.pause() G.draw() end)
local stop=button("End & save",380,451,160,function() changeSummary(G.finish()) tab="History" G.draw() end)
function G.showResult(result)
    if not result then return end
    G.mini:Hide()
    changeSummary(result)
    tab="History"
    G.draw()
    f:Show()
end
local back=button("Back to history",355,410,185,function() if confirm then confirm=nil else changeSummary(nil) end G.draw() end)
local remove=button("Delete session",205,410,143,function()
    if not summary then return end
    if confirm==summary then
        G.removeSession(summary)
        changeSummary(nil)
    else confirm=summary end
    G.draw()
end)
f:SetScript("OnHide",function() confirm=nil end)
local filters={"All","Live AH","Stale","Missing","Manual","Cache"}
local filterIndex=1
local filter=button("All",169,10,106,function()
    filterIndex=filterIndex%#filters+1
    G.firstPage()
end)
local searchLabel=label(207,412,68,"GameFontNormal")
local fields={}
for i,spec in ipairs({{27,"Item ID"},{132,"Gold"},{225,"Silver"},{293,"Copper"}}) do
    fields[i]=label(spec[1],100,72)
    fields[i]:SetText(spec[2]..(i>1 and " "..G.coin(spec[2]) or ""))
end
G.editor(f,button)
local settings=G.createSettings(f)
local vision=button("Goblin Vision",279,10,140,G.createVision(f))
G.scanButton=button("Scan AH",279,10,140,G.scanNow)
local function enable(w,on) if on then w:Enable() else w:Disable() end end
local retries=0
function G.draw()
    retries=0
    G.tick()
    local s=G.current
    local running=s and s.last
    for name,w in pairs(tabs) do enable(w,name~=tab) end
    enable(start,not s)
    enable(pause,s)
    enable(stop,s)
    pause:SetText(s and not running and "Resume" or "Pause")
    G.editing(tab=="Prices")
    if tab=="Prices" then vision:Hide() else vision:Show() end
    if summary then
        back:Show()
        remove:Show()
        remove:SetText(confirm and "Confirm delete" or "Delete session")
        back:SetText(confirm and "Cancel" or "Back to history")
    else back:Hide() remove:Hide() end
    if tab=="Prices" then
        filter:SetText("Show: "..filters[filterIndex])
        filter:Show()
    else filter:Hide() end
    for _,l in ipairs(fields) do if tab=="Prices" then l:Show() else l:Hide() end end
    searchLabel:SetText(tab=="Prices" and "Search" or "")
    if tab=="Prices" then G.scanButton:SetText(G.scanLabel()) G.scanButton:Show() else G.scanButton:Hide() end
    if tab=="Settings" then
        settings:Show()
        G.refreshSettings()
        return
    end
    settings:Hide()
    details:SetText("")
    note:SetText("")
    local rows={}
    if tab=="Dashboard" then
        status:SetText((running and "Recording" or s and "Paused" or "Ready").."   •   "..G.zone().."   •   "..G.duration(s and s.seconds or 0))
        header({"Item","Qty","Value","Source","Share"})
        if s then
            local value,missing=G.value(s)
            details:SetText("Estimated  "..G.money(value).."      Per hour  "..G.rate(value,s.seconds))
            note:SetText("Coins  "..G.money(s.coins).."    Unpriced  "..missing.."    AH fee  "..(G.db.cut or 5).."%")
            rows=G.lootRows(s,false,value)
        else details:SetText("Start a session to track your loot. Closing this window keeps it running.") end
    elseif tab=="Prices" then
        status:SetText(G.marketStatus)

        header({"Item","ID","Unit price","Source"})
        rows=G.catalog(G.query,filters[filterIndex])
    elseif summary then
        local r=summary
        status:SetText(date("%d %b %H:%M",r.started).."   "..G.characterLabel(r.character)..(r.circuit and ("  ["..r.circuit.."]") or "").."   "..G.duration(r.seconds)..G.comparison(r))
        details:SetText("Total  "..G.money(r.value).."    Per hour  "..G.rate(r.value,r.seconds))
        note:SetText("Coins  "..G.money(r.coins).."    Unpriced  "..r.missing.."    "..(r.cut and ("AH fee  "..r.cut.."%") or "Legacy session")..(r.travel and ("  City pause "..G.duration(r.travel)) or ""))
        if confirm then note:SetText("|cffff9955Permanently remove this run from History, Zones and personal yields?|r") end
        header({"Saved loot","Qty","Value","Source","Share"})
        rows=G.lootRows(r,true)
    else
        local zones=tab=="Zones"
        rows=G.archive(zones)
        status:SetText(zones and "Zone rankings  •  All characters" or "Completed sessions  •  Primary zone by active time")
        details:SetText(zones and "Unpriced units are excluded from saved values." or "Click a run for details or deletion. Click headers to sort.")
        header(zones and {"Zone","Time","Per hour","Missing"} or {"Date / Player","Zone","Time","Total","Per hour"})
    end
    local sort=sorts[view()]
    if sort then G.sortRows(rows,sort.key,sort.desc) end
    local pages=math.max(1,math.ceil(#rows/9))
    page=math.max(1,math.min(page,pages))
    counter:SetText(page.." / "..pages)
    enable(prev,page>1)
    enable(nextPage,page<pages)
    for i,line in ipairs(lines) do
        local row=rows[(page-1)*9+i]
        line.pending=nil
        if tab=="Prices" and row then
            local name=G.resolveName(row.id)
            if not name or not G.info(row.id).icon then line.pending=row end
            local price,source=row.price,row.source
            row[3]=price and G.money(price) or "Unpriced"
            row[4]=source=="Stale" and "|cffffaa55Stale|r" or source
        end
        if row and row.id then row[1]=G.itemLabel(row.id) end
        line.set(row or (i==1 and {"No entries yet","","",""}))
        line.hit.session=row and row.session
        line.hit.item=not summary and row and row.id
        enable(line.hit,line.hit.item or line.hit.session)
    end
end
local elapsed=0
f:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed<.5 then return end
    elapsed=0
    if tab=="Dashboard" then G.draw()
    elseif tab=="Settings" then G.refreshSettings()
    elseif tab=="Prices" and retries<30 then
        retries=retries+1
        for _,line in ipairs(lines) do
            local row=line.pending
            if row then
                local name=G.resolveName(row.id)
                if name then
                    row[1]=G.itemLabel(row.id)
                    line.set(row)
                    if G.info(row.id).icon then line.pending=nil end
                end
            end
        end
    end
end)
