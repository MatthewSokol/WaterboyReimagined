-- The ledger (Ledger.lua, LedgerTab.lua): trades (who got what, the tip, where they stood), tips (water, port,
-- other), the group goal moving (chat only), the filters, the by-person view and the summaries.
FIRE("ADDON_LOADED", "WaterboyReimagined")
FIRE("PLAYER_LOGIN")
FIRE("PLAYER_ENTERING_WORLD", true, false)
FIRE("SPELLS_CHANGED")
local function check(ok, label) print((ok and "ok " or "ERROR: ") .. label) end
local W = NS.Resolve("water1")
local NOW = 2000000000
time = function(t) if type(t) == "table" then return NOW - 3600 end return NOW end
-- an earlier build's goal row in the saved ledger: dropped at login
WaterboyReimaginedDB.ledger.entries = { { k = "goal", who = "x", water = 1, food = 0, why = "joined", t = NOW - 60 } }
FIRE("PLAYER_ENTERING_WORLD", true, false) -- the session starts at NOW
check(#NS.LedgerEntries() == 0, "old group goal rows are dropped from the ledger")

local said, realPrint = {}, print
print = function(...) local s = table.concat({ ... }, " "); said[#said + 1] = s; realPrint(...) end
local function saidLike(p) for _, s in ipairs(said) do if s:find(p, 1, true) then return true end end end
CALL("/wbr log basic", SlashCmdList.WATERBOYREIMAGINED, "log basic")

-- a party: a priest and a warrior join; + group's trades is on for party by default
IsInGroup = function() return true end
local members = 0
GetNumSubgroupMembers = function() return members end
GetNumGroupMembers = function() return members + 1 end
local CLASS = { party1 = { "Priest", "PRIEST" }, party2 = { "Warrior", "WARRIOR" }, party3 = { "Rogue", "ROGUE" } }
local NAMES = { party1 = { "Elisande", "Moonwell" }, party2 = { "Brannor", "Ironhide" }, party3 = { "Vex", "Shade" },
  stranger = { "Someone", "Else" }, guildie = { "Tamsin", "Oak" }, pal = { "Corin", "Vale" }, bnet = { "Ilse", "Fen" } }
local realClass, realName, realIsUnit = UnitClass, UnitName, UnitIsUnit
local trading = "party1"
UnitClass = function(u)
  if u == "NPC" then u = trading end
  if CLASS[u] then return CLASS[u][1], CLASS[u][2] end
  return realClass(u)
end
UnitName = function(u)
  if u == "NPC" then u = trading end
  if NAMES[u] then return NAMES[u][1], NAMES[u][2] end
  return realName(u)
end
UnitIsUnit = function(a, b)
  if b == "NPC" then return a == trading end
  return realIsUnit(a, b)
end
UnitGUID = function(u) if u == "NPC" then u = trading end return "Player-" .. u end
UnitIsInMyGuild = function(u) return u == "NPC" and trading == "guildie" end
C_FriendList = { IsFriend = function(guid) return guid == "Player-pal" end }
BNGetNumFriends = function() return 1 end
C_BattleNet = { GetFriendNumGameAccounts = function() return 1 end,
  GetFriendGameAccountInfo = function() return { characterName = "Ilse" } end }
local priest = NS.UnitFullName("party1")
members = 1; FIRE("GROUP_ROSTER_UPDATE")
members = 2; FIRE("GROUP_ROSTER_UPDATE")
check(#NS.LedgerEntries() == 0, "people joining the group adds nothing to the ledger")
check(saidLike("Group goal +"), "chat says the goal went up (basic)")

-- trades: the tip, and where they stood
local tradeItems = { W, W }
GetTradePlayerItemLink = function(i) return tradeItems[i] and ("|Hitem:" .. tradeItems[i] .. "::|h[x]|h") or nil end
GetTradePlayerItemInfo = function(i) if tradeItems[i] then return "x", 0, 20 end end
local tip = 12000
GetTargetTradeMoney = function() return tip end
local function trade()
  FIRE("TRADE_SHOW"); FIRE("TRADE_ACCEPT_UPDATE", 0, 1)
  FIRE("UI_INFO_MESSAGE", 0, ERR_TRADE_COMPLETE or "Trade complete."); FIRE("TRADE_CLOSED")
end
local function last() local e = NS.LedgerEntries(); return e[#e] end
trade() -- the priest, in a group of 3: too small for a dungeon group
check(#NS.LedgerEntries() == 1 and last().who == priest and last().water == 40 and last().money == 12000
  and last().tip == "water" and last().cat == "other", "a trade: 40 water, a 1g 20s water tip, a group of 3 is other")
check(saidLike("Group goal -"), "serving the priest: chat says the goal went down")
members = 3; tip = 0; trading = "party3"; FIRE("GROUP_ROSTER_UPDATE")
trade()
check(last().cat == "party" and last().money == 0 and last().tip == nil, "a group of 4: party, no tip")
IsInRaid = function() return true end
GetNumGroupMembers = function() return 12 end
local realUnitExists = UnitExists
trading = "raid3"; NAMES.raid3 = { "Raidy", "Mc" }; CLASS.raid3 = { "Mage", "MAGE" }
trade()
check(last().cat == "raid", "a raid member: raid")
IsInRaid = function() return false end; IsInGroup = function() return false end
for _, c in ipairs({ { "bnet", "bnet" }, { "pal", "friend" }, { "guildie", "guild" }, { "stranger", "other" } }) do
  trading = c[1]; tip = 500
  trade()
  check(last().cat == c[2], c[1] .. " is " .. c[2])
end

-- a stranger tips with nothing conjured given, then you cast a portal within 2 minutes: a port tip
trading, tradeItems, tip = "stranger", {}, 5000
trade()
check(last().tip == "other", "a tip with nothing given starts as other")
NOW = NOW + 60
FIRE("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 11417) -- Portal: Orgrimmar
check(last().tip == "port", "a portal cast a minute later makes it a port tip")
NOW = NOW + 120
trade()
check(last().tip == "port", "a tip within 10 minutes after a portal is a port tip")
NOW = NOW + 900
trade()
check(last().tip == "other", "a tip long after any portal stays other")

-- filters, people and summaries
local guild = NS.LedgerEntries("guild")
check(#guild == 1 and guild[1].who == NS.UnitFullName("guildie"), "the guild filter: just the guildie")
local s = NS.LedgerSince(NS.LedgerPeriods()[1][2])
check(s.trades == 7 and s.water == 280 and s.tips.water == 12000 + 4 * 500 and s.tips.port == 10000
  and s.tips.other == 5000, string.format("session: %d trades, %d water, tips water %d port %d other %d", s.trades,
  s.water, s.tips.water, s.tips.port, s.tips.other))
check(NS.LedgerSince(NS.LedgerPeriods()[1][2], "party").water == 40, "the session total for party only")
local people = NS.LedgerPeople()
check(people[1].who == NS.UnitFullName("stranger") and people[1].money == 15500, "by person: the best tipper first")
check(people[#people].money == 0 and people[#people].trades == 1, "by person: the leech last")
check(NS.MoneyText(12000) == "1g 20s" and NS.MoneyText(5) == "5c" and NS.MoneyText(0) == "0c", "money text")
CALL("/wbr ledger", SlashCmdList.WATERBOYREIMAGINED, "ledger")
check(saidLike("This session: 7 trades, 280 water and 0 food given"), "/wbr ledger prints the session line")

-- the Ledger tab
CALL("open the Ledger tab", NS.OpenLedger)
local page = WaterboyReimaginedConfig.ledger
check(page and page:IsShown(), "the Ledger tab shows")
local function rowText(r) local t = {}; for c = 1, 6 do t[#t + 1] = tostring(page.rows[r][c]:GetText()) end; return table.concat(t, " | ") end
local n = #NS.LedgerEntries()
check(rowText(1):find("1g 20s water", 1, true) ~= nil and rowText(2):find("no tip", 1, true) ~= nil,
  "trades: the priest's tip, then the group member's no tip (" .. rowText(2) .. ")")
check(rowText(n):find("Others", 1, true) ~= nil, "newest at the bottom, with where they stood")
local function click(b) b:GetScript("OnClick")(b) end
click(page.filters[6]) -- Guild (after All, Group, Raid, Real ID, Friend)
check(rowText(1):find("Guild", 1, true) ~= nil and rowText(2) == " |  |  |  |  | " and
  page.totalsTitle:GetText() == "Totals: Guild", "the Guild filter: one row, guild totals")
click(page.filters[1]); click(page.viewButton)
check(page.headers[1]:GetText() == "Trades" and rowText(1):find("1g 55s", 1, true) ~= nil
  and rowText(#NS.LedgerPeople()):find("none", 1, true) ~= nil, "by person: best tipper on top, a none at the bottom")
print = realPrint
