local G=GoldGoblin
-- One closing observation per UTC day. Keep today plus 30 comparison days.
function G.trimDays(today)
    for day in pairs(G.daily) do
        if day<today-30 then G.daily[day]=nil end
    end
end
function G.recordPrices(batch,stamp)
    local day=math.floor(stamp/86400)
    G.trimDays(day)
    G.daily[day]=G.daily[day] or {}
    for id,p in pairs(batch) do G.daily[day][id]=p end
end
function G.average(id,days)
    local today=math.floor(time()/86400)
    local total,count=0,0
    for d=today-days,today-1 do
        local p=G.daily[d] and G.daily[d][id]
        if p then total=total+p count=count+1 end
    end
    if count>0 then return total/count,count end
end

-- Aggregate saved zone time once, including visits without the item.
local zones,history,size
function G.invalidateYields() history=nil end
function G.bestZone(id)
    local h=G.db.history
    if history~=h or size~=#h then
        zones,history,size={},h,#h
        for _,s in ipairs(h) do
            for name,b in pairs(s.zones) do
                if b.seconds>0 then
                    local z=zones[name] or {seconds=0,items={}}
                    zones[name]=z
                    z.seconds=z.seconds+b.seconds
                    for key,n in pairs(b.items) do z.items[key]=(z.items[key] or 0)+n end
                end
            end
        end
    end
    local best,rate,seconds=nil,0
    local units,duration=0,0
    for name,z in pairs(zones) do
        units=units+(z.items[id] or 0)
        duration=duration+z.seconds
        local r=(z.items[id] or 0)*3600/z.seconds
        if r>rate then best,rate,seconds=name,r,z.seconds end
    end
    return best,rate,seconds,duration>0 and units*3600/duration or nil
end
