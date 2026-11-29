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
