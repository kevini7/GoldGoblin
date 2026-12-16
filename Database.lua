local G = GoldGoblin
function G.load()
    GoldGoblinDB = GoldGoblinDB or {schema=1, prices={}, names={}, history={}}
    G.db = GoldGoblinDB
    G.db.markets=G.db.markets or {}
    local realm=GetRealmName()
    if not realm or realm=="" then
        local id=GetRealmID and GetRealmID()
        realm=id and ("Realm "..id) or "Unknown realm"
    end
    G.realm=realm
    G.db.markets[realm]=G.db.markets[realm] or {}
    G.market=G.db.markets[realm]
end
