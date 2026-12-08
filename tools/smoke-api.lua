-- The public API (Orders.lua): WaterboyReimaginedAPI.AddTemporaryOrder(name, waterStacks, foodStacks, source).
-- Bad arguments and non-mages get false; an order raises the conjure goal on top of the loadout, fills the next
-- trade with that player, and ends after a completed trade or 15 minutes. Stacks are 20 in the stub.
local W, F = 8079, 22895
local API = WaterboyReimaginedAPI
local function check(label, cond) print((cond and "ok " or "ERROR: ") .. label) end
local function expect(label, want)
  local got = NS.NextConjureNow()
  print((got == want and "ok " or "ERROR: ") .. label .. ": next " .. tostring(got) .. ", expected " .. tostring(want))
end
local chat = {}
local realPrint = print
NS.LogSink = function(_, msg) chat[#chat + 1] = msg end -- every chat line, whatever the log level

check("the global exists, version " .. tostring(API and API.version), API and type(API.AddTemporaryOrder) == "function")
check("before the saved settings load: false", API.AddTemporaryOrder("Grimbold", 2, 0, "Opportunist") == false)
FIRE("ADDON_LOADED", "WaterboyReimagined")
check("not a mage (before login says so): false", API.AddTemporaryOrder("Grimbold", 2, 0, "Opportunist") == false)
FIRE("PLAYER_LOGIN")
FIRE("SPELLS_CHANGED")
for _, g in ipairs(NS.LOADOUT_GROUPS) do -- 2 water, 1 food, no gems
  local c = NS.Profile("default").loadouts[g].counts
  c.water1, c.food1, c.gem1, c.gem2 = 2, 1, 0, 0
end

-- bad arguments: false, and nothing added
local bad = {
  { "no name", nil, 2, 0 }, { "a number for a name", 42, 2, 0 }, { "an empty name", "  ", 2, 0 },
  { "a chat code in the name", "|cffff0000Grimbold", 2, 0 }, { "a 70-letter name", string.rep("a", 70), 1, 0 },
  { "nothing ordered", "Grimbold", 0, 0 }, { "negative stacks", "Grimbold", -1, 0 },
  { "stacks as text", "Grimbold", "2", 0 }, { "NaN stacks", "Grimbold", 0 / 0, 0 },
  { "endless stacks", "Grimbold", math.huge, 0 }, { "a table for food", "Grimbold", 1, {} },
}
for _, b in ipairs(bad) do
  local ok, r = pcall(API.AddTemporaryOrder, b[2], b[3], b[4], "Opportunist")
  check("bad arguments (" .. b[1] .. "): false", ok and r == false)
end
check("no order after bad arguments", #NS.Orders() == 0)

-- an order: the macro aims for it on top of the loadout
STUB_ITEMS = { [W] = 40, [F] = 20 }
expect("loadout complete before the order", nil)
check("an order is accepted", API.AddTemporaryOrder("Grimbold-Realm", 2, 0, "Opportunist") == true)
check("its chat line", chat[#chat] == "Grimbold: 2 stacks of water added for 15 minutes (from Opportunist)")
realPrint("   chat: " .. tostring(chat[#chat]))
expect("2 more stacks of water wanted", W)
STUB_ITEMS = { [W] = 80, [F] = 20 }
expect("order's water in the bags", nil)
check("matched by full name (Forever surname)", NS.OrderFor("Grimbold Stonebrook") ~= nil)
check("/wbr loadout shows the order", table.concat(NS.LoadoutStatus(), "\n"):find("Order: Grimbold, 2 water + 0 food stacks (from Opportunist), 15 min left", 1, true) ~= nil)
local want, src = NS.TradeWant("Grimbold Stonebrook", "PRIEST")
check("group loadouts and the ledger don't see it (counted once, apart)", not select(2, NS.Want("Grimbold Stonebrook", "PRIEST")):find("^order"))
check("a trade with them gets the order: " .. NS.Describe(want) .. " [" .. src .. "]",
  #want.slots == 2 and want.slots[1] == "water1" and src:find("^order from Opportunist"))

-- a colon call and a second player: orders add up
check("colon call, another player's food", API:AddTemporaryOrder("Thrall Stormborn", 0, 1, "Opportunist") == true)
expect("both orders together: their food next", F)
STUB_ITEMS = { [W] = 80, [F] = 40 }
expect("both orders met", nil)
check("the same player again replaces their order", API.AddTemporaryOrder("Thrall", 0, 1) == true and #NS.Orders() == 2)
check("no source: from another addon", chat[#chat]:find("(from another addon)", 1, true) ~= nil)
check("big orders stop at a trade window", API.AddTemporaryOrder("Jaina", 9, 9, "Opportunist") == true
  and #NS.OrderFor("Jaina").entry.slots == 6)

-- a completed trade ("Trade complete.") fills Grimbold's order
FIRE("TRADE_SHOW")
FIRE("UI_INFO_MESSAGE", 0, "Trade complete.")
FIRE("TRADE_CLOSED")
check("Trade complete. ends the order", NS.OrderFor("Grimbold") == nil and NS.OrderFor("Thrall") ~= nil)

-- no "Trade complete." line: the conjured water leaving the bags does it; a cancelled trade doesn't
local bagCount = 40
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end
C_Container.GetContainerItemInfo = function(bag, slot) return { itemID = W, stackCount = bagCount, isLocked = false } end
API.AddTemporaryOrder("Grimbold", 1, 0, "Opportunist")
STUB_TIMERS = {}
FIRE("TRADE_SHOW")
FIRE("TRADE_CLOSED")
for _, t in ipairs(STUB_TIMERS) do t() end
check("a cancelled trade keeps the order", NS.OrderFor("Grimbold") ~= nil)
STUB_TIMERS = {}
FIRE("TRADE_SHOW")
bagCount = 20
FIRE("TRADE_CLOSED")
for _, t in ipairs(STUB_TIMERS) do t() end
check("water left the bags: the order ends", NS.OrderFor("Grimbold") == nil)
C_Container.GetContainerNumSlots = function() return 0 end

-- 15 minutes on, the rest run out
STUB_TIME = 1 + 15 * 60 + 1
check("orders run out after 15 minutes", #NS.Orders() == 0 and NS.OrderFor("Thrall") == nil)
STUB_ITEMS = { [W] = 40, [F] = 20 }
expect("back to the loadout", nil)

-- the journal proves the steps without names
local seen = {}
for _, e in ipairs(WaterboyReimaginedDB.journal or {}) do
  seen[e.step] = true
  for _, name in ipairs({ "Grimbold", "Thrall", "Jaina", "Stonebrook" }) do
    if tostring(e.info):find(name, 1, true) then print("ERROR: a name in the journal: " .. e.step) end
  end
end
for _, step in ipairs({ "api-order", "api-order-done", "trade-order" }) do check("journal " .. step, seen[step]) end
