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

local function publish(batch,source)
    local count,stamp=0,time()
    for id,p in pairs(batch) do
        G.market[id]={price=p,at=stamp,source=source}
        count=count+1
    end
    G.marketStatus=source.." • "..count.." prices read at "..date("%H:%M",stamp)
    if G.frame:IsShown() then G.draw() end
end

local function browse(a)
    local batch={}
    for _,r in ipairs(a.GetBrowseResults() or {}) do
        if r.itemKey then
            local id=r.itemKey.itemID
            offer(batch,id,r.minPrice)
            if id and not G.db.names[id] and GetItemInfo then
                G.db.names[id]=GetItemInfo(id)
            end
        end
    end
    if next(batch) then publish(batch,"Browse") end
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
            if not prior and scan.batch[id] then
                scan.count=scan.count+1
                if type(name)=="string" then G.db.names[id]=name end
            end
        end
    end
    scan.index=last+1
    if scan.index>=scan.size then
        local batch=scan.batch
        scan=nil
        if next(batch) then
            publish(batch,"Scan")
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
local opened,due,lastSecond
local function remaining()
    local elapsed=time()-(G.db.marketAttempt or 0)
    return elapsed>=0 and math.max(0,930-elapsed) or 0
end
local function countdown()
    local left=remaining()
    if left==0 then return "Ready" end
    return string.format("Scan in %d:%02d",math.floor(left/60),left%60)
end
local function cached(a)
    if not full(a) then return false end
    local ok,n=pcall(a.GetNumReplicateItems)
    return ok and type(n)=="number" and n>0
end
function G.scanNow()
    if not opened then update("Open the Auction House first.") return end
    if scan or G.waiting then G.ahInfo() return end
    if remaining()>0 and cached(C_AuctionHouse) then G.readCached() return end
    G.auctionEvent("AUCTION_HOUSE_SHOW")
    print("Gold Goblin • "..G.marketStatus)
end
local function beginScan(n)
    scan={index=0,size=n,batch={},count=0}
    update(progress())
end
function G.auctionEvent(event,arg)
    local a=C_AuctionHouse or {}
    if event=="AUCTION_HOUSE_CLOSED" then
        opened,due,G.waiting,scan=nil,nil,nil,nil
        if not scan and not G.waiting then update("Open the AH for automatic pricing.") end
    elseif event=="AUCTION_HOUSE_SHOW" then
        opened=true
        if not full(a) or not G.replicationEvent then
            update("Full scan unavailable. Search the AH to capture prices.")
            return
        end
        local now=time()
        if scan or G.waiting then return end
        if remaining()==0 then
            due=nil
            G.db.marketAttempt=now
            G.waiting=now
            update("Requesting AH scan. Keep the auction house open.")
            local ok,result=pcall(a.ReplicateItems)
            if not ok or result==false then
                G.waiting=nil
                due=opened
                update("Scan request failed. Search the AH or try Scan later.")
                print("Gold Goblin • Request failed: "..tostring(result))
            end
        elseif not scan and not G.waiting then
            due=true
            if not next(G.market) and cached(a) then
                G.readCached()
            else
                update("Cooldown • Keep the AH open for automatic retry or search now.")
            end
        end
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
        if not ok then print("Gold Goblin • "..tostring(err)) end
    elseif event=="COMMODITY_SEARCH_RESULTS_UPDATED" and a.GetCommoditySearchResultInfo then
        pcall(commodity,a,arg)
    elseif event=="ITEM_SEARCH_RESULTS_UPDATED" and a.GetItemSearchResultInfo then
        pcall(items,a,arg)
    end
end
function G.auctionTick()
    if scan then
        local ok,err=pcall(readChunk,C_AuctionHouse)
        if not ok then
            scan=nil
            G.marketStatus="Scan error: "..tostring(err)
            print("Gold Goblin • "..G.marketStatus)
        end
    elseif G.waiting and time()-G.waiting>45 then
        G.waiting=nil
        if cached(C_AuctionHouse) then G.readCached() return end
        due=opened
        update("No scan response. Search the AH while waiting.")
    elseif due and opened and not G.waiting and lastSecond~=time() then
        lastSecond=time()
        if remaining()==0 then G.auctionEvent("AUCTION_HOUSE_SHOW")
        elseif G.scanButton and G.scanButton:IsShown() then
            G.scanButton:SetText(countdown())
        end
    end
end
function G.scanLabel()
    if scan then return "Scanning..." end
    if G.waiting then return "Requesting..." end
    if due then return countdown() end
    return "Scan AH"
end
function G.ahInfo()
    local a=C_AuctionHouse or {}
    local n=0
    for _,q in pairs(G.market) do if time()-q.at<ttl then n=n+1 end end
    print("Gold Goblin • "..n.." fresh prices saved on "..G.realm)
    print("Gold Goblin • "..countdown().." • AH "..(opened and "open" or "closed"))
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
            beginScan(n)
            print("Gold Goblin • Reading cached listings. Their age is unknown.")
            return
        end
    end
    print("Gold Goblin • No cached list. Open the AH after the scan cooldown.")
end
