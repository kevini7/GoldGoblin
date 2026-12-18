local G=GoldGoblin
local ttl=86400
G.marketStatus="Open the AH for prices. /gg ah shows support."
function G.unit(id)
    if G.db.prices[id]~=nil then return G.db.prices[id],"Manual" end
    local q=G.market[id]
    if q and time()-q.at<ttl then return q.price,q.source end
    return nil,q and "Expired" or "-"
end

local function offer(batch,id,price)
    if type(id)=="number" and id>0 and type(price)=="number" and price>=1
        and price<=9999999999 and (not batch[id] or price<batch[id]) then
        batch[id]=price
    end
end

local function publish(batch,source,supply)
    local count,stamp=0,time()
    if source~="Cache" then G.recordPrices(batch,stamp) end
    for id,p in pairs(batch) do
        local old=G.market[id]
        if source~="Cache" or not old or stamp-old.at>=ttl then
            G.market[id]={price=p,at=stamp,source=source,supply=supply and supply[id]}
            count=count+1
        end
    end
    G.record("Prices",source,"updated",count)
    G.marketStatus=source.." • "..count.." prices read at "..date("%H:%M",stamp)
    if G.frame:IsShown() then G.draw() end
end

local function browse(a)
    local batch,supply={},{}
    for _,r in ipairs(a.GetBrowseResults() or {}) do
        if r.itemKey then
            local id=r.itemKey.itemID
            offer(batch,id,r.minPrice)
            if id and type(r.totalQuantity)=="number" then
                supply[id]=(supply[id] or 0)+r.totalQuantity
            end
            if id and not G.db.names[id] and GetItemInfo then
                G.db.names[id]=GetItemInfo(id)
            end
        end
    end
    if next(batch) then publish(batch,"Browse",supply) end
end

local function commodity(a,id)
    local batch={}
    for i=1,a.GetNumCommoditySearchResults(id) do
        local r=a.GetCommoditySearchResultInfo(id,i)
        if r then offer(batch,id,r.unitPrice) end
    end
    if next(batch) then publish(batch,"AH") end
end

local function items(a,key)
    local batch={}
    for i=1,a.GetNumItemSearchResults(key) do
        local r=a.GetItemSearchResultInfo(key,i)
        if r and r.buyoutAmount and (r.quantity or 1)>0 then
            offer(batch,key.itemID,r.buyoutAmount/(r.quantity or 1))
        end
    end
    if next(batch) then publish(batch,"AH") end
end

local function full(a)
    return a and type(a.ReplicateItems)=="function" and
        type(a.GetNumReplicateItems)=="function" and type(a.GetReplicateItemInfo)=="function"
end
local scan
local function progress()
    return string.format("Scan %d%% • %d/%d listings • %d items priced",
        math.floor(100*scan.index/scan.size),scan.index,scan.size,scan.count)
end
local function readChunk(a)
    local last=math.min(scan.index+249,scan.size-1)
    for i=scan.index,last do
        local name,_,qty,_,_,_,_,_,_,buyout,_,_,_,_,_,_,id=a.GetReplicateItemInfo(i)
        if type(qty)=="number" and qty>0 and type(buyout)=="number" then
            if type(id)~="number" and buyout>0 and a.GetReplicateItemLink then
                local link=a.GetReplicateItemLink(i)
                id=link and tonumber(link:match("item:(%d+)"))
            end
            local prior=scan.batch[id]
            offer(scan.batch,id,buyout/qty)
            if scan.batch[id] and buyout>0 then
                scan.supply[id]=(scan.supply[id] or 0)+qty
            end
            if not prior and scan.batch[id] then
                scan.count=scan.count+1
                if type(name)=="string" then G.db.names[id]=name end
            end
        end
    end
    scan.index=last+1
    if scan.index>=scan.size then
        if G.debugging() then
            G.record("Scan complete",scan.source,"listings",scan.size,"priced",scan.count,
                "elapsed_ms",math.floor((GetTime()-scan.started)*1000),
                "fps",GetFramerate and math.floor(GetFramerate()) or "-")
        end
        local batch,source,supply=scan.batch,scan.source,scan.supply
        scan=nil
        if next(batch) then
            publish(batch,source,supply)
        else
            G.marketStatus="Scan finished without usable buyouts. Try an AH search."
            if G.frame:IsShown() then G.draw() end
        end
        print("Gold Goblin • "..G.marketStatus)
    else
        G.marketStatus=progress()
        if scan.index%5000==0 and G.frame:IsShown() then G.draw() end
    end
end
local function update(status)
    G.marketStatus=status
    if G.frame:IsShown() then G.draw() end
end
local opened
function G.scanNow()
    if not opened then update("Open the Auction House first.") return end
    if scan or G.waiting then return end
    local a=C_AuctionHouse
    if not full(a) or not G.replicationEvent then
        update("Full scan unavailable. Search the AH to capture prices.")
        return
    end
    G.record("Scan requested")
    G.waiting=time()
    update("Requesting AH scan. Keep the auction house open.")
    local ok,result=pcall(a.ReplicateItems)
    if not ok or result==false then
        G.waiting=nil
        G.logError("Scan request",result)
        update("Scan request failed. Search the AH or retry manually.")
        print("Gold Goblin • Request failed: "..tostring(result))
    end
end
local function beginScan(n,source)
    G.record("Reading",source or "Scan",n)
    scan={started=GetTime(),source=source or "Scan",supply={},index=0,size=n,batch={},count=0}
    update(progress())
end
function G.auctionEvent(event,arg)
    local a=C_AuctionHouse or {}
    if event=="AUCTION_HOUSE_CLOSED" then
        if scan or G.waiting then G.record("Scan cancelled",scan and scan.index or 0) end
        opened,G.waiting,scan=nil,nil,nil
        update("Open the AH for automatic pricing.")
    elseif event=="AUCTION_HOUSE_SHOW" then
        if opened then return end
        opened=true
        if G.db.autoScan==false then update("Auto scan off. Select Scan AH to refresh.") else G.scanNow() end
    elseif event=="REPLICATE_ITEM_LIST_UPDATE" and full(a) then
        -- Notifications may continue after completion. Consume one usable
        -- response per request. Explicit cache reads have their own entry point.
        if not opened or not G.waiting or scan then return end
        local ok,n=pcall(a.GetNumReplicateItems)
        if ok and type(n)=="number" and n>0 then
            G.waiting=nil
            beginScan(n)
        end
    elseif event=="AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" and a.GetBrowseResults then
        local ok,err=pcall(browse,a)
        if not ok then G.logError("Browse",err) print("Gold Goblin • "..tostring(err)) end
    elseif event=="COMMODITY_SEARCH_RESULTS_UPDATED" and a.GetCommoditySearchResultInfo then
        local ok,err=pcall(commodity,a,arg)
        if not ok then G.logError("commodity",err) end
    elseif event=="ITEM_SEARCH_RESULTS_UPDATED" and a.GetItemSearchResultInfo then
        local ok,err=pcall(items,a,arg)
        if not ok then G.logError("items",err) end
    end
end
function G.auctionTick()
    if scan then
        local ok,err=pcall(readChunk,C_AuctionHouse)
        if not ok then
            G.logError("Read scan",err)
            scan=nil
            G.marketStatus="Scan error: "..tostring(err)
            print("Gold Goblin • "..G.marketStatus)
        end
    elseif G.waiting and time()-G.waiting>45 then
        G.waiting=nil
        G.record("Scan timeout")
        update("No scan response. Retry manually or use /gg cached.")
    end
end
function G.scanLabel()
    if scan then return "Scanning..." end
    if G.waiting then return "Requesting..." end
    return "Scan AH"
end
function G.ahInfo()
    local a=C_AuctionHouse or {}
    local n=0
    for _,q in pairs(G.market) do if time()-q.at<ttl then n=n+1 end end
    print("Gold Goblin • "..n.." fresh prices saved on "..G.realm)
    print("Gold Goblin • "..G.scanLabel().." • AH "..(opened and "open" or "closed"))
    if scan then G.marketStatus=progress() end
    print("Gold Goblin • "..G.marketStatus)
    print("Scan: "..tostring(not not (full(a) and G.replicationEvent))..
        " Browse: "..type(a.GetBrowseResults).." Commodity: "..type(a.GetCommoditySearchResultInfo)..
        " Item: "..type(a.GetItemSearchResultInfo))
end

-- Re-read a list already held by the client without requesting another scan.
function G.readCached()
    if scan or G.waiting then G.ahInfo() return end
    local a=C_AuctionHouse
    if full(a) then
        local ok,n=pcall(a.GetNumReplicateItems)
        if ok and type(n)=="number" and n>0 then
            beginScan(n,"Cache")
            print("Gold Goblin • Reading cached listings. Their age is unknown.")
            return
        end
    end
    print("Gold Goblin • No cached list. Open the AH and use /gg scan.")
end
