local G=GoldGoblin
local limit=2000
function G.debugging()
    return G.db and G.db.developer==true
end
function G.record(kind,...)
    if not G.debugging() then return end
    local log=G.db.debugLog or {}
    G.db.debugLog=log
    local parts={date("%m/%d %H:%M:%S",time()),kind}
    for i=1,select("#",...) do
        local value=select(i,...)
        parts[#parts+1]=tostring(value):gsub("[|%c]"," ")
    end
    if #log>=limit then table.remove(log,1) end
    log[#log+1]=table.concat(parts," ")
end
function G.setDeveloper(enabled)
    if enabled then G.db.developer=true end
    G.record("Logging",enabled and "on" or "off")
    G.db.developer=enabled
end
function G.logItem(id,n)
    if not G.debugging() then return end
    local p,source=G.estimate(id)
    local q=G.market[id]
    local vendor=G.info(id).vendor
    local _,quote=G.unit(id)
    G.record("Loot",id,"x",n,"AH",q and q.price or "-",quote,"vendor",vendor or "-",
        "quote_epoch",q and q.at or "-","fps",GetFramerate and math.floor(GetFramerate()) or "-",
        "fee%",G.db.cut or 5,"used",source,p or "-","total",p and math.floor(p*n+.5) or "-")
end
-- Whitelist code locations and error classes. Never persist raw error text.
function G.logError(where,err)
    if not G.debugging() then return end
    local msg=tostring(err)
    local class="Lua error"
    for _,phrase in ipairs({"nil value","bad argument","attempt to index","arithmetic","blocked","timeout"}) do
        if msg:find(phrase,1,true) then class=phrase break end
    end
    G.record("Error",where,msg:match("([%w_]+%.lua:%d+)") or "-",class)
end
-- Preserve the normal error path without replacing the game's global handler.
function G.guarded(where,fn)
    return function(...)
        if not G.debugging() then return fn(...) end
        local ok,err=pcall(fn,...)
        if not ok then
            G.logError(where,err)
            error(err,0)
        end
    end
end
function G.report()
    local version,build,_,api="unknown","-","-","-"
    if GetBuildInfo then version,build,_,api=GetBuildInfo() end
    local log=G.db.debugLog or {}
    local rows={"Gold Goblin 1.4.0-beta11 | diagnostics",
        string.format("Client %s  Build %s  Interface %s",tostring(version),tostring(build),tostring(api)),
        "Logging "..(G.debugging() and "on" or "off").."  Events "..#log.."/"..limit,
        "Amounts in copper. Times use the client clock."}
    if G.debugging() and G.current then
        local s=G.current
        local total,missing=G.value(s)
        rows[#rows+1]=string.format("Active seconds %d  Total %.0f  Hourly %.0f  Unpriced %d",
            math.floor(s.seconds),total,s.seconds>0 and total*3600/s.seconds or 0,missing)
    end
    for _,entry in ipairs(log) do rows[#rows+1]=entry end
    return table.concat(rows,"\n")
end
