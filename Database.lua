local G = GoldGoblin
function G.load()
    GoldGoblinDB = GoldGoblinDB or {schema=1, prices={}, names={}, history={}}
    G.db = GoldGoblinDB
    G.db.hoverHerbs=nil
    G.db.markets=G.db.markets or {}
    local realm=GetRealmName()
    if not realm or realm=="" then
        local id=GetRealmID and GetRealmID()
        realm=id and ("Realm "..id) or "Unknown realm"
    end
    G.realm=realm
    G.db.markets[realm]=G.db.markets[realm] or {}
    G.market=G.db.markets[realm]
    G.db.daily=G.db.daily or {}
    G.db.daily[realm]=G.db.daily[realm] or {}
    G.daily=G.db.daily[realm]
    G.trimDays(math.floor(time()/86400))
    G.AI.initialize()
end
