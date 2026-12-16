local G = GoldGoblin
function G.load()
    GoldGoblinDB = GoldGoblinDB or {schema=1, prices={}, names={}, history={}}
    G.db = GoldGoblinDB
    G.db.markets=G.db.markets or {}
    local realm=GetRealmName()
    G.db.markets[realm]=G.db.markets[realm] or {}
    G.market=G.db.markets[realm]
end
