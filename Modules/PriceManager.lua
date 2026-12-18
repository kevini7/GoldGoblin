local G = GoldGoblin
function G.price(id,amount)
    if not id or id<=0 or id%1~=0 or id>2147483647 or
       not amount or amount<0 or amount%1~=0 or amount>9999999999 then return false end
    G.db.prices[id]=amount
    G.record("Manual price",id,amount)
    return true
end
local data,requested={},{}
function G.info(id)
    if data[id] then return data[id] end
    local get=(C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not get then return {} end
    local name,_,quality,_,_,_,_,_,_,icon,sell=get(id)
    if sell==nil and C_Item and C_Item.RequestLoadItemDataByID and
        (not requested[id] or GetTime()-requested[id]>30) then
        requested[id]=GetTime()
        pcall(C_Item.RequestLoadItemDataByID,id)
    end
    local d={quality=quality,icon=icon,vendor=sell}
    if name and name~="" then
        G.db.names[id]=name
        if sell and icon then data[id]=d end
    end
    return d
end
function G.itemLabel(id)
    local d=G.info(id)
    local color=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[d.quality]
    local hex=color and color.hex or "|cffffffff"
    if hex:sub(1,2)~="|c" then hex="|c"..hex end
    local name=G.db.names[id]
    if not name or name=="" then name="Item "..id end
    return "|T"..(d.icon or 134400)..":17:17|t "..hex..name.."|r"
end
function G.estimate(id)
    local p,source=G.unit(id)
    if source=="Manual" then return p,source end
    local vendor=G.info(id).vendor
    local net=p and p*(100-(G.db.cut or 5))/100
    if vendor and vendor>0 and (not net or vendor>=net) then return vendor,"Vendor" end
    if net then return net,"AH" end
    if vendor==nil and source~="Expired" then return nil,"Unknown" end
    return nil,source=="Expired" and "Stale" or "Missing"
end
function G.snapshot(s)
    local quotes={}
    for id in pairs(s.items) do
        local price,source=G.estimate(id)
        quotes[id]={price=price,source=source}
    end
    return quotes
end
function G.value(bucket,quotes)
    local value,missing=bucket.coins,0
    for id,n in pairs(bucket.items) do
        local p
        if quotes then p=quotes[id].price else p=G.estimate(id) end
        if p then value=value+p*n else missing=missing+n end
    end
    return value,missing
end
function G.lootRows(s,history,amount)
    local base=amount or (history and s.value) or G.value(s)
    local rows={}
    for id,n in pairs(s.items) do
        local p,source
        if history then
            local q=s.quotes and s.quotes[id]
            if q then p,source=q.price,q.source end
        else p,source=G.estimate(id) end
        local total=p and p*n
        local share=total and base>0 and 100*total/base
        local name=G.db.names[id] or tostring(id)
        rows[#rows+1]={name,n,total and G.money(total) or
            (source and "Unpriced" or "No snapshot"),source or "-",
            share and string.format("%.1f%%",share) or "-",id=id,total=total or -1,
            keys={name:lower(),n,total or -1,source or "-",share or -1}}
    end
    table.sort(rows,function(a,b)
        if a.total==b.total then return a.id<b.id end
        return a.total>b.total
    end)
    return rows
end
