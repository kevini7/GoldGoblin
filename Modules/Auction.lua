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
        if r.itemKey then offer(batch,r.itemKey.itemID,r.minPrice) end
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
local function readChunk(a)
    local last=math.min(scan.index+249,scan.size-1)
    for i=scan.index,last do
        local _,_,qty,_,_,_,_,_,_,buyout,_,_,_,_,_,_,id=a.GetReplicateItemInfo(i)
        if type(qty)=="number" and qty>0 and type(buyout)=="number" then
            offer(scan.batch,id,buyout/qty)
        end
    end
    scan.index=last+1
    if scan.index>=scan.size then
        local batch=scan.batch
        scan=nil
        publish(batch,"Scan")
        print("Gold Goblin • "..G.marketStatus)
    end
end
local function update(status)
    G.marketStatus=status
    if G.frame:IsShown() then G.draw() end
end
local function failed()
    scan=nil
    update("Scan unavailable. Search at the AH. Type /gg ah for details.")
end
function G.auctionEvent(event,arg)
    local a=C_AuctionHouse or {}
    if event=="AUCTION_HOUSE_SHOW" then
        local now=time()
        if full(a) and G.replicationEvent and now-(G.db.marketAttempt or 0)>=930 then
            G.db.marketAttempt=now
            G.waiting=now
            update("Requesting AH scan. Keep the auction house open.")
            local ok,result=pcall(a.ReplicateItems)
            if not ok or result==false then G.waiting=nil failed() end
        elseif not scan and not G.waiting then
            update("Search the AH to refresh prices. /gg ah shows support.")
        end
    elseif event=="REPLICATE_ITEM_LIST_UPDATE" and full(a) then
        G.waiting=nil
        local ok,n=pcall(a.GetNumReplicateItems)
        if ok and type(n)=="number" and n>0 then
            scan={index=0,size=n,batch={}}
            update("Reading "..n.." auction listings...")
        else failed() end
    elseif event=="AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" and a.GetBrowseResults then
        if not pcall(browse,a) then failed() end
    elseif event=="COMMODITY_SEARCH_RESULTS_UPDATED" and a.GetCommoditySearchResultInfo then
        if not pcall(commodity,a,arg) then failed() end
    elseif event=="ITEM_SEARCH_RESULTS_UPDATED" and a.GetItemSearchResultInfo then
        if not pcall(items,a,arg) then failed() end
    end
end
function G.auctionTick()
    if scan then
        if not pcall(readChunk,C_AuctionHouse) then failed() end
    elseif G.waiting and time()-G.waiting>45 then
        G.waiting=nil
        failed()
    end
end
function G.ahInfo()
    local a=C_AuctionHouse or {}
    print("Gold Goblin • "..G.marketStatus)
    print("Scan: "..tostring(not not (full(a) and G.replicationEvent))..
        " Browse: "..type(a.GetBrowseResults).." Commodity: "..type(a.GetCommoditySearchResultInfo)..
        " Item: "..type(a.GetItemSearchResultInfo))
end
