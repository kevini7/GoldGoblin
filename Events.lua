local G=GoldGoblin
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(self,event,msg)
    if event=="ADDON_LOADED" then
        if msg~="GoldGoblin" then return end
        G.load()
        self:UnregisterEvent(event)
        for _,e in ipairs({"CHAT_MSG_LOOT","CHAT_MSG_MONEY","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED","PLAYER_LOGOUT"}) do self:RegisterEvent(e) end
        print("Gold Goblin loaded. Type /gg to open.")
    elseif event=="CHAT_MSG_LOOT" then G.loot(msg)
    elseif event=="CHAT_MSG_MONEY" then G.cash(msg)
    elseif event=="PLAYER_LOGOUT" then G.finish()
    else G.tick() end
end)
SLASH_GOLDGOBLIN1="/gg"
SLASH_GOLDGOBLIN2="/goldgoblin"
SlashCmdList.GOLDGOBLIN=function()
    if G.frame:IsShown() then G.frame:Hide() else G.draw() G.frame:Show() end
end
