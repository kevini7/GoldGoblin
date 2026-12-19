local G=GoldGoblin

-- The interval is an upper bound on a return, not a spawn timestamp.
local function window(seconds)
    return seconds<60 and 1 or seconds<120 and 2 or seconds<300 and 3 or 4
end

function G.recoveryHistory(nodes,kind)
    local h={quick=0,bins={{0,0},{0,0},{0,0},{0,0}}}
    for _,n in ipairs(nodes) do
        if n.kind==kind then
            local prev
            for _,v in ipairs(n.visits or {}) do
                if prev and prev.source=="Empty" and not v.afterTaken then
                    local dt=v.at-prev.at
                    if dt>=0 and dt<=900 then
                        if v.ok and dt<=120 then h.quick=h.quick+1 end
                        -- Incidental finds inform repeat timing only.
                        if v.routed then
                            local b=h.bins[window(dt)]
                            b[1]=b[1]+(v.ok and 1 or 0)
                            b[2]=b[2]+1
                        end
                    end
                end
                prev=v
            end
        end
    end
    return h
end

function G.emptyDelay(n)
    local delay,streak=75,0
    local visits=n.visits or {}
    for i=#visits,1,-1 do
        local v=visits[i]
        if v.ok or time()-v.at>600 or v.afterTaken then break end
        streak=streak+1
    end
    for i=#visits,2,-1 do
        local a,b=visits[i-1],visits[i]
        local dt=b.at-a.at
        if a.source=="Empty" and b.ok and not b.afterTaken and dt>=0 and dt<=120 then
            delay=math.max(30,math.min(delay,dt))
            break
        end
    end
    return math.min(300,delay*2^math.min(4,math.max(0,streak-1)))
end

function G.recoveryChance(h,age,base)
    if age<0 or age>900 then return base end
    local b=h.bins[window(age)]
    return (b[1]+base*12)/(b[2]+12)
end

function G.futureChance(h,age,chance,dt)
    local b=h.bins[window(age)]
    local prior=(chance*(b[2]+12)-b[1])/12
    return G.recoveryChance(h,age+dt,prior)
end

function G.taken(n)
    local now=time()
    n.takenAt=now
    n.takenCount=(n.takenCount or 0)+1
    n.emptyUntil=nil
    n.takenUntil=now+G.waitFor(n)
    n.lastEmpty=nil
end

function G.recentMiss(n)
    local v=n.visits and n.visits[#n.visits]
    if v and v.source=="Empty" and (not n.takenAt or v.at>n.takenAt) then return v.at end
end

-- Pair bonus loot with a recognized gathering cast, in either loot order.
function G.bonusLoot(quantity)
    local cast=G.pendingGather
    if cast and cast.kind=="Herb" and GetTime()-cast.at<=8 then
        cast.bonus=quantity
    elseif G.bonusLink and GetTime()-G.bonusLink.at<=3 then
        local stats=G.bonusLink.stats
        stats.units=stats.units+quantity
        G.bonusLink=nil
    end
end

function G.bonusSample(id,qty)
    if id~=785 and id~=2450 then return end
    G.db.secondary=G.db.secondary or {}
    local stats=G.db.secondary[id] or {checks=0,units=0}
    G.db.secondary[id]=stats
    stats.checks=stats.checks+1
    stats.units=stats.units+(qty or 0)
    if not qty then G.bonusLink={at=GetTime(),stats=stats} end
end

function G.bonusValue(id)
    local s=G.db.secondary and G.db.secondary[id]
    if s and s.units>0 then
        return (G.estimate(2452) or 0)*s.units/(s.checks+3)
    end
    return 0
end
