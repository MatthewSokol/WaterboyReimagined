-- Upgrade from 1.0.0: load this build on SavedVariables 1.0.0 wrote (tools/fixtures/sv-1.0.0.lua, the harness's
-- pre file). Profiles are always on since 1.1.0, so every setting must keep working on Max level (a level 60
-- mage) and on Levelling (a lower one), which for an upgrade starts as a copy of the old Default.
FIRE("ADDON_LOADED", "WaterboyReimagined")
FIRE("PLAYER_LOGIN")
FIRE("SPELLS_CHANGED")
local db = WaterboyReimaginedDB
local function check(ok, label) print((ok and "ok " or "ERROR: ") .. label) end
local function slots(name, class) local w = NS.Want(name, class); return w and #w.slots or -1 end

local function settingsKept(when)
  check(slots("Nobody", "PRIEST") == 5, when .. ": the old default's priest setting (3 water 2 food) is kept")
  check(slots("Nobody", "WARRIOR") == 1, when .. ": this mage's own warrior setting still wins")
  check(slots("Grimbold", "ROGUE") == 2, when .. ": the player setting still wins over the class")
  local solo, soloInherited = NS.Loadout("solo")
  check(solo and solo.counts.water1 == 5 and not soloInherited, when .. ": this mage's own solo loadout (5 water) is kept")
  local party, partyInherited = NS.Loadout("party")
  check(party and party.counts.water1 == 2 and partyInherited,
    when .. ": party still comes from the saved default (2 water), not the new defaults")
end

check(NS.ProfileName(NS.BaseKey()) == "Max level", "level 60: this mage builds on Max level, the old default")
settingsKept("level 60")
check(db.chatLog == "verbose" and db.debug == nil and db.chatLogMigrated, "the old debug switch became Verbose")
check(db.profiles.default.classes.PRIEST and #db.profiles.default.classes.PRIEST.slots == 5, "the saved default profile is untouched")
local lev = NS.Profile("@Levelling")
check(lev and lev.kind == "levelling" and #lev.classes.PRIEST.slots == 5 and lev.players.grimbold ~= nil,
  "Levelling starts as a copy of the old default (priest, player settings)")

STUB_LEVEL = 20
check(NS.ProfileName(NS.BaseKey()) == "Levelling", "level 20: this mage builds on Levelling")
settingsKept("level 20")
STUB_LEVEL = nil
