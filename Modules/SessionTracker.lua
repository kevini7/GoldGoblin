local G=GoldGoblin
local function bucket()
    return {seconds=0,coins=0,items={}}
end
local capitals={["Stormwind City"]=true,Ironforge=true,Darnassus=true,Orgrimmar=true,
    Undercity=true,["Thunder Bluff"]=true,["Silvermoon City"]=true,["The Exodar"]=true}
local function endTravel(s)
    if s.travelStart then
        s.travel=(s.travel or 0)+math.max(0,GetTime()-s.travelStart)
        s.travelStart=nil
    end
end
function G.tick()
    local s=G.current
    if not s or not s.last then return end
    local now=GetTime()
    local dt=math.max(0,now-s.last)
    s.last=now
    s.seconds=s.seconds+dt
    local b=s.zones[s.zone]
    b.seconds=b.seconds+dt
    local nextZone=G.zone()
    if s.zone~=nextZone then G.record("Zone",nextZone) end
    if s.zone~=nextZone and G.db.cityPause and capitals[nextZone] then
        s.last=nil
        s.travelStart=now
        G.resetCast()
        G.record("City pause",nextZone)
        print("Gold Goblin paused in "..nextZone..". Resume manually or end & save.")
        return
    end
    s.zone=nextZone
    s.zones[s.zone]=s.zones[s.zone] or bucket()
    return s,s.zones[s.zone]
end
local function resume(s)
    endTravel(s)
    s.last=GetTime()
    local nextZone=G.zone()
    if s.zone~=nextZone then G.record("Zone",nextZone) end
    s.zone=nextZone
    s.zones[s.zone]=s.zones[s.zone] or bucket()
end
function G.start()
    if G.current then return end
    local s=bucket()
    s.character=G.characterLabel(UnitName("player").." - "..G.realm)
    s.started=time()
    s.circuit=G.db.circuit
    s.zones={}
    G.current=s
    G.record("Start")
    resume(s)
end
function G.pause()
    local s=G.current
    if not s then return end
    G.resetCast()
    if s.last then G.tick() s.last=nil else resume(s) end
    G.record(s.last and "Resume" or "Pause",G.duration(s.seconds))
end
function G.finish()
    local s=G.current
    if not s then return end
    G.tick()
    s.last=nil
    endTravel(s)
    G.resetCast()
    s.quotes=G.snapshot(s)
    s.cut=G.db.cut or 5
    s.value,s.missing=G.value(s,s.quotes)
    for _,b in pairs(s.zones) do b.value,b.missing=G.value(b,s.quotes) end
    table.insert(G.db.history,s)
    G.record("Finish",G.duration(s.seconds),"coins",s.coins,"value",math.floor(s.value+.5),"unpriced",s.missing)
    G.record("Timing","active",math.floor(s.seconds),"city_pause",math.floor(s.travel or 0))
    G.current=nil
    return s
end
