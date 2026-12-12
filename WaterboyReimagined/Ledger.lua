-- Waterboy Reimagined: the ledger. Who you handed what, the tip they gave, and where they stood (your 5-player
-- group, raid, a Real ID friend, a friend, a guildie or anyone else), to filter by and to spot generous
-- people and leeches. Kept in the saved settings (35 days, 1000 entries at most). The Ledger tab
-- (LedgerTab.lua) and /wbr ledger show it. The group goal moving (+ group's trades) goes to chat (Basic), not here.
--
-- Entries: { t = time(), k = "trade", who, class, cat (see CATS), water, food (items given),
--            money (copper received), tip = "water" | "port" | "other" }
-- A tip's kind: gold from a trade that gave conjured water or food is a water tip; gold with nothing conjured
-- given is a port tip when you cast a Portal in the 10 minutes before it, or in the 2 minutes after (people
-- often pay first); anything else is "other".

local ADDON_NAME, ns = ...

local KEEP_DAYS, KEEP_MAX = 35, 1000
local PORT_BEFORE, PORT_AFTER = 600, 120 -- seconds a portal cast is linked to a tip
local DAY = 86400
-- Portal spells (not Teleports, which only move you), for clients that don't give a name to match on.
local PORTAL_IDS = { [10059] = true, [11416] = true, [11417] = true, [11418] = true, [11419] = true, [11420] = true,
    [32266] = true, [32267] = true, [33691] = true, [35717] = true, [49360] = true, [49361] = true }

-- Where a trade partner stood, checked in this order: { key, label }.
local CATS = { { "party", "Group" }, { "raid", "Raid" }, { "bnet", "Real ID" }, { "friend", "Friend" },
    { "guild", "Guild" }, { "other", "Others" } }
ns.LEDGER_CATS = CATS

local function Now() return (time and time()) or 0 end
local function DB() return ns.DB() end

local function Ledger()
    local db = DB()
    db.ledger = db.ledger or { entries = {} }
    db.ledger.entries = db.ledger.entries or {}
    return db.ledger
end

local function Prune(l)
    local trades = {}
    for _, e in ipairs(l.entries) do if e.k == "trade" then trades[#trades + 1] = e end end
    l.entries = trades -- earlier builds kept group goal rows here
    local cutoff = Now() - KEEP_DAYS * DAY
    local e = l.entries
    local first = 1
    while e[first] and (e[first].t < cutoff or #e - first + 1 > KEEP_MAX) do first = first + 1 end
    if first > 1 then
        local kept = {}
        for i = first, #e do kept[#kept + 1] = e[i] end
        l.entries = kept
    end
end

local function Add(entry)
    entry.t = entry.t or Now()
    local l = Ledger()
    l.entries[#l.entries + 1] = entry
    Prune(l)
    if ns.RefreshConfig then ns.RefreshConfig() end
    return entry
end

-- Gold, silver and copper as text: "1g 20s", "35s", "8c".
function ns.MoneyText(copper)
    copper = math.floor(tonumber(copper) or 0)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "g" end
    if s > 0 then parts[#parts + 1] = s .. "s" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
    return table.concat(parts, " ")
end

---------------------------------------------------------------------------------------------------
-- The group goal: who + group's trades counts right now, and what changed
---------------------------------------------------------------------------------------------------

-- Each counted group member's share in stacks: { [name] = { water, food } }, for the current group's loadout
-- when + group's trades is on; served members don't count. Second value: false when the loadout doesn't add
-- the group's trades at all (then nothing is noted: turning it on or off isn't someone joining or leaving).
local function CountedShares()
    local out = {}
    local group = IsInRaid() and "raid" or (IsInGroup() and "party" or "solo")
    if group == "solo" then return out, true end
    local lo = ns.Loadout(group)
    if not (lo and lo.makeup) then return out, false end
    local prefix = group == "raid" and "raid" or "party"
    local count = group == "raid" and GetNumGroupMembers() or GetNumSubgroupMembers()
    for i = 1, count do
        local u = prefix .. i
        if UnitExists(u) and not UnitIsUnit(u, "player") then
            local name = ns.UnitFullName(u)
            local _, class = UnitClass(u)
            if name and class and not ns.Served(name) then
                local w, f = 0, 0
                for _, slot in ipairs(ns.Want(name, class).slots) do
                    if slot:find("^water") then w = w + 1 elseif slot:find("^food") then f = f + 1 end
                end
                if w + f > 0 then out[name] = { water = w, food = f } end
            end
        end
    end
    return out, true
end

local counted = {} -- the shares the goal counted at the last check

local function StacksText(w, f)
    local parts = {}
    if w ~= 0 then parts[#parts + 1] = string.format("%+d water", w) end
    if f ~= 0 then parts[#parts + 1] = string.format("%+d food", f) end
    return table.concat(parts, ", ")
end

-- The goal moving is told in chat (Basic); the ledger is for trades.
local function Goal(who, w, f, why)
    if w == 0 and f == 0 then return end
    ns.Log("basic", string.format("Group goal %s stacks: %s %s.", StacksText(w, f), who, why))
end

-- Compare the counted shares with the last check and note what joined or left. `quiet`: just remember them
-- (at login, and when + group's trades was off).
local function CheckGoal(quiet)
    local now, active = CountedShares()
    if not quiet and active then
        local joined, left = {}, {}
        for name, s in pairs(now) do if not counted[name] then joined[#joined + 1] = { name, s } end end
        for name, s in pairs(counted) do if not now[name] then left[#left + 1] = { name, s } end end
        for _, list in ipairs({ { joined, "joined", 1 }, { left, "left", -1 } }) do
            local items, why, sign = list[1], list[2], list[3]
            if #items > 3 then -- a raid forming or breaking up: one line, not forty
                local w, f = 0, 0
                for _, it in ipairs(items) do w, f = w + it[2].water, f + it[2].food end
                Goal(#items .. " players", sign * w, sign * f, why)
            else
                for _, it in ipairs(items) do Goal(it[1], sign * it[2].water, sign * it[2].food, why) end
            end
        end
    end
    counted = now
end
ns.LedgerCheckGoal = CheckGoal

---------------------------------------------------------------------------------------------------
-- Trades and tips (Served.lua calls ns.LedgerTrade when a trade completes)
---------------------------------------------------------------------------------------------------

local lastPortal = 0

local function InMyGroup(unit)
    if not IsInGroup() then return false end
    local raid = IsInRaid()
    local n = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
    for i = 1, n or 0 do
        local u = (raid and "raid" or "party") .. i
        if UnitExists(u) and UnitIsUnit(u, unit) then return true end
    end
    return false
end
ns.InMyGroup = InMyGroup

local function IsBNetFriend(name)
    if not (name and BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendNumGameAccounts) then return false end
    local ok, found = pcall(function()
        for i = 1, BNGetNumFriends() or 0 do
            for j = 1, C_BattleNet.GetFriendNumGameAccounts(i) or 0 do
                local g = C_BattleNet.GetFriendGameAccountInfo(i, j)
                if g and g.characterName == name then return true end
            end
        end
    end)
    return ok and found or false
end

local function IsFriend(unit, name)
    if not C_FriendList then return false end
    local guid = UnitGUID and UnitGUID(unit)
    if guid and C_FriendList.IsFriend then return C_FriendList.IsFriend(guid) and true or false end
    if C_FriendList.GetFriendInfo then return C_FriendList.GetFriendInfo(name) ~= nil end
    return false
end

-- Where `unit` (the trade partner, "NPC") stands: "party" (your group of 4 or more), "raid", "bnet" (Real ID
-- friend), "friend", "guild" or "other". A group of 2 or 3 isn't a dungeon group: it falls through.
function ns.TradeCategory(unit)
    if InMyGroup(unit) then
        if IsInRaid() then return "raid" end
        if (GetNumGroupMembers() or 0) >= 4 then return "party" end
    end
    local name = UnitName(unit)
    if IsBNetFriend(name) then return "bnet" end
    if IsFriend(unit, name) then return "friend" end
    if UnitIsInMyGuild and UnitIsInMyGuild(unit) then return "guild" end
    return "other"
end

-- p = { name, class, cat, water, food (items you gave), money (copper you got) }
function ns.LedgerTrade(p)
    local served = counted[p.name]
    if served and p.water + p.food > 0 then
        counted[p.name] = nil
        Goal(p.name, -served.water, -served.food, "served")
    end
    local tip
    if (p.money or 0) > 0 then
        if p.water + p.food > 0 then tip = "water"
        elseif Now() - lastPortal <= PORT_BEFORE then tip = "port"
        else tip = "other" end
    end
    Add({ k = "trade", who = p.name, class = p.class, cat = p.cat or "other", water = p.water, food = p.food, money = p.money or 0, tip = tip })
    if tip then
        ns.Log("basic", string.format("Tip from %s: %s (%s).", p.name, ns.MoneyText(p.money), tip))
        ns.Journal("tip", true, tip)
    end
end

-- A Portal cast: tips with nothing conjured given in the last 2 minutes were for it.
local function OnPortal()
    lastPortal = Now()
    for i = #Ledger().entries, 1, -1 do
        local e = Ledger().entries[i]
        if lastPortal - e.t > PORT_AFTER then break end
        if e.k == "trade" and e.tip == "other" then e.tip = "port" end
    end
end
ns.LedgerPortal = OnPortal

local function IsPortal(spellID)
    if PORTAL_IDS[spellID] then return true end
    local name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID))
        or (GetSpellInfo and GetSpellInfo(spellID))
    return type(name) == "string" and name:find("^Portal") ~= nil
end

---------------------------------------------------------------------------------------------------
-- Summaries
---------------------------------------------------------------------------------------------------

local function Matches(e, cat) return e.k == "trade" and (not cat or (e.cat or "other") == cat) end

-- Totals since `since`, for one category (`cat`) or all (nil).
function ns.LedgerSince(since, cat)
    local s = { trades = 0, water = 0, food = 0, tips = { water = 0, port = 0, other = 0 } }
    for _, e in ipairs(Ledger().entries) do
        if e.t >= since and Matches(e, cat) then
            if e.water + e.food > 0 then s.trades = s.trades + 1 end
            s.water, s.food = s.water + e.water, s.food + e.food
            if e.tip then s.tips[e.tip] = s.tips[e.tip] + (e.money or 0) end
        end
    end
    return s
end

-- Everyone you traded with (one category, or all), the best tippers first and leeches last:
-- { { who, class, cat (their latest), trades (with water or food), water, food, money, last }, ... }.
function ns.LedgerPeople(cat)
    local by, list = {}, {}
    for _, e in ipairs(Ledger().entries) do
        if Matches(e, cat) then
            local p = by[e.who]
            if not p then
                p = { who = e.who, trades = 0, water = 0, food = 0, money = 0 }
                by[e.who] = p
                list[#list + 1] = p
            end
            p.class, p.cat, p.last = e.class or p.class, e.cat or "other", e.t
            if e.water + e.food > 0 then p.trades = p.trades + 1 end
            p.water, p.food, p.money = p.water + e.water, p.food + e.food, p.money + (e.money or 0)
        end
    end
    table.sort(list, function(a, b)
        if a.money ~= b.money then return a.money > b.money end
        if a.trades ~= b.trades then return a.trades < b.trades end
        return a.who < b.who
    end)
    return list
end

-- The three periods: { { label, since }, ... }: this session (since login), today (since midnight), 7 days.
function ns.LedgerPeriods()
    local now = Now()
    local midnight = now - now % DAY
    if date and time then
        local d = date("*t", now)
        if type(d) == "table" then midnight = time({ year = d.year, month = d.month, day = d.day, hour = 0 }) end
    end
    return {
        { "This session", Ledger().session or now },
        { "Today", midnight },
        { "Last 7 days", now - 7 * DAY },
    }
end

-- The entries, oldest first: all, or one category's.
-- When this session (login) started; a /reload keeps it.
function ns.LedgerSession() return Ledger().session end

function ns.LedgerEntries(cat)
    if not cat then return Ledger().entries end
    local list = {}
    for _, e in ipairs(Ledger().entries) do if Matches(e, cat) then list[#list + 1] = e end end
    return list
end

function ns.LedgerCatLabel(cat)
    for _, c in ipairs(CATS) do if c[1] == cat then return c[2] end end
    return "Others"
end

-- /wbr ledger
function ns.LedgerSlash()
    for _, period in ipairs(ns.LedgerPeriods()) do
        local s = ns.LedgerSince(period[2])
        ns.Print(string.format("%s: %d %s, %d water and %d food given; tips: water %s, ports %s, other %s.",
            period[1], s.trades, s.trades == 1 and "trade" or "trades", s.water, s.food, ns.MoneyText(s.tips.water), ns.MoneyText(s.tips.port),
            ns.MoneyText(s.tips.other)))
    end
end

---------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------

local f = CreateFrame("Frame")
f:SetScript("OnEvent", function(_, event, a, b, c)
    if event == "PLAYER_ENTERING_WORLD" then
        if a or not Ledger().session then Ledger().session = Now() end -- a login starts a session; a reload doesn't
        Prune(Ledger())
        CheckGoal(true)
    elseif event == "GROUP_ROSTER_UPDATE" then
        CheckGoal(false)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if a == "player" and IsPortal(c) then OnPortal() end
    end
end)
ns.RegisterEvents(f, { "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "UNIT_SPELLCAST_SUCCEEDED" })
