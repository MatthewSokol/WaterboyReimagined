-- The demo tour (/wbr demo): made-up players, trades and tips in Waterboy's real frames, one step per main
-- feature, explained in a small tour panel and in chat. Started only by the player (the command, or Take the
-- tour in the Welcome and What's new popups).
-- While it runs:
--   * nothing is traded, conjured, deleted, moved or made: every action starts with ns.DemoBlocked
--     (WaterboyReimagined.lua), and the macro and Conjure now buttons are left aiming at nothing;
--   * settings and saved data are an in-memory copy: WaterboyReimaginedDB is swapped for a copy and put back
--     when the tour ends, and before the game saves (PLAYER_LOGOUT), so nothing of the tour is ever saved;
--   * a real trade, or combat, ends it;
--   * every Waterboy frame it shows carries a DEMO marker (screenshot mode, a dev-only file, hides it).
local ADDON_NAME, ns = ...

local panel
local marked = {}

local function Copy(t, seen)
    if type(t) ~= "table" then return t end
    seen = seen or {}
    if seen[t] then return seen[t] end
    local out = {}
    seen[t] = out
    for k, v in pairs(t) do out[Copy(k, seen)] = Copy(v, seen) end
    return out
end

-- The DEMO marker on a frame: shown while the tour runs (not in screenshot mode).
function ns.DemoMark(f, point, x, y)
    if not f then return end
    if not rawget(f, "wbrDemoMark") then
        local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        t:SetPoint(point or "TOPLEFT", x or 12, y or -6)
        t:SetTextColor(1, 0.3, 0.3)
        t:SetText("DEMO")
        f.wbrDemoMark = t
        marked[#marked + 1] = f
    end
    f.wbrDemoMark:SetShown(ns.demo ~= nil and not ns.demo.shots)
end

local function UpdateMarks()
    for _, f in ipairs(marked) do ns.DemoMark(f) end
    -- screenshot mode "clean" hides the tour panel too (plain "shots" keeps it, for a GIF of the tour);
    -- /wbr demo next and back still step
    if panel and ns.demo then panel:SetShown(ns.demo.shots ~= "clean") end
    -- the General tab's version line: a test build's long version has no place in a listing screenshot
    local cfg = _G.WaterboyReimaginedConfig
    local general = cfg and rawget(cfg, "general")
    local v = general and rawget(general, "versionLabel")
    if v then v:SetShown(not (ns.demo and ns.demo.shots)) end
end
ns.DemoUpdateMarks = UpdateMarks

---------------------------------------------------------------------------------------------------
-- Made-up data: players, trades and tips. Obviously fake names; real items and classes.
---------------------------------------------------------------------------------------------------

local HOUR, DAY = 3600, 86400
local function Now() return (time and time()) or 0 end

-- Made-up mages for the General tab's list and the profile pickers: this character included, so no real
-- character or player name shows anywhere in the tour.
local function StageNames(db)
    local me = ns.CharKey()
    local mine = db.mages[me] or {}
    local level = UnitLevel("player") or 60
    db.mages = {
        [me] = { name = "Aldren Brightwater", where = "PvE Alliance", level = level,
            water = mine.water, food = mine.food, gem = mine.gem },
        ["Sample Frostmage-Demorealm"] = { name = "Sample Frostmage", where = "PvE Alliance", level = 60, water = 7, food = 7, gem = 4 },
        ["Demo Arcanist-Demorealm"] = { name = "Demo Arcanist", where = "PvP Horde", level = 34, water = 4, food = 4, gem = 1 },
    }
    -- only this character's own profile stays (as the made-up Aldren); other characters' profiles go
    for key in pairs(db.profiles) do
        if key ~= "default" and key ~= me then db.profiles[key] = nil end
    end
    if db.uses then for key in pairs(db.uses) do if key ~= me then db.uses[key] = nil end end end
    -- players set up by name are real people: none of them in the tour
    for _, p in pairs(db.profiles) do p.players = {} end
    for _, p in pairs(db.named or {}) do p.players = {} end
end

local function Stage(db)
    local now = Now()
    StageNames(db)
    db.enabled = true
    db.autoGroupOnly, db.autoLimit, db.autoLimitCount, db.autoCounts = true, true, 1, nil
    -- a player override on the profile this character builds on: Sample Priest gets 3 water and a rank lower
    local base = ns.Profile(ns.BaseKey())
    -- on Max level and on the one this character builds on, so the Trades step shows it on either
    local priest = { slots = { "water1", "water1", "water1", "water2" } }
    db.profiles.default.players["sample priest"] = priest
    if base then base.players["sample priest"] = ns.CopyEntry(priest) end
    db.served = nil
    db.ledger = { session = now - 2 * HOUR, entries = {
        { k = "trade", who = "Sample Hunter", class = "HUNTER", cat = "other", water = 40, food = 40, money = 0, t = now - 3 * DAY },
        { k = "trade", who = "Demo Paladin", class = "PALADIN", cat = "bnet", water = 60, food = 20, money = 10000, tip = "water", t = now - DAY - 4 * HOUR },
        { k = "trade", who = "Sample Druid", class = "DRUID", cat = "other", water = 0, food = 0, money = 3000, tip = "port", t = now - 5 * HOUR },
        { k = "trade", who = "Sample Hunter", class = "HUNTER", cat = "other", water = 40, food = 40, money = 0, t = now - 100 * 60 },
        { k = "trade", who = "Sample Rogue", class = "ROGUE", cat = "guild", water = 0, food = 40, money = 5000, tip = "water", t = now - 80 * 60 },
        { k = "trade", who = "Test Warlock", class = "WARLOCK", cat = "friend", water = 40, food = 20, money = 2000, tip = "water", t = now - 70 * 60 },
        { k = "trade", who = "Sample Warrior", class = "WARRIOR", cat = "party", water = 0, food = 40, money = 0, t = now - 40 * 60 },
        { k = "trade", who = "Sample Priest", class = "PRIEST", cat = "party", water = 80, food = 0, money = 0, t = now - 39 * 60 },
        { k = "trade", who = "Demo Shaman", class = "SHAMAN", cat = "raid", water = 60, food = 20, money = 0, t = now - 15 * 60 },
    } }
end

---------------------------------------------------------------------------------------------------
-- The steps, in the README's order
---------------------------------------------------------------------------------------------------

local function Config() return _G.WaterboyReimaginedConfig end
-- The rightmost of the config window and the Conjure now panel beside it: the tour panel goes past both.
local function ConfigEdge()
    local m = _G.WaterboyReimaginedManualConjure
    if m and m:IsShown() then return m end
    return Config()
end
local function Popup() return _G.WaterboyReimaginedTradePopup end
local function HideAll()
    if ns.HideTradePopup then ns.HideTradePopup() end
    local c = Config()
    if c then c:Hide() end
end
local function MarkConfig() ns.DemoMark(Config(), "TOPLEFT", 14, -6) end

ns.DEMO_STEPS = {
    { key = "intro",
        enter = HideAll,
        lines = { "Waterboy Reimagined fills trades with your mage's conjured water and food, and conjures your stock with one macro.",
            "Everything in this tour is made up: nothing is traded, conjured or deleted, and your settings aren't touched." } },
    { key = "fill", frame = Popup,
        enter = function()
            local c = Config()
            if c then c:Hide() end
            local want, src = ns.Want("Sample Warrior", "WARRIOR")
            ns.ShowTradePopup("Sample Warrior", "WARRIOR", want, src)
            -- left of the screen's center, clear of your character (there's no trade window to sit beside)
            local p = Popup()
            p:ClearAllPoints()
            p:SetPoint("RIGHT", UIParent, "CENTER", -160, 40)
            ns.DemoMark(Popup(), "TOPLEFT", 12, -6)
        end,
        lines = { "When someone opens a trade with your mage, the stacks their class wants go in by themselves. You check them and press Trade.",
            "When a trade isn't filled for you, this panel shows beside the trade window: Add to trade puts the stacks in; right-click a slot to leave it out.",
            "Here Sample Warrior would get food: warriors don't drink." } },
    { key = "limits", frame = ConfigEdge,
        enter = function() ns.HideTradePopup(); ns.OpenGeneral(); MarkConfig() end,
        lines = { "General tab: Fill trades automatically, and its two limits, both on by default.",
            "Only for party and raid members: strangers get the panel instead. Limit automatic trades per session: 1 per player, then the panel.",
            "Chat logging (Basic) says why a trade wasn't filled." } },
    { key = "settings", frame = ConfigEdge,
        enter = function() ns.OpenConfig("players", "sample priest"); ns.ShowProfileInConfig(ns.BaseKey()); MarkConfig() end,
        lines = { "Trades tab: what each class gets, and overrides for players by name. Sample Priest gets 3 top water and 1 a rank lower.",
            "Drag water and food onto the 6 slots. Ranks are relative (top, -1), so they move up as you learn new ones." } },
    { key = "loadouts", frame = ConfigEdge,
        enter = function()
            ns.OpenLoadouts()
            MarkConfig()
            ns.DemoMark(_G.WaterboyReimaginedManualConjure, "TOPLEFT", 8, -4)
        end,
        lines = { "Loadouts tab: what to keep in your bags solo, in a party and in a raid. Put macro on cursor gives you the Waterboy macro.",
            "Each press of the macro restacks, then conjures one thing your loadout is short of, until chat says Loadout complete.",
            "Conjure now: your top ranks and mana gems, one click each. In the tour nothing is cast." } },
    { key = "mages", frame = ConfigEdge,
        enter = function()
            if ns.ProfilesOn() then ns.OpenProfiles() else ns.OpenGeneral() end
            MarkConfig()
        end,
        lines = function()
            return { "One setup for all your mages: a default every mage on the account uses, and per-mage overrides for just what a mage needs.",
                ns.ProfilesOn() and "Profiles tab: Max level, Levelling and your own; the picker top left says which one you're editing."
                    or "General tab: the mages on this account. The picker top left of Trades and Loadouts says which profile you're editing." }
        end },
    { key = "ledger", frame = ConfigEdge,
        enter = function() ns.OpenLedger(); MarkConfig() end,
        lines = { "Ledger tab: who you gave water and food to, and their tips, for this session, today and the last 7 days.",
            "Filter by Group, Raid, Guild, Friend or Other; By person shows the generous ones and the ones who never tip.",
            "Groups rarely tip; Sample Hunter, a stranger, took 2 trades and tipped nothing." } },
    { key = "done",
        enter = HideAll,
        lines = { "That's the tour. For real: /wbr or the minimap button, set up the Trades tab, then Loadouts > Put macro on cursor.",
            "/wbr demo replays the tour; /wbr help lists every command." } },
}

-- Scenarios outside the tour, for the listing's screenshots: the Trades and Loadouts tabs on the Max level
-- (default) profile, which every mage builds on.
ns.DEMO_EXTRAS = {
    { key = "trades-default", frame = ConfigEdge,
        enter = function() ns.OpenConfig("classes", "PRIEST"); ns.ShowProfileInConfig("default"); MarkConfig() end,
        lines = { "Trades tab on the Max level profile: what each class gets on every mage that builds on it." } },
    { key = "loadouts-default", frame = ConfigEdge,
        enter = function() ns.OpenLoadouts("default"); MarkConfig() end,
        lines = { "Loadouts tab on the Max level profile: the stacks every mage on it keeps solo, in a party and in a raid." } },
}

---------------------------------------------------------------------------------------------------
-- The tour panel: beside the right edge of the frame the step shows, or at the top center; draggable.
---------------------------------------------------------------------------------------------------

local function Button(p, text, w)
    local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    b:SetSize(w, 22)
    b:SetText(text)
    return b
end

local function Panel()
    if panel then return panel end
    local p = CreateFrame("Frame", "WaterboyReimaginedTourPanel", UIParent, "BackdropTemplate")
    p:SetSize(300, 120)
    p:SetFrameStrata("DIALOG")
    p:SetFrameLevel(50)
    p:SetClampedToScreen(true)
    p:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    p:SetBackdropColor(0.04, 0.04, 0.04, 0.97)
    p:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    p:EnableMouse(true)
    p:SetMovable(true)
    if p.SetDontSavePosition then p:SetDontSavePosition(true) end
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart", p.StartMoving)
    p:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if ns.demo then ns.demo.dragged = true end -- the player put it there: it stays for this tour
    end)
    local title = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, -8)
    title:SetText("Waterboy tour")
    p.count = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    p.count:SetPoint("TOPRIGHT", -10, -9)
    p.text = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    p.text:SetPoint("TOPLEFT", 12, -28)
    p.text:SetWidth(276)
    p.text:SetJustifyH("LEFT")
    p.back = Button(p, "Back", 70)
    p.back:SetPoint("BOTTOMLEFT", 10, 10)
    p.back:SetScript("OnClick", function() ns.DemoStep(-1) end)
    p.next = Button(p, "Next", 70)
    p.next:SetPoint("BOTTOMRIGHT", -10, 10)
    p.next:SetScript("OnClick", function() ns.DemoStep(1) end)
    p.stop = Button(p, "End tour", 90)
    p.stop:SetPoint("BOTTOM", 0, 10)
    p.stop:SetScript("OnClick", function() ns.EndDemo() end)
    ns.DemoMark(p, "TOPLEFT", 10, -6)
    p.wbrNoMark = true -- the panel itself hides in screenshot mode (UpdateMarks)
    panel = p
    return p
end

local function Place(frame)
    if ns.demo.dragged then return end
    panel:ClearAllPoints()
    if frame and frame:IsShown() then panel:SetPoint("TOPLEFT", frame, "TOPRIGHT", 6, 0)
    else panel:SetPoint("TOP", UIParent, "TOP", 0, -120) end
end

local function Lines(s) return type(s.lines) == "function" and s.lines() or s.lines or {} end

-- `extra`: a scenario outside the tour (ns.DEMO_EXTRAS); Next from it goes to the tour's first step.
local function Show(i, extra)
    local d, steps = ns.demo, ns.DEMO_STEPS
    i = math.max(1, math.min(i, #steps))
    d.step, d.extra = i, extra
    local s = extra or steps[i]
    if s.enter then s.enter() end
    local lines = Lines(s)
    local count = extra and "extra" or (i .. "/" .. #steps)
    -- The tour's lines always print, whatever the chat-logging level: the player asked for them.
    for n, l in ipairs(lines) do ns.Print((n == 1 and ("Tour " .. count .. ": ") or "") .. l) end
    local p = Panel()
    p.text:SetText(table.concat(lines, "\n\n"))
    p:SetHeight(28 + (p.text:GetStringHeight() or 60) + 44)
    p.count:SetText(count)
    p.back:SetEnabled(not extra and i > 1)
    p.next:SetText((not extra and i == #steps) and "Done" or "Next")
    p:Show()
    Place(s.frame and s.frame())
    UpdateMarks()
end

function ns.DemoStep(delta)
    local d = ns.demo
    if not d then return ns.Print("The tour isn't running: /wbr demo starts it.") end
    if d.extra then return Show(1) end
    if delta > 0 and d.step >= #ns.DEMO_STEPS then return ns.EndDemo() end
    Show(d.step + delta)
end

-- A tour step's index, or (nil, the scenario) for an extra one.
local function Find(name)
    for i, s in ipairs(ns.DEMO_STEPS) do if s.key == name then return i end end
    for _, s in ipairs(ns.DEMO_EXTRAS) do if s.key == name then return nil, s end end
end

function ns.StartDemo(name)
    local at, extra
    if name then at, extra = Find(name) end
    if name and not (at or extra) then return ns.Print("No tour step '" .. name .. "': /wbr demo list names them.") end
    if InCombatLockdown() then return ns.Print("The tour can't start in combat.") end
    if TradeFrame and TradeFrame:IsShown() then return ns.Print("Close the trade window first, then /wbr demo.") end
    if ns.demo then ns.EndDemo(true) end
    local real = ns.DB()
    if not real then return end
    ns.demo = { refused = 0, real = real, step = 1 }
    ns.SetDB(Copy(real))
    Stage(ns.DB())
    if ns.RearmConjure then ns.RearmConjure() end
    ns.Print("Tour: everything shown is made up, and nothing is traded, conjured or deleted. End tour (or /wbr demo off) ends it.")
    Show(at or 1, extra)
end

function ns.EndDemo(quiet)
    local d = ns.demo
    if not d then return end
    if ns.HideTradePopup then ns.HideTradePopup() end
    ns.SetDB(d.real)
    ns.demo = nil
    if panel then panel:Hide() end
    UpdateMarks()
    if ns.RearmConjure then ns.RearmConjure() end
    if ns.RefreshConfig then ns.RefreshConfig() end
    if ns.UpdateMinimapButton then ns.UpdateMinimapButton() end
    if not quiet then ns.Print("Tour over: your real settings and ledger are back. /wbr demo replays it.") end
end

-- /wbr demo [next||back||off||list||shots||<step>]
function ns.DemoCommand(rest)
    rest = rest or ""
    if rest == "" or rest == "start" then return ns.StartDemo() end
    if rest == "next" then return ns.DemoStep(1) end
    if rest == "back" then return ns.DemoStep(-1) end
    if rest == "off" or rest == "end" or rest == "stop" then
        if not ns.demo then return ns.Print("The tour isn't running.") end
        return ns.EndDemo()
    end
    if rest == "list" then
        local names = {}
        for _, s in ipairs(ns.DEMO_STEPS) do names[#names + 1] = s.key end
        local extras = {}
        for _, s in ipairs(ns.DEMO_EXTRAS) do extras[#extras + 1] = s.key end
        return ns.Print("Tour steps: " .. table.concat(names, ", ") .. "; outside the tour: " .. table.concat(extras, ", ")
            .. " (/wbr demo <name>).")
    end
    if rest == "shots" or rest == "shots clean" then
        if ns.DemoShots then return ns.DemoShots(rest == "shots clean") end
        return ns.Print("Unknown tour step 'shots': /wbr demo list names them.")
    end
    ns.StartDemo(rest)
end

local ev = CreateFrame("Frame")
ns.RegisterEvents(ev, { "PLAYER_LOGOUT", "PLAYER_REGEN_DISABLED" })
ev:SetScript("OnEvent", function(_, event)
    local d = ns.demo
    if not d then return end
    if event == "PLAYER_LOGOUT" then
        ns.SetDB(d.real) -- the game saves the real settings, never the tour's copy
    elseif event == "PLAYER_REGEN_DISABLED" then
        ns.EndDemo(true)
        ns.Print("Combat started, so the tour ended. /wbr demo starts it again.")
    end
end)
