GoldGoblin = {}
local G = GoldGoblin
function G.coin(metal)
    return "|TInterface\\MoneyFrame\\UI-"..metal.."Icon:13:13:0:0|t"
end
local copperFmt="%d"..G.coin("Copper")
local silverFmt="%d"..G.coin("Silver").." %02d"..G.coin("Copper")
local fmt="%d"..G.coin("Gold").." %02d"..G.coin("Silver").." %02d"..G.coin("Copper")
function G.money(c)
    c=math.floor(c+.5)
    if c<100 then return string.format(copperFmt,c) end
    if c<10000 then return string.format(silverFmt,math.floor(c/100),c%100) end
    return string.format(fmt,math.floor(c/10000),math.floor(c/100)%100,c%100)
end
function G.duration(t)
    return string.format("%02d:%02d:%02d", math.floor(t/3600), math.floor(t/60)%60, math.floor(t%60))
end
function G.rate(v,t)
    return t > 0 and G.money(v*3600/t) or "—"
end
function G.zone()
    local z = GetRealZoneText()
    return z and z ~= "" and z or "Unknown"
end
