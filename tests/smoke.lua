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
local buttons,inputs={},{}
local miniButtons={}
function CreateFrame(kind,name,parent)
    local w={GetFrameLevel=function() return 2 end,CreateLine=CreateFrame,CreateTexture=CreateFrame,CreateFontString=CreateFrame,IsShown=function() return false end}
    if kind=="EditBox" then inputs[#inputs+1]=w end
    function w:SetText(t)
        self.text=t
        if kind=="Button" then buttons[t]=self end
        if parent and parent==GoldGoblin.mini then miniButtons[t]=self end
    end
    function w:GetText() return rawget(self,"text") or "" end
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
assert(G.value(G.current)==15400 and G.rate(15400,G.current.seconds)==G.money(30800))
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
assert(G.marketStatus:find("0 prices"))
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
local herb,clam,empty=900001,900002,900003
C_Item.GetItemInfo=function(id)
    local names={[herb]="Test Herb",[clam]="Test Clam"}
    if names[id] then return names[id],nil,2,nil,nil,nil,nil,nil,nil,12345,id==herb and 96 or 25 end
end
ITEM_QUALITY_COLORS={[2]={hex="|cff1eff00"}}
G.market[herb]={price=100,at=clock,source="Scan"}
G.start()
G.current.items={[herb]=2,[clam]=3,[empty]=1}
G.current.coins=12
local v,n=G.value(G.current)
assert(v==279 and n==1 and G.estimate(clam)==25)
assert(G.lootRows(G.current)[1].id==herb)
assert(G.itemLabel(herb):find("|cff1eff00Test Herb",1,true))
assert(#G.catalog("TeSt HeRb")==1 and #G.catalog("900002")==1)
do
    local g,s,c=G.coin("Gold"),G.coin("Silver"),G.coin("Copper")
    assert(G.money(0)=="0"..c and G.money(5)=="5"..c)
    assert(G.money(2055)=="20"..s.." 55"..c)
    assert(G.money(99.5)=="1"..s.." 00"..c)
    assert(G.money(9999.5)=="1"..g.." 00"..s.." 00"..c)
    assert(G.rate(55,3600)=="55"..c)
end
local cash=G.money(12345)
for _,metal in ipairs({"Gold","Silver","Copper"}) do assert(cash:find(G.coin(metal),1,true)) end
SlashCmdList.GOLDGOBLIN("cut 0")
assert(G.estimate(herb)==100)
SlashCmdList.GOLDGOBLIN("cut 5")
G.market[herb].price=200
assert(G.estimate(herb)==190)
buttons.Mini:OnClick()
G.mini:OnUpdate(1)
buttons.Open:OnClick()
buttons["End & save"]:OnClick()
local saved=G.db.history[#G.db.history]
assert(saved.value==467 and saved.quotes[clam].source=="Vendor")
buttons["Back to history"]:OnClick()
buttons.Prices:OnClick()
inputs[1]:SetText("Test Herb")
inputs[1]:OnTextChanged()
G.select(herb)
for i,t in ipairs({"1","2","3"}) do inputs[i+2]:SetText(t) end
buttons.Save:OnClick()
assert(G.estimate(herb)==10203 and G.lootRows(saved,true)[1].total==380)
buttons["Use AH"]:OnClick()
assert(G.estimate(herb)==190)
Minimap={GetFrameLevel=function() return 2 end, GetWidth=function() return 140 end}
G.mapButton()
G.map:OnClick("RightButton")
G.map:OnClick("LeftButton")
print("Smart pricing, snapshots, UI controls, search, coins and tracker passed")
buttons.Settings:OnClick()
local fee=inputs[6]
fee:SetText("101")
buttons["Apply fee"]:OnClick()
assert(G.db.cut==5)
fee:SetText("0")
buttons["Apply fee"]:OnClick()
assert(G.db.cut==0)
buttons["Restore 5%"]:OnClick()
assert(G.db.cut==5)
buttons["Auto scan: On"]:OnClick()
events:OnEvent("AUCTION_HOUSE_CLOSED")
local calls=0
a.ReplicateItems=function() calls=calls+1 end
events:OnEvent("AUCTION_HOUSE_SHOW")
assert(calls==0)
buttons["Scan AH now"]:OnClick()
assert(calls==1)
events:OnEvent("AUCTION_HOUSE_CLOSED")
buttons["Auto scan: Off"]:OnClick()
events:OnEvent("AUCTION_HOUSE_SHOW")
assert(calls==2)
buttons["Diagnostics in chat"]:OnClick()
G.db.miniPos={42,75}
buttons["Reset tracker position"]:OnClick()
assert(not G.db.miniPos)
buttons.Dashboard:OnClick()
print("Settings checks passed")
clock=100*86400
local key=2589
for _,d in ipairs({31,30,8,7,1}) do G.recordPrices({[key]=100},clock-d*86400) end
G.recordPrices({[key]=300},clock-86400)
a.GetBrowseResults=function() return {{itemKey={itemID=key},minPrice=250,totalQuantity=3305}} end
events:OnEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
local avg,n=G.average(key,7)
assert(n==2 and avg==200)
avg,n=G.average(key,30)
assert(n==4 and avg==150 and not G.daily[69])
assert(G.daily[100][key]==250 and G.market[key].supply==3305)
G.price(key,999)
local output,hooks={},{}
GameTooltip={
    AddLine=noop, AddDoubleLine=function(_,l,r) output[l]=r end,
    HookScript=function(_,event,fn) hooks[event]=fn end,
    GetItem=function() return "Linen","|Hitem:2589:0|h" end
}
G.installTips()
hooks.OnTooltipSetItem(GameTooltip)
assert(output["vs. 7-day avg"]:find("+25.0%",1,true))
assert(output["Units listed"]=="3305")
hooks.OnTooltipCleared(GameTooltip)
local callback
Enum={TooltipDataType={Item=0}}
TooltipDataProcessor={AddTooltipPostCall=function(_,fn) callback=fn end}
G.installTips()
output={}
callback(GameTooltip,{id=key})
assert(output["30-day avg (4 sampled)"]==G.money(150))
assert(G.bestZone(1)=="Wetlands")
G.load()
assert(G.average(key,7)==200)
GetRealmName=function() return "Elsewhere" end
G.load()
assert(not G.average(key,7))
print("History, realm isolation, trends, supply, personal yield and both tooltip hooks passed")

-- Wetlands regression cases
assert(G.characterLabel("Wizard - Realm 0")=="Wizard")
assert(G.characterLabel("Wizard - ")=="Wizard")
assert(G.characterLabel("Wizard - Real")=="Wizard - Real")
local old=#G.db.history
local sample=993456
G.db.names[sample]="Wetlands Sample"
G.market[sample]={price=699,at=clock-90000,source="Scan"}
local stale=G.catalog("Wetlands Sample","Stale")
assert(#stale==1 and stale[1].price==699 and G.estimate(sample)==nil)
assert(#G.catalog("Wetlands Sample","Live AH")==0)
G.market[sample].at=clock
assert(#G.catalog("Wetlands Sample","Live AH")==1)
zone="Wetlands"
G.showMini()
miniButtons.Start:OnClick()
loot(sample,"Wetlands Sample","x26")
now=now+1843
miniButtons.Pause:OnClick()
assert(not G.current.last)
now=now+20
miniButtons.Resume:OnClick()
G.current.coins=100
local row=G.lootRows(G.current)[1]
assert(row[5]=="99.4%" and math.floor(row.total+.5)==17265)
output={}
hooks.OnTooltipCleared(GameTooltip)
G.tooltip(GameTooltip,sample)
assert(output["Current session"]=="50.8 / hour")
zone="Stormwind City"
G.tick()
now=now+10
miniButtons["End & save"]:OnClick()
local run=G.archive(false)[1]
assert(run[2]=="Wetlands" and run.session.seconds==1853)
assert(run[5]==G.rate(run.session.value,1853))
assert(G.bestZone(sample)=="Wetlands")
buttons["Delete session"]:OnClick()
buttons.Cancel:OnClick()
assert(#G.db.history==old+1)
buttons["Delete session"]:OnClick()
buttons["Confirm delete"]:OnClick()
assert(#G.db.history==old and not G.bestZone(sample))
local records=G.archive(false)
G.sortRows(records,4,true)
for i=2,#records do assert(records[i-1].session.value>=records[i].session.value) end
buttons.Prices:OnClick()
G.frame:OnMouseWheel(-1)
buttons["Show: All"]:OnClick()
print("Beta 2 mini, stale filters, shares, yields, history and deletion passed")

-- Developer diagnostics are opt-in, bounded and independent from saved runs.
assert(not G.debugging() and not G.db.debugLog)
buttons.Settings:OnClick()
buttons["Developer Mode"]:OnClick()
buttons["Logging: Off"]:OnClick()
assert(G.debugging())
for i=1,2015 do G.record("Probe",i) end
assert(#G.db.debugLog==2000 and G.db.debugLog[1]:find("Probe 16$"))
G.start()
loot(998877,"Never export raw chat","x3")
G.cash("You loot 11 Copper")
G.pause()
G.pause()
assert(G.report():find("Unpriced 3"))
G.finish()
events:OnEvent("AUCTION_HOUSE_CLOSED")
events:OnEvent("AUCTION_HOUSE_SHOW")
events:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
events:OnUpdate()
local ok=pcall(G.guarded("Sample",function() error("Fake.lua:27: nil value secret",0) end))
assert(not ok)
buttons["Export diagnostics"]:OnClick()
local report=inputs[7]:GetText()
assert(report:find("Loot 998877 x 3") and report:find("Coins 11"))
assert(report:find("elapsed_ms") and report:find("Fake.lua:27 nil value"))
assert(not report:find("secret") and not report:find("Never export") and not report:find(player))
buttons["Logging: On"]:OnClick()
local off=G.report()
G.record("Private")
assert(G.report()==off)
local count=#G.db.history
buttons["Clear log"]:OnClick()
assert(#G.db.debugLog==2000)
buttons["Confirm clear"]:OnClick()
assert(#G.db.debugLog==0 and #G.db.history==count)
print("Developer Mode export, privacy, cap and clearing passed")

zone="Wetlands"
G.start()
buttons["Goblin Vision"]:OnClick()
assert(not G.mark("Herb"))
local x=.35
C_Map={
    GetBestMapForUnit=function() return 1437 end,
    GetPlayerMapPosition=function() return {GetXY=function() return x,.52 end} end
}
G.setDeveloper(true)
loot(3356,"Kingsblood","x2")
assert(not G.db.nodes)
events:OnEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast",2366)
loot(3356,"Kingsblood","x2")
local nodes=G.db.nodes[1437]
assert(#nodes==1 and nodes[1].id==3356)
assert(G.report():find("Vision Herb 3356 1437 35.00 52.00"))
G.mark("Herb")
assert(nodes[1].count==1)
nodes[1].last=time()-600
G.mark("Herb")
assert(not nodes[1].repeatTime and nodes[1].count==2)
nodes[1].harvest=time()-600
G.mark("Herb",3356,2)
assert(nodes[1].repeatTime>=600 and G.readyAt(nodes[1])>=time()+599)
x=.7
events:OnEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast",2575)
loot(2770,"Copper Ore","x3")
assert(#G.route(1437,x,.52,"All")==0)
for _,n in ipairs(nodes) do n.harvest=time()-1800 end
assert(#nodes==2 and G.route(1437,x,.52,"All")[1].kind=="Ore")
assert(#G.route(1437,x,.52,"Herb")==1)
buttons["Goblin Vision"]:OnClick()
buttons["City pause: Off"]:OnClick()
now=now+60
zone="Stormwind City"
events:OnEvent("ZONE_CHANGED_NEW_AREA")
assert(not G.current.last)
now=now+30
G.cash("You loot 10 Copper")
local cityRun=G.finish()
assert(cityRun.travel==30 and cityRun.seconds==60 and cityRun.coins==0)
local function run(copper)
    zone="Test zone"
    G.start()
    now=now+60
    G.cash("You loot "..copper.." Copper")
    return G.finish()
end
run(20)
assert(G.comparison(run(30)):find("+50.0%",1,true))
print("Vision, city pause and hourly comparison passed")

do
    C_Map.GetMapWorldSize=function() return 1000,500 end
    local east={x=.6,y=.5}
    local d,right,up=G.offset(1437,.5,.5,east,0)
    assert(math.abs(d-100)<.001 and right>99 and up==0)
    d,right,up=G.offset(1437,.5,.5,east,math.pi/2)
    assert(math.abs(right)<.001 and up< -99)
    d,right,up=G.offset(1437,.5,.5,{x=.5,y=.4},math.pi/2)
    assert(math.abs(d-50)<.001 and right>49 and math.abs(up)<.001)
    assert(select(2,G.band(100))==.24 and select(2,G.band(50))==.5)
    assert(select(2,G.band(15))==.88 and select(2,G.band(14))==1)
    function GetPlayerFacing() return 0 end
    local sounds=0
    PlaySound=function() sounds=sounds+1 end
    G.db.navSound=true
    buttons.Navigate:OnClick()
    assert(G.nav.target==nodes[2] and sounds==1)
    G.hud:OnUpdate(.2)
    assert(sounds==1)
    buttons.Pause:OnClick()
    G.visit(1437,nodes[2],x,.52)
    assert(G.nav.stops==0 and G.nav.paused)
    G.hud:OnUpdate(.2)
    buttons.Resume:OnClick()
    G.visit(1438,nodes[2],x,.52)
    assert(G.nav.stops==0)
    G.start()
    events:OnEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast",2575)
    loot(2770,"Copper Ore","x2")
    assert(G.nav.stops==1 and G.nav.target==nodes[1])
    G.finish()
    buttons.Skip:OnClick()
    G.hud:OnUpdate(.2)
    assert(not G.nav.target and G.nav.retry and not nodes[1].misses)
    G.nav.skip[nodes[1]]=time()-1
    now=now+2
    G.hud:OnUpdate(1)
    assert(G.nav.target==nodes[1])
    buttons.Empty:OnClick()
    assert(not nodes[1].misses)
    x=.35
    buttons.Empty:OnClick()
    assert(nodes[1].misses==1 and not G.nav.target)
    x=.7
    buttons.Size:OnClick()
    buttons.Fade:OnClick()
    assert(G.db.hudScale==1.2 and G.db.hudAlpha==.8)

    local pins={}
    local canvas={
        GetWidth=function() return 200 end,GetHeight=function() return 200 end,
        IsVisible=function() return true end,GetZoom=function() return 1 end,
        CreateTexture=function()
            local pin=CreateFrame("Texture")
            function pin:SetPoint(_,_,_,px,py) self.x,self.y=px,py end
            function pin:Hide() self.hidden=true end
            function pin:Show() self.hidden=false end
            pins[#pins+1]=pin
            return pin
        end
    }
    WorldMapFrame={GetCanvas=function() return canvas end,IsShown=function() return true end,
        GetMapID=function() return 1437 end}
    G.worldPins()
    assert(#pins==2 and pins[1].x==70 and pins[1].y==-104)
    Minimap=canvas
    x=.60
    G.miniPins()
    assert(#pins==2)
    G.db.miniPins=true
    G.miniPins()
    assert(#pins==3 and math.abs(pins[3].x-150)<.01)
    GetCVar=function() return "1" end
    GetPlayerFacing=function() return math.pi/2 end
    G.miniPins()
    assert(math.abs(pins[3].y+150)<.01)
    G.db.visionFilter="Herb"
    G.worldPins()
    G.miniPins()
    assert(pins[2].hidden and pins[3].hidden)
    G.db.pinsOff=true
    G.worldPins()
    assert(pins[1].hidden)
end
print("Navigation, compass, route progression, sound and map pins passed")

do
    local spots={}
    G.db.nodes[1437]=spots
    for i=1,8 do spots[i]={x=.6+i*.01,y=.52,kind="Herb",count=1} end
    spots[1].id=3356
    spots[2].id=785
    G.price(3356,1)
    G.price(785,10000)
    assert(G.startRoute("Herb"))
    assert(G.nav.target==spots[2])
    for i=1,8 do
        assert(G.nav.target)
        G.advance("Skip")
    end
    assert(not G.nav.target and G.nav.stops==8)
    zone="Circuit test"
    buttons["Goblin Vision"]:OnClick()
    buttons["Circuit: Off"]:OnClick()
    G.start()
    now=now+600
    G.cash("You loot 20 Copper")
    assert(G.finish().circuit=="A")
    buttons["Circuit: A"]:OnClick()
    G.start()
    now=now+600
    G.cash("You loot 15 Copper")
    G.finish()
    local totals,best=G.circuitStats(zone)
    assert(best=="A" and totals.B.value==15)
    buttons["Circuit: B"]:OnClick()
    buttons["Circuit: C"]:OnClick()
    assert(not G.db.circuit)
end
print("Continuous routing, price weighting and zone circuit comparison passed")

do
    local first={id=3356,kind="Herb",x=.6,y=.52,count=1}
    local second={id=785,kind="Herb",x=.8,y=.52,count=1}
    G.db.nodes[1437]={first,second}
    G.price(3356,100)
    G.price(785,100)
    x=.6
    G.db.visionOff=true
    assert(not G.current and G.startRoute("Herb"))
    assert(G.nav.target==first)
    loot(785,"Mageroyal","x2")
    assert(G.nav.stops==0)
    G.nav.paused=true
    loot(3356,"Kingsblood","x2")
    assert(G.nav.stops==0)
    G.nav.paused=false
    loot(3356,"Kingsblood","x2")
    assert(G.nav.target==second and G.nav.stops==1 and first.reports==1)
    assert(not G.current and not first.harvest)
    now=now+3
    buttons.Found:OnClick()
    assert(G.nav.target==second)
    x=.8
    G.start()
    buttons.Found:OnClick()
    assert(G.nav.stops==2 and not G.nav.target and second.reports==1)
    assert(not next(G.current.items) and G.current.coins==0)
    now=now+3
    second.foundUntil=nil
    G.replan(G.nav)
    loot(785,"Mageroyal","x3")
    assert(G.nav.stops==3 and G.current.items[785]==3)
    G.finish()
end
print("Automatic and manual Found, proximity, pause and session isolation passed")

do
    local map=1437
    G.db.nodes[map]={}
    local result=G.importSpots(map,"1437,3356,23.37,48.58\n1437,3356,23.4,48.6\n1438,3356,33,60\n1437,1,30,40\nbad")
    assert(result=="Added 1 spots. Skipped 4.")
    local n=G.db.nodes[map][1]
    assert(n.imported=="CSV" and not n.verified and not n.visits and n.count==0)
    assert(G.importSpots(map,nil):find("unavailable"))
    local gm={}
    function gm:GetNodesForZone(zone,profession,all)
        assert(zone==map and all)
        return pairs(profession=="Mining" and {[1]=201} or {[2]=411})
    end
    function gm:DecodeLoc(key)
        if key==1 then return .3,.5 end
        return .2337,.4858
    end
    LibStub=function() return {GetAddon=function() return gm end} end
    assert(G.importSpots(map,nil)=="Added 1 spots. Skipped 1.")
    assert(G.db.nodes[map][2].id==2770)
    buttons["Goblin Vision"]:OnClick()
    buttons.Insights:OnClick()
    local route,_,_,plan=G.route(map,.2,.5,"All")
    assert(#route==2 and plan.value>0 and plan.priced>=1 and plan.seconds>12)
    local t=time()-36000
    local function observe(offset,event)
        G.observe(map,n,event,event=="Gather" and 2 or nil,t+offset)
        if event=="Gather" then n.harvest=t+offset end
    end
    observe(0,"Found")
    observe(1,"Gather")
    assert(n.verified and #n.visits==1 and n.visits[1].qty==2)
    observe(301,"Gather")
    observe(901,"Gather")
    observe(1801,"Gather")
    assert(n.medianReturn==600 and G.waitFor(n)==600)
    assert(not n.visits[3].forecast and n.visits[4].forecast)
    local p,count=G.predict(n,t+2701)
    assert(count==4 and p>.5)
    local other={kind="Herb",x=n.x+.06,y=n.y,count=1}
    table.insert(G.db.nodes[map],other)
    for i=1,6 do observe(2000+i*500,"Found") end
    for i=1,6 do
        other.harvest=t+5000+i*500-40
        observe(5000+i*500,"Empty")
    end
    local key=n.visits[#n.visits].near
    local adjusted,_,linked=G.predict(n,t+8100,key)
    assert(key and linked and adjusted<G.predict(n,t+8100))
    local a=G.zoneEvidence(map,"Herb")
    assert(a.count==16 and a.wins==10 and a.near==6 and a.scored==13 and a.error>0)
    assert(a.hours[n.visits[1].hour] and a.days[n.visits[1].day])
    for i=1,65 do observe(9000+i*350,"Empty") end
    assert(#n.visits==60 and G.predict(n,time())<.1)
    assert(G.zoneEvidence(map,"Ore").imports==1)
end
print("Forecasts, repeat visits, time windows, neighbours, imports and retention passed")

do
    local AI=G.AI
    local map=1437
    G.db.learning={}
    G.db.sharedResources={Herb={},Ore={}}
    G.db.routeMode="Profit"
    local s=AI.state(map,"Herb")
    local n={id=3356,kind="Herb",x=x,y=.52,count=0}
    G.db.nodes[map]={n}
    G.nav=nil
    G.db.visionOff=false
    local function advanceClock(dt) now=now+dt clock=clock+dt end
    assert(G.startRoute("Herb"))
    local original=G.nav.decision.prediction
    assert(original.logistic==.5 and original.bayes==.5 and s.trained==0)
    advanceClock(9)
    G.advance("Found")
    assert(s.trained==1 and s.checked==1 and s.scores[1].logistic==.5)
    assert(n.visits[1].travel==9 and s.weights.bias>0)
    G.observe(map,n,"Gather",3)
    assert(s.trained==1 and #n.visits==1 and n.visits[1].qty==3)
    advanceClock(700)
    G.replan(G.nav)
    G.advance("Skip")
    assert(s.trained==1 and s.checked==1)
    advanceClock(700)
    G.replan(G.nav)
    G.advance("Empty")
    assert(s.trained==2 and s.checked==2 and s.wins==1)
    advanceClock(700)
    G.nav=nil
    G.observe(map,n,"Gather",1)
    assert(s.trained==3 and s.checked==2)
    assert(AI.state(map,"Ore").trained==0 and AI.state(999,"Herb").trained==0)
    local bias=s.weights.bias
    G.load()
    assert(AI.state(map,"Herb").weights.bias==bias)
    local csv=AI.export(map,"Herb")
    assert(#csv==4 and csv[2]:find(",1,9,0.500000,0.500000,0.500000,baseline",1,true))
    buttons.Intelligence:OnClick()
    buttons["Export training CSV"]:OnClick()
    assert(inputs[8]:GetText()==table.concat(csv,"\n"))
    buttons["Resource stats"]:OnClick()
    assert(inputs[8]:GetText():find("2/3"))
    assert(AI.routeValue(100,0,.5)==100)
    buttons["Route: Profit"]:OnClick()
    assert(AI.routeValue(100,0,.5)>100)
    buttons["Route: Balanced"]:OnClick()
    assert(AI.routeValue(100,0,.5)>AI.routeValue(100,50,.5))
    buttons["Route: Research"]:OnClick()
    assert(G.db.routeMode=="Discovery")
    buttons["Route: Discovery"]:OnClick()
    assert(G.db.routeMode=="Profit")

    -- Learn a synthetic correlation, then reverse it and check recovery.
    local a=AI.state(1000,"Herb")
    for i=1,300 do
        local y=i%2
        local features={bias=1,context=2*y-1}
        local key=tostring(y)
        local p=AI.predict(a,features,key,.5)
        AI.train(a,features,key,p.logistic,y)
    end
    local learned=AI.predict(a,{bias=1,context=1},"1",.5)
    assert(learned.logistic>.85 and learned.bayes>.70)
    for i=1,100 do
        s.scores[i]={baseline=.5,logistic=.5,bayes=i%2==1 and .9 or .1,y=i%2}
        AI.evaluate(s)
        local weight=i<25 and 0 or i<50 and .15 or i<100 and .35 or 1
        local p=AI.blend(s,{baseline=.5,bayes=.9})
        assert(math.abs(p-(.5+.4*weight))<.00001)
    end
    assert(AI.active(s)=="bayes")
    local _,_,_,_,chosen=G.model(map)(n)
    assert(chosen.active=="bayes")
    buttons["Model: Auto"]:OnClick()
    assert(AI.active(s)=="baseline")
    buttons["Model: Baseline"]:OnClick()
    for i,row in ipairs(s.scores) do row.y=1-row.y end
    AI.evaluate(s)
    assert(AI.active(s)=="baseline")
    for i=1,260 do
        advanceClock(1000)
        assert(G.startRoute("Herb"))
        G.advance(i%2==1 and "Empty" or "Found")
    end
    assert(#s.scores==250 and #n.visits==60)
    for _,row in ipairs(s.scores) do
        assert(row.logistic>0 and row.logistic<1 and row.bayes>0 and row.bayes<1)
    end
end
print("Online learning, pre-outcome scoring, promotion, fallback, persistence and CSV passed")

do
    local AI=G.AI
    G.nav=nil
    G.db.learning={}
    G.db.sharedResources=nil
    local function node(at,ok,trained)
        return {kind="Herb",x=.5,y=.5,visits={{at=at,ok=ok,source=ok and "Found" or "Empty",
            id=3356,hour=0,day=2,predictions=trained and {} or nil}}}
    end
    G.db.nodes={[900]={node(200,false),node(100,true),node(300,true,true)},[1437]={}}
    G.load()
    local s=AI.state(900,"Herb")
    -- Positive first, then negative. Reversing order reverses the bias.
    assert(s.weights.bias<0 and s.trained==2 and s.replayed==2 and s.checked==0)
    G.load()
    assert(s.trained==2 and G.db.sharedResources.Herb[3356].total==3)
    local h=AI.state(1437,"Herb")
    assert(AI.prior(h,3356,.5)>.5 and AI.prior(h,785,.5)==.5)
    assert(AI.prior(AI.state(1437,"Ore"),3356,.5)==.5)
    for i=1,100 do s.scores[i]={y=1,baseline=.5,logistic=.9,bayes=.8} end
    AI.evaluate(s)
    assert(s.remaining==5 and s.winner=="baseline")
    local sessions=#G.db.history
    local function gather()
        events:OnEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast",2366)
        loot(3356,"Kingsblood","x2")
    end
    buttons["Always Learn: On"]:OnClick()
    gather()
    assert(h.trained==0)
    buttons["Always Learn: Off"]:OnClick()
    G.db.visionOff=true
    gather()
    G.db.visionOff=false
    loot(3356,"Kingsblood","x2")
    assert(h.trained==0)
    gather()
    gather()
    assert(h.background==1 and h.trained==1 and h.checked==0)
    assert(not G.current and #G.db.history==sessions and AI.export(1437,"Herb")[2]:match(",0,1$"))
end
print("Replay, shared resource priors, outcome balance and background learning passed")

do
    local AI=G.AI
    local s={scores={}}
    for i=1,42 do
        s.scores[i]={y=i<=5 and 1 or 0,baseline=i<=5 and .6 or .5,
            logistic=i<=5 and .11 or .12,bayes=.5}
    end
    local errors=AI.evaluate(s)
    assert(errors.logistic<errors.baseline and s.winner=="baseline")
    assert(s.auc.baseline==1 and s.auc.logistic==0 and s.auc.bayes==.5)
    assert(s.correction.baseline<0)
    local map=1437
    G.db.nodes={[map]={}}
    G.db.learning={}
    G.nav=nil
    AI.invalidate()
    assert(G.importStarter(map,"Herb"):find("No Classic"))
    local starter=G.starter
    assert(#starter[0]>10000 and #starter[1]>10000)
    G.starter={[0]="3356 -3100 -1100\n3356 -3100 -1100\n2770 -3000 -1050"}
    UnitPosition=function() return -3000,-1000,0,0 end
    assert(G.importStarter(map,"Herb"):find("Added 1"))
    assert(G.importStarter(map,"Herb"):find("Added 0"))
    local n=G.db.nodes[map][1]
    assert(n.imported=="Classic" and not n.verified and not n.visits)
    assert(math.abs(n.x-x-.1)<.0001 and math.abs(n.y-.72)<.0001)
    assert(G.shareSpots(map,"All")=="")
    local other={kind="Herb",visits={}}
    G.db.nodes[999]={other}
    for i=1,10 do
        other.visits[i]={routed=true,ok=false,id=3356,at=time()-i,travel=10,age=350}
    end
    AI.invalidate()
    local p=G.model(map)(n)
    assert(p<.5 and G.waitFor(other)>300)
    local h,dry=AI.conditions(999,"Herb",time())
    assert(dry and h.missTime==100 and not select(2,AI.conditions(map,"Herb",time())))
    local e={baseline=.5,bayes=.5,logistic=.5}
    AI.adjust(map,n,time(),"other",0,e)
    assert(e.baseline==p)
    local localHistory=AI.conditions(map,"Herb",time())
    localHistory.here.near={total=8,wins=0}
    local penalized={baseline=.5,bayes=.5,logistic=.5}
    AI.adjust(map,n,time(),"other",0,penalized)
    assert(penalized.baseline<p)
    AI.invalidate()
    buttons["Goblin Vision"]:OnClick()
    buttons["Start Discovery"]:OnClick()
    assert(G.nav.target==n and G.db.routeMode=="Discovery")
    G.observe(map,n,"Found")
    assert(G.shareSpots(map,"Herb"):find("1437,3356"))
    local k,v,c=G.discoveryStats(map,"All")
    assert(k==1 and v==1 and c==100)
    buttons.Intelligence:OnClick()
    buttons["Route results"]:OnClick()
    assert(inputs[8]:GetText():find("Ranking AUC"))
    G.starter=starter
end
print("Discovery, starter projection, cross-zone transfer, ranking and dry streaks passed")

do
    local function elapse(t) clock=clock+t now=now+t end
    local n={x=x,y=.52,id=3357,kind="Herb",count=0}
    G.db.nodes={[1437]={n}}
    G.db.learning={}
    G.AI.invalidate()
    G.db.visionOff=false
    G.db.alwaysLearn=true
    assert(G.startRoute("Herb"))
    G.advance("Empty")
    assert(G.readyAt(n)==clock+75 and not G.nav.target)
    elapse(27)
    assert(G.mark("Herb",3357,5))
    assert(n.visits[2].sinceEmpty==27 and not n.emptyUntil)
    assert(n.visits[1].source=="Empty" and n.visits[2].source=="Gather")
    local h=G.AI.conditions(1437,"Herb",clock)
    assert(h.recovery.quick==1 and h.recovery.bins[1][2]==0)
    elapse(301)
    G.replan(G.nav)
    G.advance("Empty")
    assert(G.readyAt(n)==clock+30)
    elapse(31)
    G.replan(G.nav)
    G.advance("Empty")
    assert(G.readyAt(n)==clock+60)
    h=G.AI.conditions(1437,"Herb",clock)
    local chance=G.recoveryChance(h.recovery,31,.5)
    assert(chance<.5 and math.abs(G.futureChance(h.recovery,31,chance,60)-.5)<.0001)
    elapse(61)
    G.replan(G.nav)
    local checked=G.AI.state(1437,"Herb").checked
    buttons.Taken:OnClick()
    assert(n.takenCount==1 and not G.nav.target and not G.recentMiss(n))
    assert(G.readyAt(n)==clock+G.waitFor(n) and #n.visits==4)
    assert(G.AI.state(1437,"Herb").checked==checked)
    buttons["Goblin Vision"]:OnClick()
    buttons["Heat: Gathers"]:OnClick()
    assert(buttons["Heat: Taken"])
    elapse(90)
    G.mark("Herb",3357,2)
    assert(n.visits[5].afterTaken and not n.takenUntil)
    G.nav=nil
    G.db.secondary={}
    G.price(2452,1000)
    events:OnEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast",2366)
    loot(2452,"Swiftthistle","x2")
    loot(2450,"Briarthorn","x2")
    assert(G.bonusValue(2450)==500)
    events:OnEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast",2366)
    loot(785,"Mageroyal","x2")
    loot(2452,"Swiftthistle","x1")
    assert(G.bonusValue(785)==250 and G.bonusValue(3357)==0)
    events:OnEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast",2366)
    loot(785,"Mageroyal","x2")
    elapse(4)
    loot(2452,"Swiftthistle","x1")
    assert(G.bonusValue(785)==200 and not G.current)
    G.db.names[2450]=""
    buttons.Intelligence:OnClick()
    buttons["Resource stats"]:OnClick()
    assert(inputs[8]:GetText():find("Swiftthistle"))
end
print("Quick returns, adaptive delays, competition, forecast windows and secondary loot passed")
