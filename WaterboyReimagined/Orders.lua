-- Temporary orders: other addons (Opportunist, when a customer agrees to buy water) tell Waterboy that a player
-- is coming for some stacks. Until a completed trade with them, or 15 minutes, the conjure macro aims for those
-- stacks on top of the loadout, and a trade with that player fills exactly them, highest rank first.
-- Nothing is ever cast here: the macro still conjures one item per press. Orders live until /reload only.
--
--   WaterboyReimaginedAPI.AddTemporaryOrder(name, waterStacks, foodStacks, source) -> true | false
local ADDON_NAME, ns = ...

local ORDER_FOR = 15 * 60 -- seconds
local orders = {}         -- [first name, lower case] = { name, water, food, source, entry, ends = GetTime() }

-- "Grimbold", "Grimbold Stonebrook" and "Grimbold-Realm" all give "grimbold": players match by first name.
local function FirstKey(name) return ns.PlayerKey(name):match("^%S+") end

local function Changed()
    if ns.UpdateConjure then ns.UpdateConjure() end
    if ns.RefreshConfig then ns.RefreshConfig() end
end

-- Drop orders whose time is up. Returns true when one went.
local function Prune()
    local now, gone = GetTime(), false
    for k, o in pairs(orders) do
        if now >= o.ends then
            orders[k], gone = nil, true
            ns.Log("basic", o.name .. "'s order ran out: back to your loadout.")
        end
    end
    return gone
end

-- The order for a player's name (any of the forms above), or nil.
function ns.OrderFor(name)
    if type(name) ~= "string" then return end
    Prune()
    local k = FirstKey(name)
    return k and orders[k]
end

-- The orders still open, soonest to end first.
function ns.Orders()
    Prune()
    local list = {}
    for _, o in pairs(orders) do list[#list + 1] = o end
    table.sort(list, function(a, b) return a.ends < b.ends end)
    return list
end
function ns.OrderLeft(o) return math.max(0, o.ends - GetTime()) end

-- A whole number of stacks from 0 to a trade window's worth, or nil.
local function Stacks(n)
    if n == nil then return 0 end
    if type(n) ~= "number" or n ~= n or n < 0 or n == math.huge then return end
    return math.min(math.floor(n), ns.TRADE_SLOTS)
end

local function Plural(n, what) return n .. (n == 1 and " stack of " or " stacks of ") .. what end

local function Add(name, waterStacks, foodStacks, source)
    if not ns.DB() or not ns.IsMage() then return false end
    if type(name) ~= "string" or #name > 64 or name:find("|", 1, true) then return false end
    local water, food = Stacks(waterStacks), Stacks(foodStacks)
    if not water or not food or water + food == 0 then return false end
    local key = FirstKey(name)
    if not key or key == "" then return false end
    source = type(source) == "string" and source:gsub("|", ""):sub(1, 32) or ""
    if source == "" then source = "another addon" end
    local shown = strtrim(name:match("^[^%-]+") or name)
    -- a second order from the same player replaces the first (an addon may report the same deal twice)
    local entry = ns.MakeEntry(water, food)
    orders[key] = { name = shown, water = water, food = food, source = source, entry = entry,
        ends = GetTime() + ORDER_FOR }
    C_Timer.After(ORDER_FOR + 1, function() if Prune() then Changed() end end)
    local what = {}
    if water > 0 then what[#what + 1] = Plural(water, "water") end
    if food > 0 then what[#what + 1] = Plural(food, "food") end
    ns.Print(string.format("%s: %s added for %d minutes (from %s)", shown, table.concat(what, " and "),
        ORDER_FOR / 60, source))
    ns.Journal("api-order", true, string.format("%d water, %d food stacks", water, food))
    Changed()
    return true
end

-- The public API. Called with a dot; a colon call (the table as the first argument) works too.
WaterboyReimaginedAPI = {
    version = 1,
    AddTemporaryOrder = function(name, ...)
        if name == WaterboyReimaginedAPI then return Add(...) end
        return Add(name, ...)
    end,
}

---------------------------------------------------------------------------------------------------
-- A completed trade with the player fills their order
---------------------------------------------------------------------------------------------------

-- Conjured water and food in the bags (items in the trade window stay there, locked, until it completes).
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

local trade -- { key, bag } while trading with a player who has an order

local function Filled(how)
    local t = trade
    trade = nil
    local o = t and orders[t.key]
    if not o then return end
    orders[t.key] = nil
    ns.Journal("api-order-done", true, how)
    ns.Log("basic", o.name .. "'s order is filled: back to your loadout.")
    Changed()
end

local f = CreateFrame("Frame")
f:SetScript("OnEvent", function(_, event, a, b)
    if event == "TRADE_SHOW" then
        local name = ns.UnitFullName("NPC")
        trade = (name and ns.OrderFor(name)) and { key = FirstKey(name), bag = BagConjured() } or nil
    elseif event == "UI_INFO_MESSAGE" then
        local msg = type(b) == "string" and b or a -- (type, message) on newer clients, (message) on older
        if trade and msg == (rawget(_G, "ERR_TRADE_COMPLETE") or "Trade complete.") then Filled("trade complete") end
    elseif event == "TRADE_CLOSED" and trade then
        -- no "Trade complete." line: the trade went through if the conjured items left the bags
        local t = trade
        C_Timer.After(1, function()
            if trade ~= t then return end
            if BagConjured() < t.bag then Filled("items left the bags") else trade = nil end
        end)
    end
end)
ns.RegisterEvents(f, { "TRADE_SHOW", "TRADE_CLOSED", "UI_INFO_MESSAGE" })
