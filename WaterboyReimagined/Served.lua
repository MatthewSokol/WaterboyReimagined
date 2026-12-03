-- Waterboy Reimagined: who you've already handed water and food to. When a trade that gave someone conjured
-- water or food completes, they're "served" for SERVED_FOR: the party and raid loadouts' + group's trades stop
-- counting their share, so the macro doesn't conjure their stacks a second time. Kept in the saved settings
-- (by the clock, not GetTime), so a /reload or relog keeps it; /wbr served lists them and /wbr served clear
-- forgets them.

local ADDON_NAME, ns = ...

local SERVED_FOR = 90 * 60 -- seconds
ns.SERVED_FOR = SERVED_FOR
local TRADE_SLOTS = 6
local pending -- { name, items } once both sides have accepted, until the trade completes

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

local f = CreateFrame("Frame")
f:SetScript("OnEvent", function(_, event, a, b)
    if event == "TRADE_SHOW" then
        pending = nil
    elseif event == "TRADE_ACCEPT_UPDATE" then
        if a == 1 and b == 1 then -- both sides accepted: note what you give and get, in case it completes
            local name = ns.UnitFullName("NPC")
            local _, class = UnitClass("NPC")
            local water, food = ConjuredInTrade()
            local money = (GetTargetTradeMoney and tonumber(GetTargetTradeMoney())) or 0
            pending = (name and (water + food > 0 or money > 0))
                and { name = name, class = class, water = water, food = food, money = money } or nil
        end
    elseif event == "UI_INFO_MESSAGE" then
        local msg = type(b) == "string" and b or a -- (type, message) on newer clients, (message) on older
        if pending and msg == (rawget(_G, "ERR_TRADE_COMPLETE") or "Trade complete.") then
            local p = pending
            pending = nil
            if p.water + p.food > 0 then
                -- the ledger first: it notes the group goal going down while they still count
                if ns.LedgerTrade then ns.LedgerTrade(p) end
                ns.MarkServed(p.name)
                ns.Journal("served", true, (p.water + p.food) .. " items")
                ns.Log("basic", string.format("%s is served: left out of your group loadouts for %d minutes.",
                    p.name, SERVED_FOR / 60))
            elseif ns.LedgerTrade then
                ns.LedgerTrade(p) -- a tip with nothing conjured given (a port, say)
            end
        end
    end
end)
ns.RegisterEvents(f, { "TRADE_SHOW", "TRADE_ACCEPT_UPDATE", "UI_INFO_MESSAGE" })
