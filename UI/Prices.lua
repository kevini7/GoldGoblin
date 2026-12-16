local G=GoldGoblin
function G.catalog()
    local rows,ids={},{}
    for id in pairs(G.market) do ids[id]=true end
    for id in pairs(G.db.names) do ids[id]=true end
    for id in pairs(G.db.prices) do ids[id]=true end
    for id in pairs(ids) do
        local p,source=G.unit(id)
        rows[#rows+1]={G.db.names[id] or "Item "..id,id,p and G.money(p) or "Unpriced", source,id=id}
    end
    table.sort(rows,function(a,b) return a[1]<b[1] end)
    return rows
end
function G.editor(f,button)
    local function field(x)
        local e=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
        e:SetSize(120,26)
        e:SetPoint("TOPLEFT",x,-118)
        e:SetAutoFocus(false)
        e:SetMaxLetters(10)
        e:SetScript("OnEscapePressed",function() e:ClearFocus() end)
        return e
    end
    local id,cost=field(30),field(180)
    local function save()
        if G.price(tonumber(id:GetText()),tonumber(cost:GetText())) then
            id:ClearFocus()
            cost:ClearFocus()
            G.draw()
        else print("Gold Goblin • Enter an item ID and whole copper per item.") end
    end
    cost:SetScript("OnEnterPressed",save)
    local submit=button("Save price",330,118,112,save)
    local auto=button("Use AH",450,118,86,function()
        local key=tonumber(id:GetText())
        if key then
            G.db.prices[key]=nil
            cost:SetText("")
            G.draw()
        end
    end)
    function G.select(idNumber)
        id:SetText(tostring(idNumber))
        cost:SetText(tostring(G.db.prices[idNumber] or ""))
        cost:SetFocus()
        cost:HighlightText()
    end
    function G.editing(on)
        for _,w in ipairs({id,cost,submit,auto}) do if on then w:Show() else w:Hide() end end
    end
end
