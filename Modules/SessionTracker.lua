local G=GoldGoblin
local function bucket()
    return {seconds=0,coins=0,items={}}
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
    s.zone=G.zone()
    s.zones[s.zone]=s.zones[s.zone] or bucket()
    return s,s.zones[s.zone]
end
local function resume(s)
    s.last=GetTime()
    s.zone=G.zone()
    s.zones[s.zone]=s.zones[s.zone] or bucket()
end
function G.start()
    if G.current then return end
    local s=bucket()
    s.character=UnitName("player").." - "..GetRealmName()
    s.started=time()
    s.zones={}
    G.current=s
    resume(s)
end
function G.pause()
    local s=G.current
    if not s then return end
    if s.last then G.tick() s.last=nil else resume(s) end
end
function G.finish()
    local s=G.current
    if not s then return end
    G.tick()
    s.last=nil
    s.value,s.missing=G.value(s)
    for _,b in pairs(s.zones) do b.value,b.missing=G.value(b) end
    table.insert(G.db.history,s)
    G.current=nil
end
