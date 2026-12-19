local G=GoldGoblin
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",G.guarded("Event",function(self,event,msg,cast,spell)
    if event=="ADDON_LOADED" then
        if msg~="GoldGoblin" then return end
        G.load()
        pcall(self.RegisterEvent,self,"UNIT_SPELLCAST_SUCCEEDED")
        G.record("Addon loaded","fee%",G.db.cut or 5)
        G.mapButton()
        G.installTips()
        self:UnregisterEvent(event)
        for _,e in ipairs({"CHAT_MSG_LOOT","CHAT_MSG_MONEY","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED","PLAYER_LOGOUT"}) do self:RegisterEvent(e) end
        for _,e in ipairs({"AUCTION_HOUSE_CLOSED","AUCTION_HOUSE_SHOW","REPLICATE_ITEM_LIST_UPDATE",
            "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED","COMMODITY_SEARCH_RESULTS_UPDATED",
            "ITEM_SEARCH_RESULTS_UPDATED"}) do
            local ok,result=pcall(self.RegisterEvent,self,e)
            if e=="REPLICATE_ITEM_LIST_UPDATE" then G.replicationEvent=ok and result~=false end
        end
        self:SetScript("OnUpdate",G.guarded("Auction tick",G.auctionTick))
        print("Gold Goblin loaded. Type /gg to open.")
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" then G.gatherCast(msg,spell)
    elseif event=="CHAT_MSG_LOOT" then G.loot(msg)
    elseif event=="CHAT_MSG_MONEY" then G.cash(msg)
    elseif event=="PLAYER_LOGOUT" then G.finish()
    elseif event=="ZONE_CHANGED" or event=="ZONE_CHANGED_NEW_AREA" then G.tick()
    else G.auctionEvent(event,msg) end
end))
SLASH_GOLDGOBLIN1="/gg"
SLASH_GOLDGOBLIN2="/goldgoblin"
SlashCmdList.GOLDGOBLIN=function(msg)
    if msg=="ah" then G.ahInfo() return end
    if msg=="scan" then G.scanNow() return end
    if msg=="cached" then G.readCached() return end
    if msg=="mini" then G.showMini() return end
    local cut=msg and tonumber(msg:match("^cut (%d+)$"))
    if cut and cut<=100 then G.db.cut=cut G.draw() print("Gold Goblin AH fee "..cut.."%") return end
    G.toggle()
end
