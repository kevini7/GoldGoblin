local G = GoldGoblin
function G.load()
    GoldGoblinDB = GoldGoblinDB or {schema=1, prices={}, names={}, history={}}
    G.db = GoldGoblinDB
end
