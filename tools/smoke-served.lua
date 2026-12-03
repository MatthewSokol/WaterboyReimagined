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

-- /wbr served lists them; after 90 minutes they count again; /wbr served clear forgets at once
CALL("/wbr served", SlashCmdList.WATERBOYREIMAGINED, "served")
NOW = NOW + 91 * 60
check(NS.Served(priest) == nil and statusLine():find("(2 players' trade settings added)", 1, true) ~= nil,
  "after 90 minutes the priest counts again")
NOW = NOW - 91 * 60
NS.MarkServed(priest)
CALL("/wbr served clear", SlashCmdList.WATERBOYREIMAGINED, "served clear")
check(NS.Served(priest) == nil and WaterboyReimaginedDB.served == nil, "/wbr served clear forgets everyone")
