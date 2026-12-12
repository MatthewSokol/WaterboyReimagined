-- Waterboy Reimagined: who you've already handed water and food to. When a trade that gave someone conjured
-- water or food completes, they're "served" for SERVED_FOR: the party and raid loadouts' + group's trades stop
-- counting their share, so the macro doesn't conjure their stacks a second time. Kept in the saved settings
-- (by the clock, not GetTime), so a /reload or relog keeps it; /wbr served lists them and /wbr served clear
-- forgets them.

local ADDON_NAME, ns = ...

local SERVED_FOR = 90 * 60 -- seconds
ns.SERVED_FOR = SERVED_FOR
local TRADE_SLOTS = 6

local function Now() return (time and time()) or 0 end

-- Conjured water and food (not gems) in your side of the trade window right now: water items, food items.
local function ConjuredInTrade()
    local water, food = 0, 0
    for i = 1, TRADE_SLOTS do
        local link = GetTradePlayerItemLink and GetTradePlayerItemLink(i)
        local id = link and tonumber(link:match("item:(%d+)"))
        local item = id and ns.ITEMS[id]
        if item and item.kind ~= "gem" then
            local _, _, count = GetTradePlayerItemInfo(i)
            count = tonumber(count) or 1
            if item.kind == "water" then water = water + count else food = food + count end
        end
    end
    return water, food
end

-- Seconds until `name` (a player key, "Name-Realm" as ns.UnitFullName gives it) counts again, or nil.
function ns.Served(name)
    local db = ns.DB()
    local at = db and db.served and db.served[name]
    if not at then return nil end
    local left = SERVED_FOR - (Now() - at)
    if left > 0 then return left end
    db.served[name] = nil
    if not next(db.served) then db.served = nil end
end

function ns.MarkServed(name)
    local db = ns.DB()
    db.served = db.served or {}
    db.served[name] = Now()
end

function ns.ClearServed() ns.DB().served = nil end

-- Everyone still served, soonest to count again first: { { name, left }, ... }.
function ns.ServedList()
    local list = {}
    for name in pairs((ns.DB() and ns.DB().served) or {}) do
        local left = ns.Served(name)
        if left then list[#list + 1] = { name = name, left = left } end
    end
    table.sort(list, function(a, b) return a.left < b.left end)
    return list
end

-- /wbr served [clear]
function ns.ServedSlash(args)
    if args[2] and args[2]:lower() == "clear" then
        ns.ClearServed()
        ns.Print("Forgot who you've served: the group loadouts count everyone's trades again.")
        return
    end
    local list = ns.ServedList()
    if #list == 0 then
        ns.Print("Nobody served in the last " .. (SERVED_FOR / 60) .. " minutes. /wbr served clear forgets them.")
        return
    end
    local parts = {}
    for _, s in ipairs(list) do parts[#parts + 1] = string.format("%s (%d min)", s.name, math.ceil(s.left / 60)) end
    ns.Print("Served, not counted in group loadouts for now: " .. table.concat(parts, ", ")
        .. ". /wbr served clear forgets them.")
end

-- Conjured water and food (not gems) in the bags, locked or not (items in the trade window stay in the bags,
-- locked, until the trade completes).
local function BagConjured()
    local n = 0
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local item = info and ns.ITEMS[info.itemID]
            if item and item.kind ~= "gem" then n = n + (info.stackCount or 1) end
        end
    end
    return n
end

-- What the open trade gives and gets right now, with your bags and money to compare with afterwards.
local function Note()
    local name = ns.UnitFullName("NPC")
    if not name then return nil end
    local _, class = UnitClass("NPC")
    local water, food = ConjuredInTrade()
    local money = (GetTargetTradeMoney and tonumber(GetTargetTradeMoney())) or 0
    local cat = ns.TradeCategory and ns.TradeCategory("NPC") -- while the trade partner is still known
    return { name = name, class = class, cat = cat, water = water, food = food, money = money,
        bag = BagConjured(), gold = (GetMoney and GetMoney()) or 0 }
end

local function Worth(t) return t and (t.water + t.food > 0 or t.money > 0) end

local function Complete(t, how)
    if not Worth(t) or t.done then return end
    t.done = true
    ns.Log("verbose", string.format("Trade with %s complete (%s).", t.name, how))
    if t.water + t.food > 0 then
        -- the ledger first: it notes the group goal going down while they still count
        if ns.LedgerTrade then ns.LedgerTrade(t) end
        ns.MarkServed(t.name)
        if ns.CountAutoTrade then ns.CountAutoTrade(t.name) end -- the per-session limit (AutoTrade.lua)
        ns.Journal("served", true, (t.water + t.food) .. " items, " .. how)
        ns.Log("basic", string.format("%s is served: left out of your group loadouts for %d minutes.",
            t.name, SERVED_FOR / 60))
    elseif ns.LedgerTrade then
        ns.LedgerTrade(t) -- a tip with nothing conjured given (a port, say)
    end
end

-- After the window closes: did the conjured items leave your bags, or the tip arrive? Then it completed
-- (a cancelled trade leaves both as they were). The fallback for a client without the "Trade complete." line.
local function CheckClosed(t)
    if not Worth(t) or t.done then return end
    local gave = t.water + t.food
    local itemsGone = gave == 0 or BagConjured() <= t.bag - gave
    local tipIn = t.money == 0 or (GetMoney and GetMoney() >= t.gold + t.money)
    if itemsGone and tipIn and (gave > 0 or GetMoney) then Complete(t, "bags") end
end

-- `latest`: the trade as last seen. `accepted`: as last seen while either side had accepted (any change
-- clears both accepts, so that's what completes; the window may be emptied before the completion news).
local latest, accepted
local f = CreateFrame("Frame")
f:SetScript("OnEvent", function(_, event, a, b)
    if event == "TRADE_SHOW" then
        latest, accepted = Note(), nil
    elseif event == "TRADE_PLAYER_ITEM_CHANGED" or event == "TRADE_TARGET_ITEM_CHANGED"
        or event == "TRADE_MONEY_CHANGED" then
        latest = Note() or latest
    elseif event == "TRADE_ACCEPT_UPDATE" then
        local t = Note()
        if t then latest = t end
        if (a == 1 or b == 1) and Worth(t) then accepted = t end
    elseif event == "UI_INFO_MESSAGE" then
        local msg = type(b) == "string" and b or a -- (type, message) on newer clients, (message) on older
        local complete = rawget(_G, "ERR_TRADE_COMPLETE") or "Trade complete."
        if type(msg) == "string" and (msg == complete or msg:find("Trade complete", 1, true)) then
            Complete(accepted or latest, "message")
        end
    elseif event == "TRADE_CLOSED" then
        local t = accepted or latest
        if Worth(t) and not t.done then C_Timer.After(1, function() CheckClosed(t) end) end
    end
end)
ns.RegisterEvents(f, { "TRADE_SHOW", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_TARGET_ITEM_CHANGED", "TRADE_MONEY_CHANGED",
    "TRADE_ACCEPT_UPDATE", "UI_INFO_MESSAGE", "TRADE_CLOSED" })
