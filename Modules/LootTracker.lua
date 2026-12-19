local G=GoldGoblin
-- Match client-provided self loot messages, including indexed placeholders.
local function pattern(fmt)
    local p=fmt:gsub("%%[1-9]%$","%%"):gsub("([%^%$%(%)%.%[%]%*%+%-%?])","%%%1")
    return "^"..p:gsub("%%%%","%%"):gsub("%%s","(.-)"):gsub("%%d","(%%d+)").."$"
end
function G.loot(msg)
    local s,b=G.tick()
    if G.bonusLink and GetTime()-G.bonusLink.at>3 then G.bonusLink=nil end
    if not s and not G.pendingGather and not G.bonusLink and not (G.nav and G.nav.target and not G.nav.paused) then return end
    local id=tonumber(msg:match("|Hitem:(%d+)"))
    if not id then return end
    for _,key in ipairs({"LOOT_ITEM_SELF_MULTIPLE","LOOT_ITEM_PUSHED_SELF_MULTIPLE","LOOT_ITEM_SELF","LOOT_ITEM_PUSHED_SELF"}) do
        local fmt=_G[key]
        if fmt then
            local a,c=msg:match(pattern(fmt))
            if a then
                local n=tonumber(c) or tonumber(a) or 1
                if s then
                    G.db.names[id]=msg:match("|h%[(.-)%]|h") or ("Item "..id)
                    s.items[id]=(s.items[id] or 0)+n
                    b.items[id]=(b.items[id] or 0)+n
                    G.logItem(id,n)
                end
                if id==2452 and G.canGather() then G.bonusLoot(n) end
                local marked=(s or G.pendingGather) and G.gatherLoot(id,n)
                if marked and not s then G.db.names[id]=msg:match("|h%[(.-)%]|h") or ("Item "..id) end
                -- Only direct self loot can confirm a stop without a cast.
                if not marked and not key:find("PUSHED") then G.targetLoot(id) end
                return
            end
        end
    end
end
function G.cash(msg)
    local s,b=G.tick()
    if not s then return end
    for _,fmt in pairs({YOU_LOOT_MONEY,LOOT_MONEY_SPLIT,LOOT_MONEY_SPLIT_GUILD,YOU_LOOT_MONEY_GUILD}) do
        local amount=msg:match(pattern(fmt))
        if amount then
            local total=0
            for factor,unit in pairs({[10000]=GOLD_AMOUNT,[100]=SILVER_AMOUNT,[1]=COPPER_AMOUNT}) do
                total=total+factor*(tonumber((amount:match(pattern(unit):sub(2,-2)))) or 0)
            end
            s.coins=s.coins+total
            b.coins=b.coins+total
            G.record("Coins",total)
            return
        end
    end
end
