-- Waterboy Reimagined
-- Mage water service. When someone opens trade with you (on a mage), the trade window is filled with the
-- stacks of conjured water and food set up for them. Each setting is a list of up to 6 trade slots, each
-- holding one conjured item (e.g. 3x Crystal Water + 1x Sweet Roll). If you have no stack of that rank,
-- the next rank down is used, then higher ranks.
--
-- Who gets what (first match wins):
--   1. this character's profile, player override   (e.g. Grimbold: 1 water, 1 food)
--   2. default profile, player override
--   3. this character's profile, class setting
--   4. default profile, class setting
--
-- Configuration works on any character; trades are only filled on mages.
--   /wbr            opens the config window (also /wbr config, settings, options)
--   /wbr help      lists the commands (/wb works too)

local ADDON_NAME, ns = ...

-- LagLens.lua's helpers do nothing until it loads: after an update and only a /reload, the game still has the old
-- file list, so it doesn't load until a restart, and the calls in the older files must still be safe.
local function Nothing() end
ns.LagCount, ns.LagMark = ns.LagCount or Nothing, ns.LagMark or Nothing
ns.LagClock, ns.LagTime = ns.LagClock or Nothing, ns.LagTime or Nothing

-- Conjured items by rank, lowest first.
local WATER = { 5350, 2288, 2136, 3772, 8077, 8078, 8079 }
local FOOD  = { 5349, 1113, 1114, 1487, 8075, 8076, 22895 }
-- Mana gems by rank (Agate, Jade, Citrine, Ruby). A mage can carry one of each, so they're conjured for the
-- mage's own loadout only, never traded.
local GEMS  = { 5514, 5513, 8007, 8008 }
local NAMES = {
    [5350] = "Conjured Water",       [5349] = "Conjured Muffin",
    [2288] = "Conjured Fresh Water", [1113] = "Conjured Bread",
    [2136] = "Conjured Purified Water", [1114] = "Conjured Rye",
    [3772] = "Conjured Spring Water", [1487] = "Conjured Pumpernickel",
    [8077] = "Conjured Mineral Water", [8075] = "Conjured Sourdough",
    [8078] = "Conjured Sparkling Water", [8076] = "Conjured Sweet Roll",
    [8079] = "Conjured Crystal Water", [22895] = "Conjured Cinnamon Roll",
    [5514] = "Mana Agate", [5513] = "Mana Jade", [8007] = "Mana Citrine", [8008] = "Mana Ruby",
}
local ITEMS = {} -- [itemID] = { kind = "water"|"food"|"gem", rank = 1..7 (gems 1..4), name = }
for rank, id in ipairs(WATER) do ITEMS[id] = { kind = "water", rank = rank, name = NAMES[id] } end
for rank, id in ipairs(FOOD) do ITEMS[id] = { kind = "food", rank = rank, name = NAMES[id] } end
for rank, id in ipairs(GEMS) do ITEMS[id] = { kind = "gem", rank = rank, name = NAMES[id] } end
local TOP_WATER, TOP_FOOD = WATER[#WATER], FOOD[#FOOD]
local LISTS = { water = WATER, food = FOOD, gem = GEMS }

-- Conjure Water / Conjure Food / Conjure Mana <gem> spell IDs by rank, lowest first (to find the highest rank
-- a mage knows).
local SPELLS = {
    water = { 5504, 5505, 5506, 6127, 10138, 10139, 10140 },
    food  = { 587, 597, 990, 6129, 10144, 10145, 28612 },
    gem   = { 759, 3552, 10053, 10054 },
}

-- A slot is either an itemID (that exact rank) or a relative rank: "water1" = the highest rank of water
-- the mage knows, "water2" = 2nd highest, ... (same for "food1" etc.)
local RELATIVE_COUNT = 3 -- relative ranks offered in the config palette
local function ParseRelative(slot)
    if type(slot) ~= "string" then return end
    local kind, n = slot:match("^(%a+)(%d+)$")
    if LISTS[kind] then return kind, tonumber(n) end
end

local ORDINALS = { "Highest", "2nd highest", "3rd highest" }
local function RelativeName(kind, n)
    return (ORDINALS[n] or (n .. "th highest")) .. " " .. kind
end

local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

local TRADE_SLOTS = 6     -- slot 7 is "will not be traded"
local PLACE_DELAY = 0.15  -- seconds between placing stacks

-- an entry: { slots = { slot, ... } }  (stacks of the highest water, then of the highest food)
local function MakeEntry(water, food)
    local slots = {}
    for _ = 1, math.min(water, TRADE_SLOTS) do slots[#slots + 1] = "water1" end
    for _ = 1, math.min(food, TRADE_SLOTS - #slots) do slots[#slots + 1] = "food1" end
    return { slots = slots }
end

local DEFAULT_CLASSES = { -- stacks of water, food
    WARRIOR = { 0, 2 }, ROGUE = { 0, 2 }, HUNTER = { 2, 2 }, WARLOCK = { 2, 1 },
    PALADIN = { 3, 1 }, SHAMAN = { 3, 1 }, DRUID = { 3, 1 }, PRIEST = { 4, 0 }, MAGE = { 0, 0 },
}
-- The Levelling profile's starting trades: one stack of what each class drinks or eats.
local LEVELLING_CLASSES = {
    WARRIOR = { 0, 1 }, ROGUE = { 0, 1 }, HUNTER = { 1, 1 }, WARLOCK = { 1, 1 },
    PALADIN = { 1, 1 }, SHAMAN = { 1, 1 }, DRUID = { 1, 1 }, PRIEST = { 1, 0 }, MAGE = { 0, 0 },
}

local db, charKey
local isMage = false
local tradeToken = 0      -- bumps every trade so timers from an old trade stop

-- ns.LogSink(kind, msg) is set by Mechanic.lua only when the Mechanic dev tool is installed: chat messages and
-- debug lines then also go to Mechanic's console (debug lines even with /wbr debug off). Players never have it.
local function Print(msg)
    print("|cff69ccf0Waterboy Reimagined|r: " .. msg)
    if ns.LogSink then ns.LogSink("chat", msg) end
end
-- Chat logging: off, basic or verbose (wow-mod-dev ui.md 5). Features, warnings and replies to typed commands
-- use Print and always show. ns.Log("basic", ...) is for routine progress lines (what a trade got, Casting /
-- Next, Conjured); Dbg is the verbose level. Mechanic's console gets every line whatever the level.
local LOG_LEVELS = { off = 0, basic = 1, verbose = 2 }
local GetMetaFn = (C_AddOns and C_AddOns.GetAddOnMetadata) or rawget(_G, "GetAddOnMetadata")
-- A dev build, decided the safe way round: only a clean release tag (1.1.0 or v1.1.0) is a release. Anything else
-- is a test build: git describe output (v1.0.0-3-gabc1234, -dirty), a bare hash before the first tag,
-- candidate/v1.1.0, "dev", "" or the unfilled version. So is a TOC with an X-Dev-Build line.
local function IsDevBuild(v)
    if v == nil then
        if GetMetaFn and GetMetaFn(ADDON_NAME, "X-Dev-Build") then return true end
        v = GetMetaFn and GetMetaFn(ADDON_NAME, "Version") or ""
    end
    return not tostring(v):match("^v?%d+%.%d+%.%d+$")
end
-- The level in effect: the player's own choice (the only one saved), else Off, on every build.
local function ChatLevel()
    local saved = db and db.chatLog
    return LOG_LEVELS[saved] and saved or "off"
end
-- At load. The old debug switch is Verbose now (the brief Chat messages switch never shipped). Then, once per
-- install: test builds used to show Basic without saving it, so an older install on a test build with no saved
-- choice gets Basic saved, what it was showing. A fresh install starts at Off, and a saved choice never changes.
local function UpgradeChatLevel(t, fresh, dev)
    if t.debug and t.chatLog == nil then t.chatLog = "verbose" end
    t.debug, t.chat = nil, nil
    if t.chatLogMigrated then return end
    if t.chatLog == nil and dev and not fresh then t.chatLog = "basic" end
    t.chatLogMigrated = true
end
local function Log(level, msg)
    if LOG_LEVELS[ChatLevel()] >= LOG_LEVELS[level] then Print(msg)
    elseif ns.LogSink then ns.LogSink("chat", msg) end
end
local function Dbg(fmt, ...)
    local show = ChatLevel() == "verbose"
    if not show and not ns.LogSink then return end
    local ok, msg = pcall(string.format, fmt, ...)
    if not ok then msg = tostring(fmt) end
    if show then print("|cff69ccf0Waterboy debug|r: " .. msg) end
    if ns.LogSink then ns.LogSink("debug", msg) end
end
-- Save the level the player picked, and say what it is now.
local function SetChatLevel(level)
    db.chatLog = level
    Print("Chat logging: " .. ChatLevel())
end
-- /wbr debug: Verbose on, then back to the level it had before (Basic when that isn't known).
local function ToggleVerbose()
    if ChatLevel() ~= "verbose" then
        db.chatLogBefore = ChatLevel()
        SetChatLevel("verbose")
    else
        local back = db.chatLogBefore
        db.chatLogBefore = nil
        SetChatLevel((back == "off" or back == "basic") and back or "basic")
    end
end
ns.LOG_LEVELS, ns.IsDevBuild, ns.ChatLevel, ns.Log, ns.SetChatLevel = LOG_LEVELS, IsDevBuild, ChatLevel, Log, SetChatLevel
ns.UpgradeChatLevel = UpgradeChatLevel

-- The addon's logo (the glowing drop, also its AddOns-list icon).
ns.ICON = "Interface\\AddOns\\WaterboyReimagined\\Icon"
-- A small logo just left of a window's title, enough to tell whose window it is. A title anchored at TOP is
-- nudged right so the logo and title stay centred together.
function ns.AddLogo(frame, title, size)
    size = size or 14
    local logo = frame:CreateTexture(nil, "OVERLAY")
    logo:SetSize(size, size)
    logo:SetTexture(ns.ICON)
    logo:SetPoint("RIGHT", title, "LEFT", -4, 0)
    local point, rel, relPoint, x, y = title:GetPoint(1)
    if point == "TOP" then
        title:ClearAllPoints()
        title:SetPoint(point, rel, relPoint, (x or 0) + (size + 4) / 2, y or 0)
    end
    return logo
end

-- A window in the style of BugSack's: Blizzard's portrait frame, with the logo in the round portrait at the top
-- left. Where that template doesn't exist, the plain dialog frame with the logo beside the title instead.
-- Its X just hides it: the templates' close goes through HideUIPanel, which is blocked in combat.
function ns.CreateWindow(name, width, height, title)
    local f
    if PortraitFrameMixin then
        f = CreateFrame("Frame", name, UIParent, "PortraitFrameTemplate")
        if f.SetBorder then f:SetBorder("HeldBagLayout") end
        if f.SetPortraitTextureSizeAndOffset then f:SetPortraitTextureSizeAndOffset(38, -5, 0) end
        if f.SetPortraitTextureRaw then f:SetPortraitTextureRaw(ns.ICON) end
        if f.SetTitle then f:SetTitle(title) end
        f.portrait = true
    else
        f = CreateFrame("Frame", name, UIParent, "BasicFrameTemplateWithInset")
        f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        f.title:SetPoint("TOP", 0, -5)
        f.title:SetText(title)
        f.logo = ns.AddLogo(f, f.title, 20)
    end
    f:SetSize(width, height)
    local close = rawget(f, "CloseButton") or (name and _G[name .. "CloseButton"])
    if type(close) == "table" then
        if close.UnregisterAllEvents then close:UnregisterAllEvents() end
        close:SetScript("OnClick", function() f:Hide() end)
    end
    return f
end

local function CopyEntry(e)
    local slots = {}
    for i, id in ipairs(e.slots) do slots[i] = id end
    return { slots = slots }
end

---------------------------------------------------------------------------------------------------
-- Profiles
---------------------------------------------------------------------------------------------------

-- A class's starting setting for a profile kind: "max" (Max level, the default profile) or "levelling".
local function DefaultClassEntry(class, kind)
    local d = (kind == "levelling" and LEVELLING_CLASSES or DEFAULT_CLASSES)[class] or { 0, 0 }
    return MakeEntry(d[1], d[2])
end

-- v0.1 stored { water = N, food = N }; turn those into slot lists.
-- Before v3, "top rank" was stored as the rank-7 item; it now means the highest rank the mage knows.
local function Migrate(list, oldVersion)
    for key, e in pairs(list) do
        if not e.slots then list[key] = MakeEntry(e.water or 0, e.food or 0)
        elseif oldVersion < 3 then
            for i, slot in ipairs(e.slots) do
                if slot == TOP_WATER then e.slots[i] = "water1" elseif slot == TOP_FOOD then e.slots[i] = "food1" end
            end
        end
    end
end

local function InitDB()
    local fresh = WaterboyReimaginedDB == nil
    ns.freshInstall = fresh -- WhatsNew.lua: the Welcome popup
    WaterboyReimaginedDB = WaterboyReimaginedDB or {}
    db = WaterboyReimaginedDB
    if db.enabled == nil then db.enabled = true end
    UpgradeChatLevel(db, fresh, IsDevBuild())
    db.profiles = db.profiles or {}
    local def = db.profiles.default or {}
    db.profiles.default = def
    def.classes = def.classes or {}
    def.players = def.players or {}
    local oldVersion = db.version or 1
    for _, p in pairs(db.profiles) do
        p.classes, p.players = p.classes or {}, p.players or {}
        Migrate(p.classes, oldVersion)
        Migrate(p.players, oldVersion)
    end
    db.version = 3
    for _, class in ipairs(CLASSES) do
        if not def.classes[class] then def.classes[class] = DefaultClassEntry(class) end
    end
    db.mages = db.mages or {} -- [charKey] = { level =, water =, food = } (highest known ranks)
    -- Keyed by the full name: on Forever two characters can share a first name (different surnames).
    local first, surname = UnitName("player")
    charKey = first .. ((surname and surname ~= "") and (" " .. surname) or "") .. "-" .. GetRealmName()
    -- Older builds keyed by first name only: move this character's data to the new key (once).
    local oldKey = first .. "-" .. GetRealmName()
    if oldKey ~= charKey then
        for _, t in ipairs({ db.mages, db.profiles }) do
            if t[oldKey] ~= nil and t[charKey] == nil then t[charKey], t[oldKey] = t[oldKey], nil end
        end
    end
    if ns.InitLoadouts then ns.InitLoadouts(db) end
    db.beta = nil -- the Profiles beta switch (before 1.1.0)
    if ns.InitProfiles then ns.InitProfiles(fresh) end -- Profiles.lua
    if fresh then ns.Journal("install-clean", true, "no saved settings")
    else ns.Journal("install-upgrade", true, "saved settings v" .. oldVersion .. ", now v" .. db.version) end
end

-- "Aldren Brightwater" on Forever (UnitName's second value is the surname there), else just the name.
local function FullName()
    local name, surname = UnitName("player")
    if surname and surname ~= "" then return name .. " " .. surname end
    return name
end

-- Where this character lives, readably: "PvP Horde" on Forever (realm names there are long and opaque, the
-- ruleset is what players know), "Realmname Horde" elsewhere.
local function WhereLabel()
    local where
    local rules = C_GameRules and C_GameRules.IsGameRuleActive and Enum and Enum.GameRule
    if rules then
        local parts = {}
        local function on(rule) return rule ~= nil and C_GameRules.IsGameRuleActive(rule) end
        if on(rules.HardcoreRuleset) then parts[#parts + 1] = "Hardcore" end
        if on(rules.RPRuleset) then parts[#parts + 1] = "RP" end
        if on(rules.PvPRuleset) then parts[#parts + 1] = "PvP" end
        where = #parts > 0 and table.concat(parts, "-") or "PvE"
    else
        where = GetRealmName()
    end
    local _, faction = UnitFactionGroup("player")
    if faction and faction ~= "" then where = where .. " " .. faction end
    return where
end

-- name, where ("PvP Horde") and level for a character key; live for this character, else as last recorded
-- (older records fall back to the name in the key and the realm when it isn't this one).
local function CharInfo(key)
    -- during the tour this character goes by its made-up record (Demo.lua), never its real name
    if key == charKey and not (ns.demo and db.mages[key] and db.mages[key].name) then
        return FullName(), WhereLabel(), UnitLevel("player")
    end
    local m = db.mages[key] or {}
    if m.name then return m.name, m.where, m.level end
    local name, realm = key:match("^(.-)%-(.*)$")
    if not name then return key end
    return name, realm ~= GetRealmName() and realm or nil, m.level
end

local function HighestKnown(kind)
    for rank = #SPELLS[kind], 1, -1 do
        local id = SPELLS[kind][rank]
        if (IsPlayerSpell and IsPlayerSpell(id)) or IsSpellKnown(id) then return rank end
    end
    return 0
end

-- Remember this character if it's a mage (and the highest ranks it can conjure), so its profile can be
-- edited from any character.
local function RecordMage()
    if not isMage or ns.demo then return end -- the tour's copy keeps its made-up names
    local m = db.mages[charKey] or {}
    db.mages[charKey] = m
    m.level = UnitLevel("player")
    m.name, m.where = FullName(), WhereLabel()
    m.water, m.food, m.gem = HighestKnown("water"), HighestKnown("food"), HighestKnown("gem")
end

-- Highest rank of `kind` the mage `key` knows (nil if unknown: not a recorded mage).
local function TopRank(kind, key)
    local m = db.mages[key or charKey]
    local r = m and m[kind]
    if r and r > 0 then return r end
end

-- The item a slot stands for, for mage `key` (default: this character). Relative ranks on a character that
-- isn't a known mage resolve against all 7 ranks.
local function Resolve(slot, key)
    local kind, n = ParseRelative(slot)
    if not kind then return slot end
    local list = LISTS[kind]
    local top = TopRank(kind, key) or #list
    return list[math.max(1, top - n + 1)]
end

local function SlotName(slot)
    local kind, n = ParseRelative(slot)
    if kind then return RelativeName(kind, n) end
    return NAMES[slot] or tostring(slot)
end

-- Known mages (and any character that has a profile), sorted.
local function KnownMages()
    local seen, list = {}, {}
    for key in pairs(db.mages) do seen[key] = true; list[#list + 1] = key end
    for key in pairs(db.profiles) do
        if key ~= "default" and not seen[key] then list[#list + 1] = key end
    end
    table.sort(list)
    return list
end

-- which: "default", "me" (this character), a character key "Name-Realm" (created on first write), or a named
-- profile "@Levelling" (those are made by Profiles.lua, never here).
local function Profile(which, create)
    if which == "default" then return db.profiles.default end
    if type(which) == "string" and which:sub(1, 1) == "@" then return db.named and db.named[which:sub(2)] end
    local key = which == "me" and charKey or which
    local p = db.profiles[key]
    if not p and create then
        p = { classes = {}, players = {}, loadouts = {} }
        db.profiles[key] = p
    end
    return p
end

-- Profiles: besides "default" (shown as Max level) there are named profiles in db.named ("@Levelling", or ones
-- you make). Each character builds on one of them, its base, and its own changes go on top. A character's base is
-- its choice (db.uses[key]) or, by default, Levelling below max level and Max level at it. They were a beta behind
-- /wbr profiles on until 1.1.0; they're always on now (ProfilesOn stays for the code that asks).
local function ProfilesOn() return true end
local function IsBaseKey(key) return key == "default" or (type(key) == "string" and key:sub(1, 1) == "@") end
local function MaxLevel() return (GetMaxPlayerLevel and GetMaxPlayerLevel()) or MAX_PLAYER_LEVEL or 60 end

-- A character's level: live for this one, else as last recorded (nil if unknown).
local function CharLevel(key)
    if key == charKey then return UnitLevel("player") end
    local m = db.mages[key]
    return m and m.level
end

-- The profile name a character builds on when it hasn't picked one: Levelling below max level, else Max level.
local function AutoBase(key)
    local level = CharLevel(key)
    if level and level < MaxLevel() and db.named and db.named.Levelling then return "Levelling" end
    return "Max level"
end

-- The base profile key ("default" or "@Name") character `key` builds on (nil or "me" = this character).
local function BaseKey(key)
    if not ProfilesOn() then return "default" end
    key = (key == nil or key == "me") and charKey or key
    local name = db.uses and db.uses[key]
    if name ~= "Max level" and not (name and db.named and db.named[name]) then name = AutoBase(key) end
    return name == "Max level" and "default" or ("@" .. name)
end

-- What a base profile is called: Max level (the old Default), or its name. nil for a character key.
local function ProfileName(key)
    if key == "default" then return ProfilesOn() and "Max level" or "Default" end
    if IsBaseKey(key) then return key:sub(2) end
end

-- Which starting settings a base profile resets to: "max" or "levelling".
local function ProfileKind(key)
    local p = key ~= "default" and IsBaseKey(key) and Profile(key)
    return p and p.kind or "max"
end

local function PlayerKey(name)
    return strtrim((name:match("^([^%-]+)") or name)):lower()
end

-- "grimbold brightwater" -> "Grimbold Brightwater", for showing a player key.
local function PlayerName(key)
    return (key:gsub("^(%l)", string.upper):gsub(" (%l)", function(c) return " " .. c:upper() end))
end

-- A unit's full name: "Grimbold Brightwater" on Forever (UnitName's second value is the surname there);
-- elsewhere the second value is a realm, which player settings ignore.
local function UnitFullName(unit)
    local name, second = UnitName(unit)
    if not name then return nil end
    local forever = RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled()
    if forever and second and second ~= "" then return name .. " " .. second end
    return name
end

-- The player-settings key that applies to `name`: the full name if it has a setting, else the first name
-- alone (settings typed by first name, or saved before full names), else the full name.
local function FindPlayerKey(name)
    local full = PlayerKey(name)
    local first = full:match("^(%S+) ")
    if first then
        local me, def = Profile("me"), Profile(BaseKey())
        local function has(k) return (me and me.players[k]) or def.players[k] end
        if not has(full) and has(first) then return first end
    end
    return full
end

local function Lookup(field, key)
    local me = Profile("me")
    if me and me[field][key] then return me[field][key], "this character" end
    local base = BaseKey()
    local d = Profile(base)[field][key]
    if d then return d, ProfilesOn() and ProfileName(base) or "default" end
end

-- What does this player get? Returns entry, description of where it came from
local function Want(name, class)
    local want, src = Lookup("players", FindPlayerKey(name))
    if want then return want, src .. " profile, player " .. name end
    want, src = Lookup("classes", class)
    if want then return want, src .. " profile, class " .. class end
    return { slots = {} }, "nothing set"
end

-- "2x Highest water, 1x Conjured Sweet Roll"
local function Describe(entry)
    if not entry or #entry.slots == 0 then return "nothing" end
    local counts, order = {}, {}
    for _, id in ipairs(entry.slots) do
        if not counts[id] then order[#order + 1] = id end
        counts[id] = (counts[id] or 0) + 1
    end
    local parts = {}
    for _, id in ipairs(order) do parts[#parts + 1] = counts[id] .. "x " .. SlotName(id) end
    return table.concat(parts, ", ")
end

---------------------------------------------------------------------------------------------------
-- Bags
---------------------------------------------------------------------------------------------------

-- All unlocked stacks of conjured water/food in the bags.
local function FindStacks()
    local found = {}
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and ITEMS[info.itemID] and not info.isLocked then
                found[#found + 1] = { bag = bag, slot = slot, id = info.itemID, count = info.stackCount }
            end
        end
    end
    return found
end

-- Best unused stack for itemID: that rank, else the nearest lower rank, else the nearest higher rank;
-- biggest stack on a tie.
local function PickStack(stacks, id, used)
    local want = ITEMS[id]
    local best, bestScore
    for i, s in ipairs(stacks) do
        local have = ITEMS[s.id]
        if not used[i] and have.kind == want.kind then
            local d = want.rank - have.rank
            local score = d >= 0 and d or (100 - d)
            if not best or score < bestScore or (score == bestScore and s.count > stacks[best].count) then
                best, bestScore = i, score
            end
        end
    end
    if best then
        used[best] = true
        return stacks[best]
    end
end

---------------------------------------------------------------------------------------------------
-- Trade
---------------------------------------------------------------------------------------------------

local function FreeTradeSlot()
    for i = 1, TRADE_SLOTS do
        if not GetTradePlayerItemInfo(i) then return i end
    end
end

local function PlaceNext(queue, idx, token)
    if token ~= tradeToken or idx > #queue then return end
    if CursorHasItem() then
        Dbg("cursor busy, waiting")
        C_Timer.After(PLACE_DELAY, function() PlaceNext(queue, idx, token) end)
        return
    end
    local tslot = FreeTradeSlot()
    if not tslot then Dbg("trade window full"); return end
    local s = queue[idx]
    local info = C_Container.GetContainerItemInfo(s.bag, s.slot)
    if info and info.itemID == s.id and not info.isLocked then
        Dbg("bag %d slot %d (%s x%d) -> trade slot %d", s.bag, s.slot, NAMES[s.id], info.stackCount, tslot)
        C_Container.PickupContainerItem(s.bag, s.slot)
        ClickTradeButton(tslot)
        ns.LagCount("items placed")
    else
        Dbg("bag %d slot %d changed, skipped", s.bag, s.slot)
    end
    C_Timer.After(PLACE_DELAY, function() PlaceNext(queue, idx + 1, token) end)
end

local function ClassToken(word)
    local up = word:upper()
    for _, c in ipairs(CLASSES) do if c == up then return c end end
end

-- What a trade with `who` (a class token or a player's name) would get, and whether the bags have it right
-- now, without touching a trade (/wbr test, and Test on the Trades tab).
local function TestTrade(who)
    local class = ClassToken(who)
    local want, src
    if class then
        want, src = Lookup("classes", class)
        src = (src or "nothing set") .. " profile"
    else
        want, src = Want(who, "?")
    end
    local label = class and LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or who
    local msg = label .. " gets " .. Describe(want) .. " [" .. src .. "]"
    if want and #want.slots > 0 and ns.IsMage() then
        local stacks, used, short = FindStacks(), {}, 0
        for i = 1, math.min(#want.slots, TRADE_SLOTS) do
            if not PickStack(stacks, Resolve(want.slots[i]), used) then short = short + 1 end
        end
        msg = msg .. (short > 0 and string.format(". Your bags are %d stack(s) short.", short) or ". Your bags have it all.")
    end
    Print(msg)
end
ns.TestTrade = TestTrade

-- Put the stacks for `entry` into the open trade window (one every PLACE_DELAY seconds).
local function AddToTrade(entry, label)
    if ns.DemoBlocked("filling a trade") then return 0, 0 end
    tradeToken = tradeToken + 1
    local stacks, used, queue, missing = FindStacks(), {}, {}, 0
    for i = 1, math.min(#entry.slots, TRADE_SLOTS) do
        local s = PickStack(stacks, Resolve(entry.slots[i]), used)
        if s then queue[#queue + 1] = s else missing = missing + 1 end
    end

    local msg = label .. ": " .. Describe(entry)
    if missing > 0 then msg = msg .. string.format(" - %d stack(s) short", missing) end
    if missing > 0 then Print(msg) else Log("basic", msg) end -- a short trade always says so

    if #queue == 0 then return 0, missing end
    local token = tradeToken
    C_Timer.After(0.1, function() PlaceNext(queue, 1, token) end)
    return #queue, missing
end

-- Trade opened: fill it right away, or show the trade popup: with "Fill trades automatically" off, or when its
-- limits hold this one back (AutoTrade.lua: not in your group, or already traded this session).
local function OnTradeShow()
    tradeToken = tradeToken + 1
    ns.LagCount("trades")
    -- a real trade: the tour ends first, so this trade uses your real settings (Demo.lua)
    if ns.demo and ns.EndDemo then ns.EndDemo(true); Print("A trade opened, so the tour ended. /wbr demo starts it again.") end
    if not isMage then Dbg("not a mage, trade left alone"); return end
    local name = UnitFullName("NPC")
    local _, class = UnitClass("NPC")
    if not name or not class then Dbg("no trade partner info"); return end
    local want, src = Want(name, class)
    local held = db.enabled and ns.AutoTradeHeldBack and ns.AutoTradeHeldBack("NPC", name)
    if db.enabled and not held then
        local placed, short = AddToTrade(want, string.format("%s (%s) [%s]", name, class:lower(), src))
        local info = string.format("%s, %d stacks, %d short", class:lower(), placed, short)
        ns.Journal(src:find(", player ", 1, true) and "trade-override" or "trade-auto", true, info)
    else
        if held then
            Log("basic", string.format("%s: not filled automatically (%s); the trade panel has Add to trade.", name, held))
            ns.Journal("trade-held", true, held:find("group", 1, true) and "not in group" or "limit")
        else
            Dbg("auto-fill off, showing the trade popup")
        end
        ns.ShowTradePopup(name, class, want, src)
    end
end

---------------------------------------------------------------------------------------------------
-- Shared with Config.lua
---------------------------------------------------------------------------------------------------

ns.WATER, ns.FOOD, ns.GEMS, ns.ITEMS, ns.CLASSES, ns.TRADE_SLOTS = WATER, FOOD, GEMS, ITEMS, CLASSES, TRADE_SLOTS
ns.PlayerName, ns.UnitFullName, ns.FindPlayerKey = PlayerName, UnitFullName, FindPlayerKey
ns.Profile, ns.PlayerKey, ns.CopyEntry, ns.DefaultClassEntry = Profile, PlayerKey, CopyEntry, DefaultClassEntry
ns.Describe, ns.Print, ns.Dbg, ns.Want, ns.SPELLS = Describe, Print, Dbg, Want, SPELLS
ns.IsDevBuild = ns.IsDevBuild or IsDevBuild
ns.Resolve, ns.SlotName, ns.ParseRelative, ns.TopRank = Resolve, SlotName, ParseRelative, TopRank
ns.RELATIVE_COUNT, ns.NAMES, ns.AddToTrade = RELATIVE_COUNT, NAMES, AddToTrade
function ns.DB() return db end

-- An item's tooltip. During the tour it's built by hand (name, kind, rank): other addons add the player's own
-- data (bag counts on alts, character names) to tooltips set from an item, and the tour must never show those.
function ns.ItemTooltip(tt, id)
    if not ns.demo then return tt:SetHyperlink("item:" .. id) end
    local item = ns.ITEMS[id]
    local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or ns.NAMES[id] or ("Item " .. id)
    tt:SetText(name, 1, 1, 1)
    if item then
        local kind = item.kind == "gem" and "Mana gem" or item.kind == "water" and "Conjured water" or "Conjured food"
        tt:AddLine(kind .. ", rank " .. item.rank, 1, 1, 1)
    end
    tt:AddLine("Tour: an example; your own items show after the tour.", 1, 0.3, 0.3, true)
end

-- The demo tour (Demo.lua) swaps the saved settings for an in-memory copy, and puts them back when it ends.
function ns.SetDB(t)
    db = t
    WaterboyReimaginedDB = t
end

-- The demo's one guard: while the tour runs, nothing is traded, conjured, deleted, moved or made. Every action
-- starts here (filling a trade, the conjure macro and buttons, trimming, restacking, making macros), so no
-- button, key binding or macro gets past it. `quiet`: refuse without a chat line.
function ns.DemoBlocked(what, quiet)
    local d = ns.demo
    if not d then return false end
    d.refused = (d.refused or 0) + 1
    if not quiet and not d.test then Print("Not during the tour: " .. what .. ". End tour (or /wbr demo off) first.") end
    return true
end
function ns.CharKey() return charKey end
function ns.IsMage() return isMage end
ns.KnownMages, ns.CharInfo = KnownMages, CharInfo
ns.ProfilesOn, ns.IsBaseKey, ns.BaseKey, ns.ProfileName, ns.ProfileKind = ProfilesOn, IsBaseKey, BaseKey, ProfileName, ProfileKind
ns.MaxLevel, ns.CharLevel, ns.AutoBase, ns.MakeEntry = MaxLevel, CharLevel, AutoBase, MakeEntry

---------------------------------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------------------------------

local function ListProfile(which)
    local p = Profile(which)
    local label = IsBaseKey(which) and (ProfileName(which) .. " profile") or ("This character (" .. FullName() .. ")")
    if not p or (not next(p.classes) and not next(p.players)) then
        Print(label .. ": no overrides")
        return
    end
    Print(label .. ":")
    for _, c in ipairs(CLASSES) do
        if p.classes[c] then print("   " .. c:lower() .. ": " .. Describe(p.classes[c])) end
    end
    for name, e in pairs(p.players) do print("   player " .. name .. ": " .. Describe(e)) end
end

local HELP = {
    "/wbr - open the config window (also /wbr config, settings, options)",
    "/wbr list - show the default profile and this character's overrides",
    "/wbr set [me] <class|player> <water> <food> - stacks of the highest rank to hand out (\"me\" = this character only)",
    "/wbr clear [me] <class|player> - remove a setting",
    "/wbr test <class|player> - show what a trade would get",
    "/wbr on | off - fill trades or not (now: %s)",
    "/wbr macro - put the Waterboy conjure macro on your cursor",
    "/wbr loadout - what the conjure macro is aiming for right now",
    "/wbr extra - make extra past the loadout, same ratio, until a minute without conjuring",
    "/wbr minimap - show or hide the minimap button",
    "/wbr log off | basic | verbose - chat logging: what trades get, what the macro casts and makes (now: %s)",
    "/wbr debug - verbose chat logging on or off",
    "/wbr profiles - the profiles (Max level, Levelling and your own) and the one this character uses",
    "/wbr profile <name> | auto - the profile this character builds on",
    "/wbr trim - delete one extra stack of water or food; /wbr trim on | off - trim on macro presses once the loadout is complete (now: %s); /wbr trim macro - a Trim macro",
    "/wbr ledger - water and food given and tips (water, ports) for this session, today and the last 7 days",
    "/wbr served [clear] - who got their trade lately (left out of group loadouts for 90 minutes), or forget them",
    "/wbr demo - a two-minute tour of every feature, with made-up data (next, back, off, list, or a step's name)",
    "/wbr whatsnew - what's new in this version",
    "/wbr help (or ?) - this list",
}

-- The value a help line shows in its "(now: %s)".
local function HelpNow(line)
    if line:find("/wbr log", 1, true) then return ChatLevel() end
    if line:find("/wbr trim", 1, true) then return db.trimOnPress and "on" or "off" end
    return db.enabled and "on" or "off"
end

local OPEN = { [""] = true, config = true, settings = true, options = true, show = true }

local function Slash(input)
    local args = {}
    for w in (input or ""):gmatch("%S+") do args[#args + 1] = w end
    local cmd = (args[1] or ""):lower()
    local which = BaseKey() -- set / clear without "me" change the profile this character builds on
    if (cmd == "set" or cmd == "clear") and args[2] and args[2]:lower() == "me" then
        which = "me"
        table.remove(args, 2)
    end

    if OPEN[cmd] then
        ns.ToggleConfig()
    elseif cmd == "macro" then
        ns.MakeMacro()
    elseif cmd == "loadout" then
        ns.PrintLoadout()
    elseif cmd == "list" then
        ListProfile(BaseKey())
        ListProfile("me")
        if not isMage then Print("(not a mage: settings are saved but trades aren't filled here)") end
    elseif cmd == "set" and args[2] and tonumber(args[3]) and tonumber(args[4]) then
        local entry = MakeEntry(math.floor(tonumber(args[3])), math.floor(tonumber(args[4])))
        local p = Profile(which, true)
        local class = ClassToken(args[2])
        if class then p.classes[class] = entry else p.players[PlayerKey(args[2])] = entry end
        Print(string.format("%s %s: %s", which == "me" and "This character," or (ProfileName(which) .. ","),
            class and class:lower() or ("player " .. PlayerKey(args[2])), Describe(entry)))
        if ns.RefreshConfig then ns.RefreshConfig() end
    elseif cmd == "clear" and args[2] then
        local p = Profile(which)
        local class = ClassToken(args[2])
        if p then
            if class then p.classes[class] = nil else p.players[PlayerKey(args[2])] = nil end
        end
        if class and IsBaseKey(which) then p.classes[class] = DefaultClassEntry(class, ProfileKind(which)) end
        Print("Cleared " .. args[2] .. (which == "me" and " (this character)" or (" (" .. ProfileName(which):lower() .. ")")))
        if ns.RefreshConfig then ns.RefreshConfig() end
    elseif cmd == "test" and args[2] then
        TestTrade(args[2])
    elseif cmd == "on" or cmd == "off" then
        db.enabled = cmd == "on"
        Print("Trade filling " .. (db.enabled and "on" or "off"))
        if ns.RefreshConfig then ns.RefreshConfig() end
    elseif cmd == "minimap" then
        ns.SetMinimapButtonShown(not ns.MinimapButtonShown())
        Print("Minimap button " .. (ns.MinimapButtonShown() and "shown" or "hidden") .. ".")
    elseif cmd == "extra" then
        if ns.StartExtra then ns.StartExtra() end
    elseif cmd == "log" then
        local want = args[2] and args[2]:lower()
        if not want then Print("Chat logging: " .. ChatLevel() .. ". /wbr log off | basic | verbose")
        elseif LOG_LEVELS[want] then SetChatLevel(want)
        else Print("Chat logging levels: off, basic, verbose.") end
    elseif cmd == "debug" then -- Verbose on, then back to the level before
        ToggleVerbose()
    elseif cmd == "ledger" and ns.LedgerSlash then
        ns.LedgerSlash(args)
    elseif cmd == "trim" and ns.TrimSlash then
        ns.TrimSlash(args)
    elseif cmd == "served" and ns.ServedSlash then
        ns.ServedSlash(args)
    elseif (cmd == "profiles" or cmd == "profile") and ns.ProfilesSlash then
        ns.ProfilesSlash(cmd, args)
    elseif cmd == "demo" and ns.DemoCommand then
        ns.DemoCommand(table.concat(args, " ", 2):lower())
    elseif cmd == "whatsnew" and ns.ShowWhatsNew then
        ns.ShowWhatsNew("whatsnew")
    elseif cmd == "help" or cmd == "?" then
        for _, line in ipairs(HELP) do Print(line:format(HelpNow(line))) end
    else
        -- a known command missing its arguments says how to use it; an unknown word points to help
        for _, line in ipairs(HELP) do
            if line:find("^/wbr " .. cmd:gsub("%p", "%%%0") .. "[ %-]") then return Print(line:format(HelpNow(line))) end
        end
        Print(("Unknown command '%s': /wbr help lists them."):format(args[1]))
    end
end

---------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------

-- Slash commands first, so they exist even if something below fails.
SLASH_WATERBOYREIMAGINED1 = "/wbr"
SLASH_WATERBOYREIMAGINED2 = "/wb"
SlashCmdList.WATERBOYREIMAGINED = Slash

-- RegisterEvent throws on an event this client doesn't have (e.g. LEARNED_SPELL_IN_TAB on Forever), which
-- would stop the whole file loading. Register through pcall and say which ones failed under /wbr debug.
function ns.RegisterEvents(frame, events)
    for _, event in ipairs(events) do
        if not pcall(frame.RegisterEvent, frame, event) then
            C_Timer.After(5, function() Dbg("this client has no %s event", event) end)
        end
    end
end

local f = CreateFrame("Frame")
f:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        InitDB()
    elseif not db then
        return
    elseif event == "PLAYER_LOGIN" then
        isMage = select(2, UnitClass("player")) == "MAGE"
        RecordMage()
        if ns.UpdateMinimapButton then ns.UpdateMinimapButton() end
    elseif event == "SPELLS_CHANGED" then
        RecordMage() -- learned a new rank
    elseif event == "TRADE_SHOW" then
        OnTradeShow()
    elseif event == "TRADE_CLOSED" then
        tradeToken = tradeToken + 1
        if ns.HideTradePopup then ns.HideTradePopup() end
    end
end)
ns.RegisterEvents(f, { "ADDON_LOADED", "PLAYER_LOGIN", "TRADE_SHOW", "TRADE_CLOSED", "SPELLS_CHANGED" })
