local G = GoldGoblin
function G.price(id,amount)
    if not id or id<=0 or id%1~=0 or id>2147483647 or
       not amount or amount<0 or amount%1~=0 or amount>9999999999 then return false end
    G.db.prices[id]=amount
    return true
end
function G.value(bucket)
    local value,missing=bucket.coins,0
    for id,n in pairs(bucket.items) do
        local p=G.db.prices[id]
        if p then value=value+p*n else missing=missing+n end
    end
    return value,missing
end
