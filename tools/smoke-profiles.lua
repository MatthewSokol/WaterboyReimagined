-- Profiles (beta): named profiles that characters build on. Off by default, and off means exactly the old
-- model: every character builds on "default" (shown as Default).
FIRE("ADDON_LOADED", "WaterboyReimagined")
FIRE("PLAYER_LOGIN")
FIRE("SPELLS_CHANGED")
local function check(ok, label) print((ok and "ok " or "ERROR: ") .. label) end

-- beta off (the default): nothing changes
check(not NS.ProfilesOn(), "Profiles beta is off by default")
check(NS.BaseKey() == "default" and NS.BaseKey(NS.CharKey()) == "default", "every character builds on default")
check(NS.ProfileName("default") == "Default", "default is called Default: " .. tostring(NS.ProfileName("default")))
check(NS.IsBaseKey("default") and NS.IsBaseKey("@Levelling") and not NS.IsBaseKey(NS.CharKey()),
  "base keys: default and @names, never a character")
check(NS.ProfileKind("default") == "max", "default resets to the max-level starting settings")
local lev = NS.DefaultClassEntry("PRIEST", "levelling")
check(#lev.slots == 1 and lev.slots[1] == "water1", "levelling priest: 1 water")
local warrior = NS.DefaultClassEntry("WARRIOR", "levelling")
check(#warrior.slots == 1 and warrior.slots[1] == "food1", "levelling warrior: 1 food")
local hunter = NS.DefaultClassEntry("HUNTER", "levelling")
check(#hunter.slots == 2, "levelling hunter: 1 water and 1 food")
check(#NS.DefaultClassEntry("PRIEST").slots == 4, "max-level priest still 4 water")
local lo = NS.DefaultLoadout("raid", "levelling")
check(lo.counts.water1 == 2 and lo.counts.food1 == 1 and lo.counts.gem1 == 1 and lo.counts.gem2 == 0 and lo.makeup,
  "levelling raid: 2 water, 1 food, top gem only, + group's trades")
check(NS.DefaultLoadout("raid").counts.water1 == 4, "max-level raid still 4 water")

-- beta on: Levelling is made from its starting set, with Max level's player settings
local slash = SlashCmdList.WATERBOYREIMAGINED
NS.Profile("default").players["grimbold"] = NS.MakeEntry(1, 1)
CALL("/wbr profiles on", slash, "profiles on")
check(NS.ProfilesOn(), "/wbr profiles on")
check(NS.Profile("@Levelling") and NS.ProfileKind("@Levelling") == "levelling", "Levelling made")
check(NS.Profile("@Levelling").players["grimbold"] ~= nil, "Levelling got Max level's player settings")
check(NS.ProfileName("default") == "Max level", "default shows as Max level")
check(NS.BaseKey() == "default", "level 60, automatic: Max level")
STUB_LEVEL = 20
check(NS.BaseKey() == "@Levelling", "level 20, automatic: Levelling")
local want, src = NS.Want("Nobody", "PRIEST")
check(#want.slots == 1 and src:find("Levelling", 1, true) ~= nil, "levelling priest trade: 1 water [" .. src .. "]")
local lo = NS.Loadout("solo")
check(lo.counts.water1 == 2 and lo.counts.food1 == 1 and lo.counts.gem1 == 1 and lo.counts.gem2 == 0,
  "levelling solo loadout: 2 water, 1 food, top gem only")
check(NS.GemOrder() == "first", "gem order from Levelling: first")

-- picking a profile, and back to automatic
CALL("/wbr profile max", slash, "profile max")
check(NS.BaseKey() == "default" and NS.UsesChoice() == "Max level", "picked Max level")
check(#NS.Want("Nobody", "PRIEST").slots == 4, "Max level priest: 4 water")
CALL("/wbr profile auto", slash, "profile auto")
check(NS.BaseKey() == "@Levelling" and NS.UsesChoice() == nil, "automatic again")
CALL("/wbr profile nonsense", slash, "profile nonsense")
check(NS.BaseKey() == "@Levelling", "an unknown name changes nothing")

-- new profiles: names
local key = NS.NewProfile("Raid night", "default")
check(key == "@Raid night", "new profile Raid night (a copy of Max level)")
check(not NS.NewProfile("levelling", "default"), "a built-in name is refused")
check(not NS.NewProfile("raid NIGHT", "default"), "the same name in other case is refused")
check(not NS.NewProfile("  ", "default"), "an empty name is refused")
check(not NS.NewProfile("a|cffff0000b", "default"), "a | is refused")
CALL("/wbr profile raid night", slash, "profile raid night")
check(NS.BaseKey() == "@Raid night", "builds on Raid night")
check(#NS.Want("Nobody", "PRIEST").slots == 4, "Raid night has Max level's trades")

-- copy from: a starting set, another mage; player settings stay
NS.CopyProfile("@Raid night", "starting:levelling")
check(#NS.Want("Nobody", "PRIEST").slots == 1, "copied Levelling's starting set into Raid night")
check(NS.Profile("@Raid night").players["grimbold"] ~= nil, "the copy kept Raid night's player settings")
NS.DB().mages["Other Mage-Realm"] = { level = 60, water = 7, food = 7 }
NS.Profile("Other Mage-Realm", true).classes.PRIEST = NS.MakeEntry(3, 0)
NS.CopyProfile(NS.CharKey(), "Other Mage-Realm")
check(#NS.Want("Nobody", "PRIEST").slots == 3, "copied another mage's settings into this character")
check(NS.Profile("me").classes.WARRIOR ~= nil, "they're this character's own changes now (every class)")
NS.ResetProfile(NS.CharKey())
check(#NS.Want("Nobody", "PRIEST").slots == 1, "Reset dropped this character's changes")
check(#NS.UsersOf("@Raid night") == 1, "Raid night is used by 1 mage")

-- delete: built-ins stay, users go back to automatic
check(NS.DeleteProfile("@Raid night"), "deleted Raid night")
check(NS.BaseKey() == "@Levelling" and NS.UsesChoice() == nil, "its users are back on automatic")
check(not NS.DeleteProfile("@Levelling") and not NS.DeleteProfile("default"), "Max level and Levelling can't be deleted")

-- reset a built-in; /wbr set and clear change the base this character builds on
NS.Profile("@Levelling").classes.PRIEST = NS.MakeEntry(5, 0)
NS.ResetProfile("@Levelling")
check(#NS.Profile("@Levelling").classes.PRIEST.slots == 1, "Levelling reset to its starting set")
CALL("/wbr set mage 1 0", slash, "set mage 1 0")
check(#NS.Profile("@Levelling").classes.MAGE.slots == 1, "/wbr set changed Levelling")
CALL("/wbr clear mage", slash, "clear mage")
check(#NS.Profile("@Levelling").classes.MAGE.slots == 0, "/wbr clear put Levelling's start back")
CALL("/wbr list", slash, "list")
CALL("/wbr profiles", slash, "profiles")
CALL("/wbr profile", slash, "profile")

-- login fills in a damaged named profile
NS.Profile("@Levelling").classes.DRUID, NS.Profile("@Levelling").loadouts.raid = nil, nil
NS.InitProfiles()
check(NS.Profile("@Levelling").classes.DRUID ~= nil and NS.Profile("@Levelling").loadouts.raid.counts.water1 == 2,
  "login filled in what Levelling was missing")

-- the journal records kinds only, never profile names
local named = false
for _, e in ipairs(WaterboyReimaginedDB.journal or {}) do
  if e.step == "profiles" and tostring(e.info):find("Raid", 1, true) then named = true end
end
check(not named, "the journal has no profile names")

-- the Profiles self-test (only when the Mechanic stub is loaded)
local reg = MECH_REG and MECH_REG.WaterboyReimagined
if reg then
  local r = reg.tests.run("profiles")
  check(r and r.passed, "Profiles self-test with the beta on: " .. tostring(r and r.message))
end

-- beta off: back to Default, nothing lost
CALL("/wbr profiles off", slash, "profiles off")
check(NS.BaseKey() == "default" and NS.ProfileName("default") == "Default", "off: every character on Default again")
check(#NS.Want("Nobody", "PRIEST").slots == 4, "off: priest 4 water again")
check(NS.Profile("@Levelling") ~= nil, "off keeps the named profiles for next time")
STUB_LEVEL = nil
