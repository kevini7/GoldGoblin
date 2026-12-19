local G=GoldGoblin
local floor,max,min=math.floor,math.max,math.min

-- Fixed four-hour windows use client-local time. Store the window at capture.
local function slot(now)
    local t=date("*t",now)
    return floor(t.hour/4),t.wday
end
local function median(values)
    table.sort(values)
    local i=#values/2
    return (values[math.ceil(i)]+values[floor(i)+1])/2
end
function G.waitFor(n)
    local interval=n.medianReturn or n.repeatTime or 300
    -- Late misses are weak evidence only. Never infer an exact spawn time.
    local checks,misses=0,0
    for _,v in ipairs(n.visits or {}) do
        if v.routed and v.age and v.age>=interval and v.age<interval+180 then
            checks=checks+1
            if not v.ok then misses=misses+1 end
        end
    end
    if checks>=3 then interval=interval+max(0,180*(misses/checks-.5)) end
    return max(120,min(interval,900))
end
local function ageBand(age)
    if not age or age>3600 then return 4 end
    if age<300 then return 1 end
    if age<600 then return 2 end
    return 3
end

-- Only compare different nearby locations. A correlation cannot establish
-- a shared spawn pool. Record the nearest recently harvested neighbour.
local function neighbour(map,n,now,recent)
    local w,h=G.mapSize(map)
    if not w then return end
    local best,key=120^2
    for _,other in ipairs(recent or (G.db.nodes and G.db.nodes[map]) or {}) do
        if other~=n and other.kind==n.kind and other.harvest and
           now>=other.harvest and now-other.harvest<=180 then
            local d=((other.x-n.x)*w)^2+((other.y-n.y)*h)^2
            if d<best and d>15^2 then
                best=d
                key=string.format("%.4f,%.4f",other.x,other.y)
            end
        end
    end
    return key
end

local function adjust(base,wins,total,strength)
    if total<4 then return base end
    return (base*strength+wins)/(strength+total)
end
function G.predict(n,now,near,hour,day)
    if not hour then hour,day=slot(now) end
    local band=ageBand(n.harvest and now-n.harvest)
    local wins,total=0,0
    local hours,days,ages,pairsSeen=0,0,0,0
    local hw,dw,aw,pw=0,0,0,0
    for _,v in ipairs(n.visits or {}) do
        local hit=v.ok and 1 or 0
        total=total+1
        wins=wins+hit
        if v.hour==hour then hours=hours+1 hw=hw+hit end
        if v.day==day then days=days+1 dw=dw+hit end
        if v.band==band then ages=ages+1 aw=aw+hit end
        if near and v.near==near then pairsSeen=pairsSeen+1 pw=pw+hit end
    end
    local p=(wins+2)/(total+4)
    p=adjust(p,dw,days,24)
    p=adjust(p,hw,hours,16)
    p=adjust(p,aw,ages,12)
    local linked=pairsSeen>=5 and total-pairsSeen>=5 and
        pw/pairsSeen+.2<(wins-pw)/(total-pairsSeen)
    if linked then p=adjust(p,pw,pairsSeen,8) end
    return p,total,linked
end

function G.observe(map,n,result,quantity,now)
    now=now or time()
    n.visits=n.visits or {}
    local visits=n.visits
    if result~="Empty" then n.verified=true end
    local prev=visits[#visits]
    -- Merge manual confirmation and subsequent loot, including vein strikes.
    if prev and prev.ok and result~="Empty" and now-prev.at<60 then
        if result=="Gather" then
            prev.qty=(prev.qty or 0)+quantity
            prev.source=result
            prev.id=n.id
        end
        return
    end
    local near=neighbour(map,n,now)
    local p,count=G.predict(n,now,near)
    local hour,day=slot(now)
    local afterTaken=n.takenAt and (not prev or n.takenAt>prev.at)
    local age=n.harvest and (not n.takenAt or n.harvest>n.takenAt) and now-n.harvest or nil
    local v={at=now,afterTaken=afterTaken,background=result=="Gather" and not G.current or nil,source=result,id=n.id,qty=quantity,ok=result~="Empty",
        hour=hour,day=day,band=ageBand(age),age=age,near=near,
        forecast=count>=3 and p or nil}
    G.AI.learn(map,n,v,p,near)
    if #visits>=60 then table.remove(visits,1) end
    visits[#visits+1]=v
    G.AI.invalidate()
    local returns={}
    for _,entry in ipairs(visits) do
        if entry.source=="Gather" and not entry.afterTaken and entry.age and entry.age>=60 and entry.age<=3600 then
            returns[#returns+1]=entry.age
        end
    end
    n.medianReturn=#returns>0 and median(returns) or nil
    G.record("Observation",map,n.id or n.kind,result,quantity or 0,"prior",count,
        "estimate",v.forecast and floor(v.forecast*100+.5) or "-")
end

function G.model(map)
    local now=time()
    local recent={}
    local hour,day=slot(now)
    for _,n in ipairs(G.db.nodes and G.db.nodes[map] or {}) do
        if n.harvest and now-n.harvest<=180 then recent[#recent+1]=n end
    end
    local prices={}
    return function(n)
        local near=#recent>0 and neighbour(map,n,now,recent) or nil
        local p,count,linked=G.predict(n,now,near,hour,day)
        local state=G.AI.state(map,n.kind)
        local x,key=G.AI.features(n,now,hour,day,near,p)
        local estimates=G.AI.predict(state,x,key,p,n.id)
        G.AI.adjust(map,n,now,near,count,estimates)
        estimates.active=G.AI.active(state)
        p=G.AI.blend(state,estimates)
        if n.id and prices[n.id]==nil then prices[n.id]=G.estimate(n.id) or false end
        local price=prices[n.id]
        local qty=(n.hits or 0)>0 and n.units/n.hits or 1
        local bonus=G.bonusValue(n.id)
        local value=(price or 0)*qty+bonus
        return p,count,(price or bonus>0) and value*p or nil,linked,estimates
    end
end

function G.forecastLabel(p,count)
    if count<3 then return "Learning "..count.."/3" end
    return string.format("~%d%%  %s",floor(p*100+.5),count>=30 and "High" or count>=10 and "Medium" or "Low")
end

function G.zoneEvidence(map,filter)
    local a={hours={},days={},count=0,wins=0,scored=0,error=0,near=0,nearWins=0,imports=0}
    local function add(t,key,hit)
        local b=t[key] or {count=0,wins=0}
        t[key]=b
        b.count=b.count+1
        b.wins=b.wins+hit
    end
    for _,n in ipairs(G.db.nodes and G.db.nodes[map] or {}) do
        if filter=="All" or n.kind==filter then
            if n.imported and not n.verified then a.imports=a.imports+1 end
            for _,v in ipairs(n.visits or {}) do
                local hit=v.ok and 1 or 0
                a.count=a.count+1
                a.wins=a.wins+hit
                add(a.hours,v.hour,hit)
                add(a.days,v.day,hit)
                if v.near then a.near=a.near+1 a.nearWins=a.nearWins+hit end
                if v.forecast then
                    a.error=a.error+(v.forecast-hit)^2
                    a.scored=a.scored+1
                end
            end
        end
    end
    return a
end
