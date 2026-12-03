-- The ledger (Ledger.lua, LedgerTab.lua): trades, tips (water, port, other), the group goal moving, summaries.
FIRE("ADDON_LOADED", "WaterboyReimagined")
FIRE("PLAYER_LOGIN")
FIRE("PLAYER_ENTERING_WORLD", true, false)
FIRE("SPELLS_CHANGED")
local function check(ok, label) print((ok and "ok " or "ERROR: ") .. label) end
local W = NS.Resolve("water1")
local NOW = 2000000000
time = function(t) if type(t) == "table" then return NOW - 3600 end return NOW end
FIRE("PLAYER_ENTERING_WORLD", true, false) -- the session starts at NOW

local said, realPrint = {}, print
print = function(...) local s = table.concat({ ... }, " "); said[#said + 1] = s; realPrint(...) end
local function saidLike(p) for _, s in ipairs(said) do if s:find(p, 1, true) then return true end end end
CALL("/wbr log basic", SlashCmdList.WATERBOYREIMAGINED, "log basic")

-- a party: a priest joins; + group's trades is on for party by default
IsInGroup = function() return true end
local members = 0
GetNumSubgroupMembers = function() return members end
local CLASS = { party1 = { "Priest", "PRIEST" }, party2 = { "Warrior", "WARRIOR" } }
local realClass, realName = UnitClass, UnitName
local trading = "party1"
UnitClass = function(u)
  if u == "NPC" then u = trading end
  if CLASS[u] then return CLASS[u][1], CLASS[u][2] end
  return realClass(u)
end
UnitName = function(u)
  if u == "NPC" then u = trading end
  if u == "party1" then return "Elisande", "Moonwell" end
  if u == "party2" then return "Brannor", "Ironhide" end
  if u == "stranger" then return "Someone", "Else" end
  return realName(u)
end
local priest, warrior = NS.UnitFullName("party1"), NS.UnitFullName("party2")
members = 1; FIRE("GROUP_ROSTER_UPDATE")
members = 2; FIRE("GROUP_ROSTER_UPDATE")
local e = NS.LedgerEntries()
check(#e == 2 and e[1].k == "goal" and e[1].who == priest and e[1].why == "joined" and e[1].water > 0,
  "the priest joining raises the goal")
check(e[2].who == warrior and e[2].food > 0, "the warrior joining raises the goal")
check(saidLike("Group goal +"), "chat says the goal went up (basic)")

-- a trade gives the priest water and gets a tip: served (goal down), a water tip
local tradeItems = { W, W }
GetTradePlayerItemLink = function(i) return tradeItems[i] and ("|Hitem:" .. tradeItems[i] .. "::|h[x]|h") or nil end
GetTradePlayerItemInfo = function(i) if tradeItems[i] then return "x", 0, 20 end end
local tip = 12000
GetTargetTradeMoney = function() return tip end
local function trade()
  FIRE("TRADE_SHOW"); FIRE("TRADE_ACCEPT_UPDATE", 1, 1)
  FIRE("UI_INFO_MESSAGE", 0, ERR_TRADE_COMPLETE or "Trade complete."); FIRE("TRADE_CLOSED")
end
trade()
e = NS.LedgerEntries()
check(e[3].k == "goal" and e[3].who == priest and e[3].why == "served" and e[3].water < 0, "serving the priest lowers the goal")
check(e[4].k == "trade" and e[4].water == 40 and e[4].money == 12000 and e[4].tip == "water", "the trade: 40 water, a 1g 20s water tip")
check(NS.MoneyText(12000) == "1g 20s" and NS.MoneyText(5) == "5c" and NS.MoneyText(0) == "0c", "money text")

-- a stranger tips with nothing conjured given, then you cast a portal within 2 minutes: a port tip
trading, tradeItems, tip = "stranger", {}, 5000
trade()
check(NS.LedgerEntries()[5].tip == "other", "a tip with nothing given starts as other")
NOW = NOW + 60
FIRE("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 11417) -- Portal: Orgrimmar
check(NS.LedgerEntries()[5].tip == "port", "a portal cast a minute later makes it a port tip")
NOW = NOW + 120
trade()
check(NS.LedgerEntries()[6].tip == "port", "a tip within 10 minutes after a portal is a port tip")
NOW = NOW + 900
trade()
check(NS.LedgerEntries()[7].tip == "other", "a tip long after any portal stays other")

-- the warrior leaves: the goal goes down
trading = "party1"
members = 1 -- party2 (the warrior) is gone; the priest is still here, but served
FIRE("GROUP_ROSTER_UPDATE")
local last = NS.LedgerEntries()[#NS.LedgerEntries()]
check(last.k == "goal" and last.why == "left" and last.food < 0, "the warrior leaving lowers the goal")

-- summaries: this session, today, 7 days
local s = NS.LedgerSince(NS.LedgerPeriods()[1][2])
check(s.trades == 1 and s.water == 40 and s.tips.water == 12000 and s.tips.port == 10000 and s.tips.other == 5000,
  string.format("session: 1 trade, 40 water, tips water %d port %d other %d", s.tips.water, s.tips.port, s.tips.other))
local old = NS.LedgerSince(NOW + 10)
check(old.trades == 0 and old.tips.water == 0, "nothing after now")
CALL("/wbr ledger", SlashCmdList.WATERBOYREIMAGINED, "ledger")
check(saidLike("This session: 1 trade, 40 water and 0 food given"), "/wbr ledger prints the session line")

-- the Ledger tab
CALL("open the Ledger tab", NS.OpenLedger)
local page = WaterboyReimaginedConfig.ledger
check(page and page:IsShown(), "the Ledger tab shows")
local n = #NS.LedgerEntries()
local function rowText(r) local t = {}; for c = 1, 5 do t[#t + 1] = tostring(page.rows[r][c]:GetText()) end; return table.concat(t, " | ") end
local rows = {}
for r = 1, 14 do rows[#rows + 1] = rowText(r) end
check(n <= 14 and rows[n]:find("Goal:", 1, true) ~= nil, "oldest at the top, newest at the bottom: the last row is the warrior leaving")
check(rows[4]:find("| 40 |", 1, true) ~= nil and rows[4]:find("1g 20s water", 1, true) ~= nil,
  "a line item for the trade: 40 water, tip 1g 20s water (" .. rows[4] .. ")")
check(page.totals[1].label:GetText() == "This session" and page.totals[1][4]:GetText() == "1g"
  and page.totals[3].label:GetText() == "Last 7 days", "the totals under the rows: session port tips 1g")
print = realPrint
