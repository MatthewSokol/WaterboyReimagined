-- Mana gems at level 28 (the first gem): Agate is the only one known, so Gem and Gem -1 are both Agate.
-- One Agate in the bags must be enough, and every gem is cast by its plain name (gem spells have no ranks).
STUB_KNOWN = { [759] = true, [5504] = true, [5505] = true, [5506] = true, [6127] = true, [587] = true, [597] = true, [990] = true }
FIRE("ADDON_LOADED", "WaterboyReimagined")
FIRE("PLAYER_LOGIN")
FIRE("SPELLS_CHANGED")
local AGATE, W = 5514, 3772 -- Conjured Spring Water: the 4th water rank
local function check(ok, label) print((ok and "ok " or "ERROR: ") .. label) end
local solo = NS.Profile("default").loadouts.solo
solo.counts.gem1, solo.counts.gem2 = 1, 1
NS.Profile("default").gemOrder = nil
STUB_ITEMS = {}
check(NS.NextConjureNow() == AGATE, "no gem yet: Agate first (got " .. tostring(NS.NextConjureNow()) .. ")")
local function spell() FIRE("BAG_UPDATE_DELAYED"); return WaterboyReimaginedConjure:GetAttribute("spell") end
check(spell() == "Conjure Mana Agate", "the button casts \"Conjure Mana Agate\", no rank (got " .. tostring(spell()) .. ")")
STUB_ITEMS = { [AGATE] = 1 }
check(NS.NextConjureNow() == W, "one Agate in the bags: on to water, though Gem -1 is Agate too (got " .. tostring(NS.NextConjureNow()) .. ")")
-- every gem, once known, is cast by its plain name
for _, g in ipairs({ { 3552, 5513, "Jade" }, { 10053, 8007, "Citrine" }, { 10054, 8008, "Ruby" } }) do
  STUB_KNOWN[g[1]] = true
  FIRE("SPELLS_CHANGED")
  STUB_ITEMS = {}
  local got = spell()
  check(got == "Conjure Mana " .. g[3], g[3] .. " is the top gem: cast by name, no rank (got " .. tostring(got) .. ")")
end
