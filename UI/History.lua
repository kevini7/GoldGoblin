local G=GoldGoblin
function G.archive(zones)
    local rows={}
    if zones then
        for _,r in ipairs(G.rankings()) do
            rows[#rows+1]={r.name,G.duration(r.seconds),G.rate(r.value,r.seconds),r.missing}
        end
    else
        for i=#G.db.history,1,-1 do
            local s=G.db.history[i]
            rows[#rows+1]={date("%m/%d %H:%M",s.started).."  "..s.character,G.duration(s.seconds),G.money(s.value),s.missing,session=s}
        end
    end
    return rows
end
