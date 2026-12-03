-- Served (Served.lua): after a trade that gave someone conjured water or food completes, the party and raid
-- loadouts' + group's trades stop counting their share for 90 minutes.
FIRE("ADDON_LOADED", "WaterboyReimagined")
FIRE("PLAYER_LOGIN")
FIRE("SPELLS_CHANGED")
local function check(ok, label) print((ok and "ok " or "ERROR: ") .. label) end
local W, F = 8079, 22895
local NOW = 1000000
time = function() return NOW end

-- a party of a warrior (party1) and a priest (party2)
IsInGroup = function() return true end
GetNumSubgroupMembers = function() return 2 end
local CLASS = { party1 = { "Warrior", "WARRIOR" }, party2 = { "Priest", "PRIEST" } }
local realClass, realName = UnitClass, UnitName
UnitClass = function(u) if CLASS[u] then return CLASS[u][1], CLASS[u][2] end return realClass(u) end
local trading = "party2"
UnitName = function(u)
  if u == "party1" then return "Brannor", "Ironhide" end
  if u == "party2" or (u == "NPC" and trading == "party2") then return "Elisande", "Moonwell" end
  if u == "NPC" and trading == "stranger" then return "Someone", "Else" end
  return realName(u)
end
local priest = NS.UnitFullName("party2")
local function statusLine() return NS.LoadoutStatus()[1] end
check(statusLine():find("(2 players' trade settings added)", 1, true) ~= nil, "both members counted: " .. statusLine())

-- a trade gives the priest 4 stacks of water: both accept, then the game says the trade completed
local tradeItems = { W, W, W, W }
GetTradePlayerItemLink = function(i) return tradeItems[i] and ("|Hitem:" .. tradeItems[i] .. "::|h[x]|h") or nil end
GetTradePlayerItemInfo = function(i) if tradeItems[i] then return "x", 0, 20 end end
local function trade(complete)
  FIRE("TRADE_SHOW")
  FIRE("TRADE_ACCEPT_UPDATE", 1, 1)
  if complete then FIRE("UI_INFO_MESSAGE", 0, ERR_TRADE_COMPLETE or "Trade complete.") end
  FIRE("TRADE_CLOSED")
end
trade(false)
check(not NS.Served(priest), "a trade that never completed serves nobody")
trade(true)
check(NS.Served(priest) ~= nil, "the completed trade: the priest is served")
check(statusLine():find("(1 players' trade settings added) (1 already served", 1, true) ~= nil,
  "the priest's share left out: " .. statusLine())

-- a trade with no conjured water or food serves nobody
trading, tradeItems = "stranger", { 2589 } -- linen cloth
trade(true)
check(NS.Served(NS.UnitFullName("NPC")) == nil, "no water or food given: not served")

-- the order the game really uses: only one side's accept is ever announced, the window empties, then the
-- "Trade complete." line (the in-game bug: waiting for both accepts missed every trade)
NS.ClearServed()
trading, tradeItems = "party2", { W, W }
FIRE("TRADE_SHOW"); FIRE("TRADE_PLAYER_ITEM_CHANGED", 1); FIRE("TRADE_ACCEPT_UPDATE", 0, 1)
tradeItems = {}; FIRE("TRADE_PLAYER_ITEM_CHANGED", 1)
FIRE("UI_INFO_MESSAGE", 0, ERR_TRADE_COMPLETE or "Trade complete."); FIRE("TRADE_CLOSED")
check(NS.Served(priest) ~= nil, "one accept announced, then complete: the priest is served")

-- no "Trade complete." line at all: the water leaving your bags after the window closes counts
local bag = {}
local realSlots, realInfo = C_Container.GetContainerNumSlots, C_Container.GetContainerItemInfo
C_Container.GetContainerNumSlots = function(b) return b == 0 and 4 or 0 end
C_Container.GetContainerItemInfo = function(b, s) if b == 0 and bag[s] then return { itemID = W, stackCount = 20 } end end
local function runTimers() local t = STUB_TIMERS or {}; STUB_TIMERS = {}; for _, fn in ipairs(t) do fn() end end
local function silentTrade(gone)
  NS.ClearServed(); STUB_TIMERS = {}
  bag, tradeItems = { true, true, true, true }, { W, W }
  FIRE("TRADE_SHOW"); FIRE("TRADE_ACCEPT_UPDATE", 1, 0)
  if gone then bag = { true, true } end
  FIRE("TRADE_CLOSED"); runTimers()
end
silentTrade(false)
check(NS.Served(priest) == nil, "cancelled (the water still in your bags): not served")
silentTrade(true)
check(NS.Served(priest) ~= nil, "no completion line, but the water left your bags: served")
C_Container.GetContainerNumSlots, C_Container.GetContainerItemInfo = realSlots, realInfo

-- /wbr served lists them; after 90 minutes they count again; /wbr served clear forgets at once
CALL("/wbr served", SlashCmdList.WATERBOYREIMAGINED, "served")
NOW = NOW + 91 * 60
check(NS.Served(priest) == nil and statusLine():find("(2 players' trade settings added)", 1, true) ~= nil,
  "after 90 minutes the priest counts again")
NOW = NOW - 91 * 60
NS.MarkServed(priest)
CALL("/wbr served clear", SlashCmdList.WATERBOYREIMAGINED, "served clear")
check(NS.Served(priest) == nil and WaterboyReimaginedDB.served == nil, "/wbr served clear forgets everyone")
