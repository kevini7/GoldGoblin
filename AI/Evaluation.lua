local G=GoldGoblin
local AI=G.AI
local names={"baseline","bayes","logistic"}
AI.labels={baseline="Baseline",bayes="Bayesian",logistic="Logistic"}

local stages={{25,5,.15},{50,10,.35},{100,15,1}}
function AI.evaluate(state)
    local total=#state.scores
    local wins=0
    state.correction={}
    local errors={baseline=0,bayes=0,logistic=0}
    for _,row in ipairs(state.scores) do
        wins=wins+row.y
        for _,key in ipairs(names) do
            state.correction[key]=(state.correction[key] or 0)+(row.y-row[key])/(total+25)
            errors[key]=errors[key]+(row[key]-row.y)^2/total
        end
    end
    -- Pairwise ranking with half credit for ties, bounded to 250 checks.
    state.auc={}
    if wins>0 and wins<total then
        for _,key in ipairs(names) do
            local sorted={}
            for i,row in ipairs(state.scores) do sorted[i]=row end
            table.sort(sorted,function(a,b) return a[key]<b[key] end)
            local points,miss,i=0,0,1
            while i<=total do
                local j,hits=i,0
                while j<=total and sorted[j][key]==sorted[i][key] do
                    hits=hits+sorted[j].y
                    j=j+1
                end
                local ties=j-i-hits
                points=points+hits*(miss+ties/2)
                miss=miss+ties
                i=j
            end
            state.auc[key]=points/(wins*(total-wins))
        end
    end
    local winner="baseline"
    state.influence=0
    state.remaining=nil
    for _,stage in ipairs(stages) do
        local missing=math.max(stage[1]-total,math.max(0,stage[2]-wins)+math.max(0,stage[2]-(total-wins)))
        if missing>0 then
            state.remaining=missing
            state.nextPercent=stage[3]*100
            break
        end
        state.influence=stage[3]
    end
    if state.influence>0 then
        for _,key in ipairs(names) do
            if errors[key]+.01<=errors.baseline and state.auc[key]>math.max(.5,state.auc.baseline) and errors[key]<errors[winner] then winner=key end
        end
    end
    state.winner=winner
    return errors,wins
end

function AI.active(state)
    return not G.db.shadowOnly and state.winner or "baseline"
end

function AI.blend(state,estimates)
    local key=AI.active(state)
    local fraction=key=="baseline" and 0 or state.influence
    estimates.influence=fraction
    estimates.blended=estimates.baseline*(1-fraction)+estimates[key]*fraction
    return estimates.blended
end

-- Freeze all estimates when deciding where to send the player. Never
-- substitute a prediction made after the player has arrived for this score.
function AI.commit(nav,target,prediction)
    if nav.target~=target or not nav.decision then
        nav.decision=target and {at=GetTime(),prediction=prediction} or nil
    end
end

function AI.learn(map,n,v,p,near)
    local state=AI.state(map,n.kind)
    local x,key,miss=AI.features(n,v.at,v.hour,v.day,near,p)
    local before=AI.predict(state,x,key,p,n.id)
    local y=v.ok and 1 or 0
    v.sinceEmpty=miss
    v.itemPrice=n.id and G.estimate(n.id) or nil
    v.predictions=before
    local nav=G.nav
    local decision=nav and nav.decision
    if decision and not nav.paused and nav.map==map and nav.target==n and decision.prediction then
        local chosen=decision.prediction
        nav.decision=nil
        v.travel=math.floor(math.max(0,GetTime()-decision.at)+.5)
        v.routed=true
        v.predictions=chosen
        v.forecast=chosen.blended or chosen[chosen.active]
        local scores=state.scores
        if #scores>=250 then table.remove(scores,1) end
        scores[#scores+1]={baseline=chosen.baseline,bayes=chosen.bayes,logistic=chosen.logistic,y=y}
        state.checked=state.checked+1
        AI.evaluate(state)
    end
    AI.train(state,x,key,before.logistic,y)
    if v.background then state.background=(state.background or 0)+1 end
    AI.resourceVisit(state,n.kind,n.id,y)
    if not v.ok then n.lastEmpty=v.at end
end

function AI.export(map,kind)
    local rows={"map,kind,x_pct,y_pct,item,epoch,day,period,source,found,qty,price_copper,harvest_age,empty_age,nearby,routed,travel_seconds,baseline,bayesian,logistic,active,influence,blended,after_taken,replayed,background"}
    local function prob(p) return p and string.format("%.6f",p) or "" end
    for _,n in ipairs(G.db.nodes and G.db.nodes[map] or {}) do
        if kind==n.kind then
            for _,v in ipairs(n.visits or {}) do
                local a=v.predictions or {}
                rows[#rows+1]=table.concat({map,kind,string.format("%.3f",100*n.x),string.format("%.3f",100*n.y),
                    v.id or "",v.at,v.day,v.hour,v.source,v.ok and 1 or 0,v.qty or "",v.itemPrice or "",
                    v.age or "",v.sinceEmpty or "",v.near and 1 or 0,v.routed and 1 or 0,v.travel or "",
                    prob(a.baseline),prob(a.bayes),prob(a.logistic),a.active or "",prob(a.influence),prob(a.blended),v.afterTaken and 1 or 0,v.replayed and 1 or 0,v.background and 1 or 0},",")
            end
        end
    end
    return rows
end
