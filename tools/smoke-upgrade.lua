-- Upgrade from 1.0.0: load this build on SavedVariables 1.0.0 wrote (tools/fixtures/sv-1.0.0.lua, the harness's
-- pre file). Every setting must keep working, with the Profiles beta off and on (#29 changed how the default
-- profile is looked up).
FIRE("ADDON_LOADED", "WaterboyReimagined")
FIRE("PLAYER_LOGIN")
FIRE("SPELLS_CHANGED")
local db = WaterboyReimaginedDB
local function check(ok, label) print((ok and "ok " or "ERROR: ") .. label) end
local function slots(name, class) local w = NS.Want(name, class); return w and #w.slots or -1 end

local function settingsKept(when)
  check(slots("Nobody", "PRIEST") == 5, when .. ": the default profile's priest setting (3 water 2 food) is kept")
  check(slots("Nobody", "WARRIOR") == 1, when .. ": this mage's own warrior setting still wins")
  check(slots("Grimbold", "ROGUE") == 2, when .. ": the player setting still wins over the class")
  local solo, soloInherited = NS.Loadout("solo")
  check(solo and solo.counts.water1 == 5 and not soloInherited, when .. ": this mage's own solo loadout (5 water) is kept")
  local party, partyInherited = NS.Loadout("party")
  check(party and party.counts.water1 == 2 and partyInherited,
    when .. ": party still comes from the saved default (2 water), not the new defaults")
end

check(not NS.ProfilesOn() and NS.BaseKey() == "default", "beta off: this mage builds on the default profile")
settingsKept("beta off")
check(db.chatLog == "verbose" and db.debug == nil and db.chatLogMigrated, "the old debug switch became Verbose")
check(db.profiles.default.classes.PRIEST and #db.profiles.default.classes.PRIEST.slots == 5, "the saved default profile is untouched")

CALL("/wbr profiles on", SlashCmdList.WATERBOYREIMAGINED, "profiles on")
check(NS.ProfileName(NS.BaseKey()) == "Max level", "beta on: a level 60 mage uses Max level, the old default")
settingsKept("beta on")
CALL("/wbr profiles off", SlashCmdList.WATERBOYREIMAGINED, "profiles off")
settingsKept("beta off again")
