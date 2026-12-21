-- LagLens reports (LagLens.lua): counts, the provider and the tooltip hook's time reach a fake LagLens
-- (tools/stub-laglens.lua). Without LagLens, smoke.lua runs the same code with every helper a no-op.
FIRE("ADDON_LOADED", "WaterboyReimagined")
FIRE("PLAYER_LOGIN")
FIRE("SPELLS_CHANGED")
local function check(ok, label) print((ok and "ok " or "ERROR: ") .. label) end
FIRE("BAG_UPDATE_DELAYED")
check((LL_COUNTS["WaterboyReimagined:updates"] or 0) > 0, "bag updates count as updates")
local fn = LL_PROVIDERS["WaterboyReimagined"]
check(type(fn) == "function", "a provider is registered at load")
local t = fn and fn("snapshot") or {}
local n, bad = 0, nil
for k, v in pairs(t) do
  n = n + 1
  if type(k) ~= "string" or (type(v) ~= "number" and type(v) ~= "boolean" and type(v) ~= "string") then bad = k end
end
check(n > 0 and n <= 20 and not bad, "the provider returns up to 20 plain values (" .. n .. ")")
check(t.mage == true and t["casts on the way"] == 0 and t["extra rounds"] == 0, "the provider reads the conjure state")
check(type(t["ledger rows"]) == "number" and type(t["auto-fill"]) == "boolean", "the provider reads saved settings")
check(fn and fn("api") ~= nil, "reading for /laglens api works too")
CALL("hovering an action button", GameTooltip.SetAction, GameTooltip, 2)
check(type(LL_TIME["WaterboyReimagined"]) == "number", "the tooltip hook's time is reported")
