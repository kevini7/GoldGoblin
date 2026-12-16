local now,zone,player=0,"Wetlands","Mage"
function GetTime() return now end
function GetRealZoneText() return zone end
function UnitName() return player end
function GetRealmName() return "Forever" end
time,date=os.time,os.date
SlashCmdList={}
LOOT_ITEM_SELF="You receive loot: %s."
LOOT_ITEM_SELF_MULTIPLE="You receive loot: %sx%d."
YOU_LOOT_MONEY="You loot %s"
GOLD_AMOUNT,SILVER_AMOUNT,COPPER_AMOUNT="%d Gold","%d Silver","%d Copper"
local events
local function noop() end
function CreateFrame()
    local w={CreateTexture=CreateFrame,CreateFontString=CreateFrame,IsShown=function() return false end}
    function w:SetScript(key,fn)
        self[key]=fn
        if key=="OnEvent" then events=self end
    end
    return setmetatable(w,{__index=function() return noop end})
end
for file in io.lines("GoldGoblin.toc") do if file:match("%.lua$") then dofile(file) end end
events:OnEvent("ADDON_LOADED","GoldGoblin")
SlashCmdList.GOLDGOBLIN()
local G=GoldGoblin
G.start()
assert(G.price(1,950) and G.price(2,285) and not G.price(3,-1))
local function loot(id,name,count)
    events:OnEvent("CHAT_MSG_LOOT","You receive loot: |cff00ff00|Hitem:"..id..":0|h["..name.."]|h|r"..count..".")
end
loot(1,"Swiftthistle","x12")
loot(2,"Kingsblood","x14")
G.loot("Someone receives loot: |Hitem:1|h[Test]|h.")
G.cash("You loot 10 Copper")
now=1800
G.draw()
assert(G.value(G.current)==15400 and G.rate(15400,G.current.seconds)=="3g 08s 00c")
G.pause()
now=2100
loot(1,"Swiftthistle","")
zone="Westfall"
G.pause()
loot(3,"Cloth","")
assert(select(2,G.value(G.current))==1)
G.price(3,100)
now=2700
G.finish()
G.finish()
G.price(3,999)
assert(#G.db.history==1 and G.db.history[1].value==15500)
assert(G.rankings()[1].seconds==1800 and G.rankings()[2].seconds==600)
player="Divine Dummy"
G.load()
G.start()
G.cash("You loot 1 Gold, 2 Silver, 3 Copper")
now=5700
events:OnEvent("PLAYER_LOGOUT")
assert(G.db.history[2].value==10203 and G.db.prices[3]==999)
assert(G.rankings()[2].seconds==3600 and G.rankings()[2].value==10303)
assert(#G.catalog()==3 and #G.archive(false)==2 and #G.archive(true)==2)
print("Smoke tests passed")
local requests=0
C_AuctionHouse={
    ReplicateItems=function() requests=requests+1 end,
    GetNumReplicateItems=function() return 251 end,
    GetReplicateItemInfo=function(i)
        return "Test",0,10,0,0,0,0,0,0,i==250 and 1250 or 2000,0,0,0,0,0,0,3
    end,
    GetBrowseResults=function() return {{itemKey={itemID=4},minPrice=345}} end,
    GetNumCommoditySearchResults=function() return 1 end,
    GetCommoditySearchResultInfo=function() return {unitPrice=333} end,
    GetNumItemSearchResults=function() return 1 end,
    GetItemSearchResultInfo=function() return {buyoutAmount=200,quantity=4} end
}
events:OnEvent("AUCTION_HOUSE_SHOW")
events:OnEvent("AUCTION_HOUSE_SHOW")
assert(requests==1)
events:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
G.auctionTick()
assert(not G.market[3])
G.auctionTick()
assert(G.unit(3)==999)
G.db.prices[3]=nil
assert(G.unit(3)==125 and G.db.history[1].value==15500)
C_AuctionHouse.ReplicateItems=nil
events:OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
assert(G.unit(4)==345)
events:OnEvent("COMMODITY_SEARCH_RESULTS_UPDATED",4)
assert(G.unit(4)==333)
events:OnEvent("ITEM_SEARCH_RESULTS_UPDATED",{itemID=4})
assert(G.unit(4)==50)
G.market[4].at=time()-86401
assert(G.unit(4)==nil)
G.load()
assert(G.unit(3)==125)
GetRealmName=function() return "Other" end
G.load()
assert(G.unit(3)==nil)
print("Auction tests passed")
local a=C_AuctionHouse
a.ReplicateItems=function() end
a.GetNumReplicateItems=function() return 65789 end
a.GetReplicateItemInfo=function(i)
    return "Herb",0,5,0,0,0,0,0,0,i==65788 and 100 or 500
end
a.GetReplicateItemLink=function(i) return "|Hitem:"..(100+i%5000)..":0|h[Herb]|h" end
events:OnEvent("AUCTION_HOUSE_CLOSED")
events:OnEvent("AUCTION_HOUSE_SHOW")
for tick=1,264 do
    events:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
    events:OnUpdate()
    if tick==100 then
        assert(G.marketStatus:find("25000/65789") and not G.market[100])
    end
end
assert(G.unit(888)==20 and G.marketStatus:find("5000 prices"))
G.ahInfo()
print("Large scan passed")
a.GetNumReplicateItems=function() return 1 end
SlashCmdList.GOLDGOBLIN("cached")
events:OnUpdate()
assert(G.marketStatus:find("1 prices"))
local clock=100000
time=function() return clock end
GetRealmName=function() return "" end
GetRealmID=function() return 42 end
G.load()
assert(G.realm=="Realm 42")
a.GetNumReplicateItems=function() return 0 end
local hits=0
a.ReplicateItems=function() hits=hits+1 end
events:OnEvent("AUCTION_HOUSE_CLOSED")
G.db.marketAttempt=clock
events:OnEvent("AUCTION_HOUSE_SHOW")
assert(hits==1 and G.waiting)
events:OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
assert(G.unit(4)==345)
local found=false
for _,row in ipairs(G.catalog()) do if row.id==4 then found=true end end
assert(found)
clock=clock+30
events:OnUpdate()
assert(hits==1)
clock=clock+46
events:OnUpdate()
events:OnEvent("AUCTION_HOUSE_CLOSED")
clock=clock+1000
events:OnUpdate()
assert(hits==1)
G.market[4]=nil
G.db.marketAttempt=clock-10
a.GetNumReplicateItems=function() return 1 end
G.readCached()
events:OnUpdate()
assert(G.unit(100)==100 and hits==1)
print("Immediate request, search visibility, blank realm and cached recovery passed")
G.db.names[2589],G.db.names[2996]=nil,nil
local loads=0
C_Item={RequestLoadItemDataByID=function() loads=loads+1 end}
a.GetBrowseResults=function() return {{itemKey={itemID=2589},minPrice=21},{itemKey={itemID=2996},minPrice=83}} end
events:OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
assert(not G.resolveName(2589) and not G.resolveName(2589) and loads==1)
C_Item.GetItemInfo=function(id) if id==2589 then return "Linen Cloth" end end
a.GetItemKeyInfo=function(key) if key.itemID==2996 then return {itemName="Bolt of Linen Cloth"} end end
assert(G.resolveName(2589)=="Linen Cloth" and G.unit(2589)==21)
assert(G.resolveName(2996)=="Bolt of Linen Cloth" and G.unit(2996)==83)
print("Delayed names and browse pricing passed")

-- Reproduce repeated list notifications even after a full pass.
events:OnEvent("AUCTION_HOUSE_CLOSED")
clock=clock+1000
local reads=0
a.GetNumReplicateItems=function() return 65596 end
a.GetReplicateItemInfo=function(i)
    reads=reads+1
    return "Test",0,1,0,0,0,0,0,0,200,0,0,0,0,0,0,1+i%5896
end
events:OnEvent("AUCTION_HOUSE_SHOW")
for i=1,1000 do
    events:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
    events:OnUpdate()
end
assert(reads==65596 and G.marketStatus:find("5896 prices") and hits==2)
events:OnEvent("AUCTION_HOUSE_CLOSED")
events:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
events:OnUpdate()
assert(reads==65596)
clock=clock+1000
events:OnEvent("AUCTION_HOUSE_SHOW")
events:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
events:OnUpdate()
assert(reads==65846 and hits==3)
print("Duplicate notifications ignored and next request accepted")

events:OnEvent("AUCTION_HOUSE_CLOSED")
a.GetNumReplicateItems=function() return 1 end
events:OnEvent("AUCTION_HOUSE_SHOW")
for i=1,2 do
    G.scanNow()
    assert(hits==3+i)
    events:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
    events:OnUpdate()
    assert(G.scanLabel()=="Scan AH")
    events:OnEvent("AUCTION_HOUSE_SHOW")
    assert(hits==3+i)
    if i==1 then SlashCmdList.GOLDGOBLIN("scan") end
end
a.ReplicateItems=function() return false end
G.scanNow()
assert(not G.waiting and G.marketStatus:find("failed"))
print("Immediate rescan, duplicate protection and rejection passed")
