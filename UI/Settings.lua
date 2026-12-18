local G=GoldGoblin
function G.createSettings(parent)
    local panel=CreateFrame("Frame",nil,parent)
    panel:SetSize(558,371)
    panel:SetPoint("TOPLEFT",1,-74)
    panel:SetFrameLevel(parent:GetFrameLevel()+8)
    panel:EnableMouse(true)
    local bg=panel:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.035,.065,.058,1)
    local function text(x,y,w,title,gold)
        local t=panel:CreateFontString(nil,"OVERLAY",gold and "GameFontNormal" or "GameFontHighlight")
        t:SetPoint("TOPLEFT",x,-y)
        t:SetSize(w,20)
        t:SetJustifyH("LEFT")
        t:SetWordWrap(false)
        t:SetText(title)
        return t
    end
    local function button(x,y,w,title,fn)
        local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
        b:SetPoint("TOPLEFT",x,-y)
        b:SetSize(w,25)
        b:SetText(title)
        b:SetScript("OnClick",fn)
        return b
    end
    for _,y in ipairs({141,251}) do
        local rule=panel:CreateTexture(nil,"ARTWORK")
        rule:SetPoint("TOPLEFT",20,-y)
        rule:SetSize(518,1)
        rule:SetColorTexture(.75,.63,.32,.45)
    end
    text(20,5,220,"AUCTION HOUSE",true)
    local auto=button(326,3,212,"",function()
        G.db.autoScan=G.db.autoScan==false
        G.refreshSettings()
    end)
    local status=text(20,34,518,"")
    local scan=button(20,62,156,"Scan AH now",G.scanNow)
    button(187,62,161,"Read cached list",G.readCached)
    button(359,62,179,"Diagnostics in chat",G.ahInfo)
    text(20,100,520,"Auto scan runs once per visit. Cached listings may be out of date.")
    local title=text(20,153,510,"",true)
    text(20,183,145,"Auction fee (%)")
    local fee=CreateFrame("EditBox",nil,panel,"InputBoxTemplate")
    fee:SetPoint("TOPLEFT",166,-181)
    fee:SetSize(70,25)
    fee:SetAutoFocus(false)
    fee:SetMaxLetters(6)
    local hint=text(20,215,520,"")
    local function reset()
        fee:SetText(tostring(G.db.cut or 5))
        fee:ClearFocus()
        hint:SetText("Use 0 for gross prices. Saved sessions keep their original values.")
    end
    local function save()
        local v=tonumber(fee:GetText():match("^%d+$") or "")
        if not v or v>100 then
            hint:SetText("|cffff9955Enter a whole percentage from 0 to 100.|r")
            return
        end
        G.db.cut=v
        reset()
        hint:SetText("Saved for all characters. Manual prices take priority.")
        G.refreshSettings()
    end
    fee:SetScript("OnEnterPressed",save)
    fee:SetScript("OnEscapePressed",reset)
    button(255,180,128,"Apply fee",save)
    button(391,180,147,"Restore 5%",function() fee:SetText("5") save() end)
    text(20,264,250,"MINI TRACKER",true)
    text(20,291,518,"Drag to move. Right-click the minimap coin to open the tracker.")
    button(20,323,245,"Open mini tracker",function() G.showMini() end)
    button(274,323,264,"Reset tracker position",function()
        G.db.miniPos=nil
        G.showMini()
    end)
    panel:SetScript("OnShow",reset)
    local openDiagnostics,diagnostics=G.createDiagnostics(panel)
    button(324,261,214,"Developer Mode",openDiagnostics)
    panel:SetScript("OnHide",function() fee:ClearFocus() diagnostics:Hide() end)
    function G.refreshSettings()
        auto:SetText(G.db.autoScan==false and "Auto scan: Off" or "Auto scan: On")
        status:SetText(G.marketStatus)
        title:SetText("VALUATION   •   Current fee "..(G.db.cut or 5).."%")
        local state=G.scanLabel()
        if state=="Scan AH" then scan:SetText("Scan AH now") scan:Enable()
        else scan:SetText(state) scan:Disable() end
    end
    panel:Hide()
    return panel
end
