local G=GoldGoblin
function G.rankings()
    local totals,rows={},{}
    for _,s in ipairs(G.db.history) do
        for name,b in pairs(s.zones) do
            local r=totals[name]
            if not r then
                r={name=name,seconds=0,value=0,missing=0}
                totals[name]=r
                rows[#rows+1]=r
            end
            r.seconds=r.seconds+b.seconds
            r.value=r.value+b.value
            r.missing=r.missing+b.missing
        end
    end
    table.sort(rows,function(a,b)
        if a.seconds==0 or b.seconds==0 then return a.seconds>b.seconds end
        return a.value/a.seconds>b.value/b.seconds
    end)
    return rows
end
