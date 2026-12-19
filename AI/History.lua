local G=GoldGoblin
local AI=G.AI

-- Reconstruct inputs using only earlier visits. Never score historical rows.
local function replay(map,rows)
    table.sort(rows,function(a,b)
        if a.v.at==b.v.at then return a.order<b.order end
        return a.v.at<b.v.at
    end)
    for _,entry in ipairs(rows) do
        local v,n=entry.v,entry.snapshot
        local state=AI.state(map,n.kind)
        local y=v.ok and 1 or 0
        n.id=v.id
        if not v.predictions and not v.replayed then
            n.harvest=v.age and v.at-v.age or n.harvest
            local base=G.predict(n,v.at,v.near,v.hour,v.day)
            local x,key=AI.features(n,v.at,v.hour,v.day,v.near,base)
            local before=AI.predict(state,x,key,base,v.id)
            AI.train(state,x,key,before.logistic,y)
            state.replayed=(state.replayed or 0)+1
            v.replayed=true
        end
        -- Beta 1 already trained the local model, but had no resource totals.
        AI.resourceVisit(state,n.kind,v.id,y)
        n.visits[#n.visits+1]=v
        if not v.ok then n.lastEmpty=v.at end
        if v.source=="Gather" then n.harvest=v.at end
    end
end

function AI.initialize()
    AI.invalidate()
    local db=G.db
    if not db.routeMode then
        db.routeMode=db.explore==false and "Profit" or "Balanced"
        db.explore=nil
    end
    if db.alwaysLearn==nil then db.alwaysLearn=true end
    if not db.sharedResources then
        db.sharedResources={Herb={},Ore={}}
        for map,nodes in pairs(db.nodes or {}) do
            local rows={}
            for _,node in ipairs(nodes) do
                local snapshot={kind=node.kind,x=node.x,y=node.y,visits={}}
                for _,v in ipairs(node.visits or {}) do
                    if type(v.at)=="number" and type(v.ok)=="boolean" and v.hour and v.day and
                       (v.source=="Found" or v.source=="Gather" or v.source=="Empty") then
                        rows[#rows+1]={v=v,snapshot=snapshot,order=#rows+1}
                    end
                end
            end
            replay(map,rows)
        end
    end
    for _,zone in pairs(db.learning or {}) do
        for _,state in pairs(zone) do AI.evaluate(state) end
    end
end
