GoldGoblin = {}
local G = GoldGoblin
function G.money(c)
    c = math.floor(c + .5)
    return string.format("%dg %02ds %02dc", math.floor(c/10000), math.floor(c/100)%100, c%100)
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
