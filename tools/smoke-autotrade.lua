-- Auto-trade limits (AutoTrade.lua): only party and raid members, and N automatic trades per player per session.
FIRE("ADDON_LOADED", "WaterboyReimagined")
FIRE("PLAYER_LOGIN")
FIRE("SPELLS_CHANGED")
local function check(ok, label) print((ok and "ok " or "ERROR: ") .. label) end
local NOW = 3000000000
time = function(t) if type(t) == "table" then return NOW - 3600 end return NOW end
FIRE("PLAYER_ENTERING_WORLD", true, false) -- a login: the session starts
local W = NS.Resolve("water1")

check(NS.AutoGroupOnly() and NS.AutoLimitOn() and NS.AutoLimitCount() == 1, "both limits on by default, 1 per player")

-- a party member (party1) and a stranger
local inParty = true
IsInGroup = function() return inParty end
GetNumSubgroupMembers = function() return 1 end
GetNumGroupMembers = function() return 2 end
local trading = "party1"
local realName, realClass, realIsUnit = UnitName, UnitClass, UnitIsUnit
UnitName = function(u)
  if u == "NPC" then u = trading end
  if u == "party1" then return "Elisande", "Moonwell" end
  if u == "stranger" then return "Someone", "Else" end
  return realName(u)
end
UnitClass = function(u) if u == "NPC" or u == "party1" or u == "stranger" then return "Priest", "PRIEST" end return realClass(u) end
UnitIsUnit = function(a, b) if b == "NPC" then return a == trading end return realIsUnit(a, b) end

local popups = 0
local realPopup = NS.ShowTradePopup
NS.ShowTradePopup = function(...) popups = popups + 1; return realPopup(...) end
local function journal(step)
  local n = 0
  for _, e in ipairs(WaterboyReimaginedDB.journal or {}) do if e.step == step then n = n + 1 end end
  return n
end
local tradeItems = {}
GetTradePlayerItemLink = function(i) return tradeItems[i] and ("|Hitem:" .. tradeItems[i] .. "::|h[x]|h") or nil end
GetTradePlayerItemInfo = function(i) if tradeItems[i] then return "x", 0, 20 end end
GetTargetTradeMoney = function() return 0 end
-- open a trade; `complete`: the trade gives them water and completes
local function trade(complete)
  local before = popups
  FIRE("TRADE_SHOW")
  if complete then
    tradeItems = { W }
    FIRE("TRADE_PLAYER_ITEM_CHANGED", 1); FIRE("TRADE_ACCEPT_UPDATE", 1, 0)
    FIRE("UI_INFO_MESSAGE", 0, ERR_TRADE_COMPLETE or "Trade complete.")
    tradeItems = {}
  end
  FIRE("TRADE_CLOSED")
  return popups > before -- true: the panel, not filled
end

local auto0 = journal("trade-auto")
check(not trade(true) and journal("trade-auto") == auto0 + 1, "a party member's first trade is filled automatically")
check(NS.AutoTradeCount(NS.UnitFullName("party1")) == 1, "the completed trade counts 1")
check(trade(false) and journal("trade-held") >= 1, "their second trade shows the trade panel (limit 1)")

NS.SetAutoLimitCount(2)
check(not trade(false), "limit 2: their second trade is filled again")
check(NS.AutoTradeCount(NS.UnitFullName("party1")) == 1, "a trade that never completed doesn't count")
NS.SetAutoLimitOn(false)
trade(true); trade(true)
check(not trade(false), "with the limit off, any number of trades are filled")
NS.SetAutoLimitOn(true); NS.SetAutoLimitCount(1)

FIRE("PLAYER_ENTERING_WORLD", false, true) -- a /reload: same session, the count stays
check(trade(false), "after a /reload the count stays (still held back)")
NOW = NOW + 7200
FIRE("PLAYER_ENTERING_WORLD", true, false) -- a new login
check(not trade(false), "a new login starts the counts over")

trading = "stranger"
check(trade(false), "someone outside your group gets the trade panel")
NS.SetAutoGroupOnly(false)
check(not trade(false), "with party and raid only off, they're filled")
inParty = false
WaterboyReimaginedDB.enabled = false
check(trade(false), "with Fill trades automatically off, everyone gets the panel")
WaterboyReimaginedDB.enabled = true
NS.SetAutoGroupOnly(true)

-- the General tab: the sub-options and the number
CALL("open settings", NS.ToggleConfig)
local tab1 = WaterboyReimaginedConfig.tabs[1]; tab1:GetScript("OnClick")(tab1) -- the General tab
local page = WaterboyReimaginedConfig.general
check(page and #page.subs == 2 and page.limitBox:GetText() == "1", "the General tab shows both sub-options and the limit 1")
WaterboyReimaginedDB.enabled = false
NS.RefreshConfig()
check(WaterboyReimaginedDB.autoGroupOnly == true and WaterboyReimaginedDB.autoLimit == true, "turning Fill off keeps the sub-options' choices")
WaterboyReimaginedDB.enabled = true
NS.ShowTradePopup = realPopup
