local G=GoldGoblin
function G.catalog(query,filter)
    local rows,ids={},{}
    query=(query or ""):lower()
    for id in pairs(G.market) do ids[id]=true end
    for id in pairs(G.db.names) do ids[id]=true end
    for id in pairs(G.db.prices) do ids[id]=true end
    for id in pairs(ids) do
        local name=G.db.names[id]
        if not name or name=="" then name="Item "..id end
        if query=="" or name:lower():find(query,1,true) or tostring(id):find(query,1,true) then
            local price,source=G.unit(id)
            if source=="Expired" then price,source=G.market[id].price,"Stale" end
            if not filter or filter=="All" or filter==source or
                (filter=="Missing" and not price) or (filter=="Live AH" and
                (source=="Scan" or source=="Browse" or source=="AH")) then
                rows[#rows+1]={name,id,id=id,price=price,source=source,
                    keys={name:lower(),id,price or -1,source}}
            end
        end
    end
    table.sort(rows,function(a,b)
        if a[1]==b[1] then return a.id<b.id end
        return a[1]<b[1]
    end)
    return rows
end
function G.editor(f,button)
    local function field(x,y,w,n)
        local e=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
        e:SetSize(w,25)
        e:SetPoint("TOPLEFT",x,-y)
        e:SetAutoFocus(false)
        e:SetMaxLetters(n)
        e:SetScript("OnEscapePressed",function() e:ClearFocus() end)
        return e
    end
    local search=field(280,410,253,60)
    local id,g,s,c=field(28,119,83,10),field(133,119,63,6),field(226,119,42,2),field(294,119,42,2)
    local function amount(e)
        local v=e:GetText()
        if v=="" then return 0 end
        return v:match("^%d+$") and tonumber(v)
    end
    local function save()
        local gold,silver,copper=amount(g),amount(s),amount(c)
        if gold and silver and copper and g:GetText()..s:GetText()..c:GetText()~=""
            and G.price(amount(id),gold*10000+silver*100+copper) then
            for _,e in ipairs({id,g,s,c}) do e:ClearFocus() end
            G.draw()
        else print("Gold Goblin • Enter an item ID and a price in whole coins.") end
    end
    for _,e in ipairs({g,s,c}) do e:SetScript("OnEnterPressed",save) end
    local submit=button("Save",355,119,80,save)
    local auto=button("Use AH",443,119,94,function()
        local key=amount(id)
        if key and key>0 then G.db.prices[key]=nil G.select(key) G.draw() end
    end)
    search:SetScript("OnTextChanged",function(self)
        G.query=self:GetText()
        G.firstPage()
    end)
    function G.select(key)
        id:SetText(tostring(key))
        local p=G.unit(key)
        if p then p=math.floor(p+.5) end
        g:SetText(p and p>=10000 and tostring(math.floor(p/10000)) or "")
        s:SetText(p and p>=100 and tostring(math.floor(p/100)%100) or "")
        c:SetText(p and tostring(p%100) or "")
        g:SetFocus()
        g:HighlightText()
    end
    function G.editing(on)
        for _,w in ipairs({id,g,s,c,search,submit,auto}) do
            if on then w:Show() else w:Hide() end
        end
    end
end

-- Only request names for visible rows, even with thousands of quotes.
local attempts={}
function G.resolveName(id)
    local name=G.db.names[id]
    if name and name~="" and name~="Item "..id then return name end
    local api=C_Item or {}
    local function lookup(fn,key)
        if type(fn)=="function" then
            local ok,value=pcall(fn,key)
            if ok and type(value)=="string" and value~="" then return value end
        end
    end
    name=lookup(api.GetItemNameByID,id) or lookup(api.GetItemInfo,id) or lookup(GetItemInfo,id)
    if not name and C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo then
        local ok,info=pcall(C_AuctionHouse.GetItemKeyInfo,{itemID=id,itemLevel=0,itemSuffix=0,battlePetSpeciesID=0})
        if ok and type(info)=="table" then name=info.itemName end
    end
    if type(name)=="string" and name~="" then
        G.db.names[id]=name
        return name
    end
    if api.RequestLoadItemDataByID and not attempts[id] then
        attempts[id]=true
        pcall(api.RequestLoadItemDataByID,id)
    end
end
