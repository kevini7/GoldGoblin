local G=GoldGoblin
local shown=setmetatable({},{__mode="k"})
local function line(t,label,value)
    t:AddDoubleLine(label,tostring(value),.87,.88,.8,1,1,1)
end
function G.tooltip(t,id)
    if not G.db or not id or shown[t]==id then return end
    shown[t]=id
    local q=G.market[id]
    local current=q and time()-q.at<86400
    local vendor=G.info(id).vendor
    local estimate,source=G.estimate(id)
    t:AddLine(" ")
    t:AddLine("GOLD GOBLIN   •   Per unit",1,.79,.2)
    if current then
        local stamp=q.source=="Cache" and "cached" or date("%m/%d %H:%M",q.at)
        line(t,"AH  •  "..stamp,G.money(q.price))
        if q.supply then line(t,"Units listed",q.supply) end
    elseif q then
        line(t,"Stale AH  •  "..date("%m/%d %H:%M",q.at),G.money(q.price))
    else
        line(t,"AH","No quote")
    end
    if vendor and vendor>0 then line(t,"Vendor",G.money(vendor)) end
    if estimate then line(t,"Estimate  •  "..source,G.money(estimate)) end
    local week=G.average(id,7)
    for _,days in ipairs({7,30}) do
        local avg,n=G.average(id,days)
        if avg then line(t,days.."-day avg ("..n.." sampled)",G.money(avg)) end
    end
    if week and current and q.source~="Cache" then
        local change=(q.price/week-1)*100
        local color=change>0 and "|cff62df98" or change<0 and "|cffff8373" or "|cffcccccc"
        line(t,"vs. 7-day avg",color..string.format("%+.1f%%",change).."|r")
    elseif current and not week and q.source~="Cache" then
        line(t,"Trend","Collecting history")
    end
    if not estimate then
        t:AddLine("No current value. Search the AH or set a manual price.",1,.75,.4,true)
    end
    local s=G.current
    if s and s.seconds>0 then
        line(t,"Current session",string.format("%.1f / hour",(s.items[id] or 0)*3600/s.seconds))
    end
    local zone,rate,seconds,overall=G.bestZone(id)
    if s and overall then line(t,"All saved runs",string.format("%.1f / hour",overall)) end
    if zone then
        line(t,"Best saved zone",zone.." ("..G.duration(seconds)..")")
        line(t,"Saved zone yield",string.format("%.1f / hour",rate))
        if estimate then line(t,"This item / hour",G.money(estimate*rate)) end
    end
end

local function clear(t) shown[t]=nil end
local function legacy(t)
    local _,link=t:GetItem()
    if link then G.tooltip(t,tonumber(link:match("item:(%d+)"))) end
end
function G.installTips()
    if not GameTooltip then return end
    local modern=TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
    local kind=Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
    local installed=modern and kind and pcall(modern,kind,function(t,d)
        if (t==GameTooltip or t==ItemRefTooltip) and d and d.id then G.tooltip(t,d.id) end
    end)
    for _,t in ipairs({GameTooltip,ItemRefTooltip}) do
        pcall(t.HookScript,t,"OnTooltipCleared",clear)
        t:HookScript("OnHide",clear)
        if not installed then pcall(t.HookScript,t,"OnTooltipSetItem",legacy) end
    end
end

function G.bindTip(hit)
    hit:SetScript("OnEnter",function(self)
        if not self.item or not GameTooltip then return end
        local id=self.item
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        clear(GameTooltip)
        GameTooltip:SetText(G.itemLabel(id))
        G.tooltip(GameTooltip,id)
        GameTooltip:Show()
    end)
    hit:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
end
