-- Waterboy Reimagined: Profiles (beta). Off until you type /wbr profiles on; off, nothing here runs and every
-- character builds on the one Default profile, as before.
--
-- On, there are named profiles besides Default, which is then shown as Max level:
--   Max level  - "default" in the saved data, your settings from before (made for level 60)
--   Levelling  - "@Levelling": one stack per class in trades, and 2 water, 1 food and your top gem for yourself
--   your own   - "@<name>", made with New profile (a copy of another one)
-- Each character builds on one of them (its base): the one it picked (db.uses[character key]), or by default
-- Levelling below max level and Max level at it. A character's own changes still go on top, as before.
-- Like Bartender's profiles, Copy from replaces a profile's settings with another's: a starting set, a named
-- profile, or what another mage uses. Copying never touches player settings (they're about people, not levels).
-- Turning the beta off keeps everything; it's used again when you turn it back on.

local ADDON_NAME, ns = ...

local BUILT_IN = { ["max level"] = true, ["levelling"] = true, ["automatic"] = true, ["auto"] = true, ["default"] = true }
local MAX_NAME = 24

local function DB() return ns.DB() end

-- Copies of the trades, loadouts and gem order `source` gives: "starting:max" / "starting:levelling" (the
-- built-in starting sets), a base profile key ("default", "@Name") or a character key (what it uses: its own
-- changes over its base). Also returns which starting set the source comes from.
local function Snapshot(source)
    local s = { classes = {}, loadouts = {} }
    local kind = source:match("^starting:(%a+)$")
    if kind then
        for _, c in ipairs(ns.CLASSES) do s.classes[c] = ns.DefaultClassEntry(c, kind) end
        for _, g in ipairs(ns.LOADOUT_GROUPS) do s.loadouts[g] = ns.DefaultLoadout(g, kind) end
        return s, kind
    end
    local baseKey = ns.IsBaseKey(source) and source or ns.BaseKey(source)
    local own = not ns.IsBaseKey(source) and ns.Profile(source) or nil
    local base = ns.Profile(baseKey)
    for _, c in ipairs(ns.CLASSES) do
        local e = (own and own.classes[c]) or base.classes[c]
        if e then s.classes[c] = ns.CopyEntry(e) end
    end
    for _, g in ipairs(ns.LOADOUT_GROUPS) do
        local lo = (own and own.loadouts and own.loadouts[g]) or base.loadouts[g]
        if lo then s.loadouts[g] = ns.CopyLoadout(lo) end
    end
    s.gemOrder = (own and own.gemOrder) or base.gemOrder
    return s, ns.ProfileKind(baseKey)
end

-- Copies of the player settings `source` has (a character's: its base's plus its own). A starting set has none,
-- so a profile made from one gets Max level's, and the friends you've set up keep their settings.
local function PlayersOf(source)
    local out = {}
    if source:find("^starting:") then source = "default" end
    local baseKey = ns.IsBaseKey(source) and source or ns.BaseKey(source)
    for k, e in pairs(ns.Profile(baseKey).players) do out[k] = ns.CopyEntry(e) end
    local own = not ns.IsBaseKey(source) and ns.Profile(source)
    if own then for k, e in pairs(own.players) do out[k] = ns.CopyEntry(e) end end
    return out
end

local function EnsureLevelling()
    local db = DB()
    db.named = db.named or {}
    if db.named.Levelling then return end
    local s = Snapshot("starting:levelling")
    db.named.Levelling = { kind = "levelling", classes = s.classes, loadouts = s.loadouts, players = PlayersOf("default") }
end

-- At login (from InitDB): fill in anything a named profile is missing, from its starting set.
function ns.InitProfiles()
    local db = DB()
    if db.beta and db.beta.profiles then EnsureLevelling() end
    for name, p in pairs(db.named or {}) do
        if type(p) ~= "table" then
            db.named[name] = nil
        else
            p.kind = p.kind == "levelling" and "levelling" or "max"
            p.classes, p.players, p.loadouts = p.classes or {}, p.players or {}, p.loadouts or {}
            for _, c in ipairs(ns.CLASSES) do
                if not p.classes[c] then p.classes[c] = ns.DefaultClassEntry(c, p.kind) end
            end
            for _, g in ipairs(ns.LOADOUT_GROUPS) do
                if not p.loadouts[g] then p.loadouts[g] = ns.DefaultLoadout(g, p.kind) end
            end
        end
    end
end

function ns.SetProfilesOn(on)
    local db = DB()
    db.beta = db.beta or {}
    db.beta.profiles = on and true or nil
    if not next(db.beta) then db.beta = nil end
    if on then EnsureLevelling() end
    ns.Journal("profiles", true, on and "beta on" or "beta off")
end

-- Base profile keys, Max level and Levelling first, then yours by name.
function ns.NamedProfiles()
    local db = DB()
    local list, custom = { "default" }, {}
    if db.named and db.named.Levelling then list[2] = "@Levelling" end
    for name in pairs(db.named or {}) do if name ~= "Levelling" then custom[#custom + 1] = name end end
    table.sort(custom, function(a, b) return a:lower() < b:lower() end)
    for _, name in ipairs(custom) do list[#list + 1] = "@" .. name end
    return list
end

-- The profile a character picked (a name, or nil = automatic).
function ns.UsesChoice(key)
    local db = DB()
    return db.uses and db.uses[key or ns.CharKey()]
end

-- Character `key` builds on `name` ("Max level", "Levelling", one of yours), or nil = automatic.
function ns.SetUses(key, name)
    local db = DB()
    db.uses = db.uses or {}
    db.uses[key or ns.CharKey()] = name
    if not next(db.uses) then db.uses = nil end
    local kind = name == nil and "automatic" or name == "Max level" and "max level" or name == "Levelling" and "levelling"
        or "own"
    ns.Journal("profiles", true, "uses " .. kind)
end

-- Mages (known characters) that build on base profile `key` right now.
function ns.UsersOf(key)
    local out = {}
    for _, k in ipairs(ns.KnownMages()) do if ns.BaseKey(k) == key then out[#out + 1] = k end end
    return out
end

-- Replace `target`'s trades, loadouts and gem order with `source`'s (see Snapshot). Player settings stay.
-- A character target gets them as its own changes, so they hold whatever its base does later.
function ns.CopyProfile(target, source)
    local s = Snapshot(source)
    local p = ns.IsBaseKey(target) and ns.Profile(target) or ns.Profile(target, true)
    p.classes, p.loadouts, p.gemOrder = s.classes, s.loadouts, s.gemOrder
    ns.Journal("profiles", true, "copy")
end

-- A new named profile, a copy of `source` (players included). Returns its key, or nil and why not.
function ns.NewProfile(name, source)
    local db = DB()
    name = strtrim(name or "")
    if name == "" then return nil, "Type a name for the new profile first." end
    if #name > MAX_NAME then return nil, "Profile names can be " .. MAX_NAME .. " letters at most." end
    if name:find("|", 1, true) or name:find("@", 1, true) then return nil, "Profile names can't have | or @ in them." end
    if BUILT_IN[name:lower()] then return nil, "\"" .. name .. "\" is taken: pick another name." end
    for n in pairs(db.named or {}) do
        if n:lower() == name:lower() then return nil, "There's already a profile called " .. n .. "." end
    end
    local s, kind = Snapshot(source)
    db.named = db.named or {}
    db.named[name] = { kind = kind, classes = s.classes, loadouts = s.loadouts, gemOrder = s.gemOrder,
        players = PlayersOf(source) }
    ns.Journal("profiles", true, "new")
    return "@" .. name
end

-- Delete one of your named profiles (Max level and Levelling stay: Reset them instead). Characters that built
-- on it go back to automatic.
function ns.DeleteProfile(key)
    local db = DB()
    local name = ns.IsBaseKey(key) and key ~= "default" and key:sub(2)
    if not name or name == "Levelling" or not (db.named and db.named[name]) then return false end
    db.named[name] = nil
    for k, v in pairs(db.uses or {}) do if v == name then db.uses[k] = nil end end
    ns.Journal("profiles", true, "delete")
    return true
end

-- Reset to (the Profiles tab): make `target` like `source`. Player settings stay, as with Copy.
--   a character: "auto" or a base profile key -> it uses that profile (and follows it), its own changes dropped;
--                another character's key -> the same pick as that one, and a copy of its own changes
--   a base profile: a starting set ("starting:max" / "starting:levelling"), another profile or a character's
--                current settings, copied in (see CopyProfile)
function ns.ResetTo(target, source)
    if ns.IsBaseKey(target) then ns.CopyProfile(target, source); return end
    local p = ns.Profile(target, true)
    local other = not (source == "auto" or ns.IsBaseKey(source)) and ns.Profile(source) or nil
    p.classes, p.loadouts, p.gemOrder = {}, {}, nil
    if other then
        for c, e in pairs(other.classes) do p.classes[c] = ns.CopyEntry(e) end
        for g, lo in pairs(other.loadouts or {}) do p.loadouts[g] = ns.CopyLoadout(lo) end
        p.gemOrder = other.gemOrder
    end
    local pick
    if source == "auto" then pick = nil
    elseif ns.IsBaseKey(source) then pick = ns.ProfileName(source)
    else pick = ns.UsesChoice(source) end
    ns.SetUses(target, pick)
end

-- How many changes of its own character `key` has over the profile it uses (classes, players, loadout rows,
-- gem order).
function ns.OwnChanges(key)
    local p, n = ns.Profile(key), 0
    if not p then return 0 end
    for _ in pairs(p.classes or {}) do n = n + 1 end
    for _ in pairs(p.players or {}) do n = n + 1 end
    for _ in pairs(p.loadouts or {}) do n = n + 1 end
    if p.gemOrder then n = n + 1 end
    return n
end

---------------------------------------------------------------------------------------------------
-- Save points (the Profiles tab's Save, Save as and Cancel). Changes still apply as you make them, on every tab;
-- the window remembers the profile picked top left as it was when you picked it (or last saved), so Cancel can
-- put that back. Closing the window keeps your changes.
---------------------------------------------------------------------------------------------------

local function Copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = Copy(x) end
    return t
end

local function Same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, x in pairs(a) do if not Same(x, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

local saved -- { key = profile key, p = a copy of its table (false: a character had none), uses = its pick }

local function Capture(key)
    local p = ns.Profile(key)
    return { key = key, p = p and Copy(p) or false, uses = not ns.IsBaseKey(key) and ns.UsesChoice(key) or nil }
end

local function Restore(s)
    local db = DB()
    if ns.IsBaseKey(s.key) then
        local p = ns.Profile(s.key)
        if not (p and s.p) then return end
        for k in pairs(p) do p[k] = nil end -- refill in place: "default" is db.profiles.default
        for k, v in pairs(Copy(s.p)) do p[k] = v end
    else
        db.profiles[s.key] = s.p and Copy(s.p) or nil
        db.uses = db.uses or {}
        db.uses[s.key] = s.uses
        if not next(db.uses) then db.uses = nil end
    end
end

-- The window shows profile `key`: remember it, unless it's the one already remembered.
function ns.RememberProfile(key)
    if not (saved and saved.key == key) then saved = Capture(key) end
end

-- The window closed, or the beta went off: keep everything as it is.
function ns.ForgetProfile() saved = nil end

-- Has profile `key` changed since it was picked or last saved?
function ns.ProfileChanged(key)
    if not (saved and saved.key == key) then return false end
    local now = Capture(key)
    return not Same(now.p, saved.p) or now.uses ~= saved.uses
end

function ns.SaveProfile(key)
    saved = Capture(key)
    ns.Journal("profiles", true, "save")
end

function ns.CancelProfile(key)
    if not (saved and saved.key == key) then return end
    Restore(saved)
    ns.Journal("profiles", true, "cancel")
end

-- Save as: a new named profile with what `key` has now (players included). A character then uses it, with no
-- changes of its own left (they're in the profile); a named profile goes back to how it was when last saved.
-- Returns the new profile's key, or nil and why not.
function ns.SaveAsProfile(key, name)
    local newKey, why = ns.NewProfile(name, key)
    if not newKey then return nil, why end
    if ns.IsBaseKey(key) then
        if saved and saved.key == key then Restore(saved) end
    else
        local p = ns.Profile(key)
        if p then p.classes, p.players, p.loadouts, p.gemOrder = {}, {}, {}, nil end
        ns.SetUses(key, newKey:sub(2))
    end
    saved = Capture(newKey)
    return newKey
end

-- "Levelling (automatic: below level 60)" / "Max level (picked)".
function ns.UsesText(key)
    local name = ns.ProfileName(ns.BaseKey(key))
    if ns.UsesChoice(key) then return name .. " (picked)" end
    return name .. " (automatic: Levelling below level " .. ns.MaxLevel() .. ", Max level at it)"
end

-- A named profile by what you typed ("max", "max level", "levelling", one of yours, any case); nil if none.
local function FindNamed(text)
    local t = strtrim(text or ""):lower()
    if t == "max" or t == "max level" or t == "default" then return "Max level" end
    for name in pairs(DB().named or {}) do if name:lower() == t then return name end end
end

local function ListNames()
    local names = {}
    for _, key in ipairs(ns.NamedProfiles()) do names[#names + 1] = ns.ProfileName(key) end
    return table.concat(names, ", ")
end

-- /wbr profiles [on|off] and /wbr profile [name|auto]
function ns.ProfilesSlash(cmd, args)
    if cmd == "profiles" then
        local want = args[2] and args[2]:lower()
        if want == "on" or want == "off" then
            ns.SetProfilesOn(want == "on")
            if ns.RefreshConfig then ns.RefreshConfig() end
        end
        if not ns.ProfilesOn() then
            ns.Print("Profiles (beta) are off. /wbr profiles on adds Max level, Levelling and your own named profiles.")
            return
        end
        ns.Print("Profiles (beta) are on: " .. ListNames() .. ". This character builds on " .. ns.UsesText() .. ".")
        return
    end
    if not ns.ProfilesOn() then ns.Print("Profiles are a beta: /wbr profiles on first."); return end
    local text = table.concat(args, " ", 2)
    if text == "" then
        ns.Print("This character builds on " .. ns.UsesText() .. ". Profiles: " .. ListNames()
            .. ". /wbr profile <name> or auto.")
        return
    end
    local lower = text:lower()
    if lower == "auto" or lower == "automatic" then
        ns.SetUses(nil, nil)
    else
        local name = FindNamed(text)
        if not name then ns.Print("No profile called \"" .. text .. "\". Profiles: " .. ListNames() .. "."); return end
        ns.SetUses(nil, name)
    end
    ns.Print("This character builds on " .. ns.UsesText() .. ".")
    if ns.RefreshConfig then ns.RefreshConfig() end
end
