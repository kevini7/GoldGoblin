local G=GoldGoblin
function G.characterLabel(name)
    local clean=name:gsub(" %- Realm 0$",""):gsub(" %- Unknown realm$",""):gsub(" %-%s*$","")
    return clean
end
function G.primary(s)
    local best,seconds=nil,-1
    for zone,b in pairs(s.zones) do
        if b.seconds>seconds or (b.seconds==seconds and zone<best) then
            best,seconds=zone,b.seconds
        end
    end
    return best or "Unknown"
end
function G.removeSession(target)
    for i,s in ipairs(G.db.history) do
        if s==target then
            table.remove(G.db.history,i)
            G.invalidateYields()
            return true
        end
    end
    return false
end
function G.archive(zones)
    local rows={}
    if zones then
        for _,r in ipairs(G.rankings()) do
            rows[#rows+1]={r.name,G.duration(r.seconds),G.rate(r.value,r.seconds),r.missing,
                keys={r.name,r.seconds,r.seconds>0 and r.value/r.seconds or -1,r.missing}}
        end
    else
        for i=#G.db.history,1,-1 do
            local s=G.db.history[i]
            local zone=G.primary(s)
            rows[#rows+1]={date("%m/%d %H:%M",s.started).."  "..G.characterLabel(s.character),
                zone,G.duration(s.seconds),G.money(s.value),G.rate(s.value,s.seconds),session=s,
                keys={s.started,zone,s.seconds,s.value,s.seconds>0 and s.value/s.seconds or -1}}
        end
    end
    return rows
end
function G.sortRows(rows,column,desc)
    if not column then return end
    for i,r in ipairs(rows) do r.ordinal=i end
    table.sort(rows,function(a,b)
        local x,y=a.keys[column],b.keys[column]
        if x==y then return a.ordinal<b.ordinal end
        if desc then return x>y end
        return x<y
    end)
end

function G.comparison(r)
    if r.seconds<=0 then return "" end
    for i=#G.db.history,1,-1 do
        if G.db.history[i]==r then
            for j=i-1,1,-1 do
                local old=G.db.history[j]
                if old.seconds>0 and old.value>0 and old.character==r.character and G.primary(old)==G.primary(r) then
                    return string.format("   vs prior %+.1f%%",100*(r.value*old.seconds/(old.value*r.seconds)-1))
                end
            end
            break
        end
    end
    return ""
end
