-- The demo tour (Demo.lua) and the Welcome / What's new popup (WhatsNew.lua): every step runs, nothing real is
-- traded, conjured, deleted or saved, and the popup shows once per version.
FIRE("ADDON_LOADED", "WaterboyReimagined")
FIRE("PLAYER_LOGIN")
FIRE("SPELLS_CHANGED")
FIRE("PLAYER_ENTERING_WORLD")
local function check(ok, label) print((ok and "ok " or "ERROR: ") .. label) end
local function Count(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end

local real = WaterboyReimaginedDB
real.ledger = { session = 1, entries = { { k = "trade", who = "x", class = "MAGE", cat = "other", water = 20, food = 0, money = 0, t = 1 } } }
local realPlayers = Count(NS.Profile(NS.BaseKey()).players)
local stubUnitName = UnitName
UnitName = function(u, ...) if u == "player" then return "Realme", "Realsur" end return stubUnitName(u, ...) end
local realEnabled = real.enabled
local realMe = NS.CharInfo(NS.CharKey())
real.chatLog = "basic"
-- real names that must never show in the tour: an alt, its profile, a friend's player setting
real.mages["Realalt Surname-Realrealm"] = { name = "Realalt Surname", where = "PvP Horde", level = 50 }
real.profiles["Realalt Surname-Realrealm"] = { classes = {}, players = {} }
NS.Profile("default").players["realfriend"] = { slots = { "water1" } }
local function Leaks()
  local names = {}
  local me = NS.CharInfo(NS.CharKey())
  if me ~= "Aldren Brightwater" then names[#names + 1] = "this character: " .. tostring(me) end
  for _, key in ipairs(NS.KnownMages()) do
    local n = NS.CharInfo(key)
    if tostring(n):find("Real", 1, true) or tostring(key):find("Real", 1, true) then names[#names + 1] = key end
  end
  for _, prof in pairs(NS.DB().profiles) do
    for k in pairs(prof.players or {}) do if k:find("real", 1, true) then names[#names + 1] = "player " .. k end end
  end
  return names
end

-- action counters: none of these may happen during the tour
local made, deleted, clicked = 0, 0, 0
local realCreate, realDelete, realClick = CreateMacro, DeleteCursorItem, ClickTradeButton
CreateMacro = function(...) made = made + 1; return realCreate(...) end
DeleteCursorItem = function() deleted = deleted + 1 end
ClickTradeButton = function() clicked = clicked + 1 end

CALL("demo", SlashCmdList.WATERBOYREIMAGINED, "demo")
check(NS.demo ~= nil and NS.demo.step == 1, "/wbr demo starts the tour at step 1")
check(WaterboyReimaginedDB ~= real and NS.DB() ~= real, "the tour works on a copy of the saved settings")
check(#NS.DB().ledger.entries >= 5, "the copy has made-up ledger rows")
local leaks = Leaks()
check(#leaks == 0, "no real character or player names in the tour (" .. table.concat(leaks, ", ") .. ")")
check(#NS.KnownMages() == 3, "the tour lists 3 made-up mages")
local panel = WaterboyReimaginedTourPanel
check(panel and panel:IsShown(), "the tour panel shows")

for i = 2, #NS.DEMO_STEPS do
  local nxt = panel.next
  CALL("next " .. i, nxt:GetScript("OnClick"), nxt)
  check(NS.demo and NS.demo.step == i, "step " .. i .. " (" .. NS.DEMO_STEPS[i].key .. ")")
  if NS.DEMO_STEPS[i].key == "limits" or NS.DEMO_STEPS[i].key == "ledger" then
    local c = WaterboyReimaginedConfig
    check(c and c:IsShown() and rawget(c, "wbrDemoMark") and c.wbrDemoMark:IsShown(), "  the config window shows with its DEMO marker")
  end
  if NS.DEMO_STEPS[i].key == "fill" then
    local p = WaterboyReimaginedTradePopup
    check(p and p:IsShown() and rawget(p, "wbrDemoMark") and p.wbrDemoMark:IsShown(), "  the trade panel shows Sample Warrior, marked DEMO")
    CALL("Add to trade", p.add:GetScript("OnClick"), p.add)
  end
end

-- every action is refused
CALL("macro", SlashCmdList.WATERBOYREIMAGINED, "macro")
CALL("trim", SlashCmdList.WATERBOYREIMAGINED, "trim")
CALL("trim macro", SlashCmdList.WATERBOYREIMAGINED, "trim macro")
check(made == 0 and deleted == 0 and clicked == 0, "nothing was traded, deleted or made during the tour")
check(NS.demo.refused >= 3, "the guard refused " .. NS.demo.refused .. " actions")
-- a setting changed in the tour isn't kept
NS.DB().enabled = false
NS.DB().chatLog = "off"

CALL("back", panel.back:GetScript("OnClick"), panel.back)
check(NS.demo.step == #NS.DEMO_STEPS - 1, "Back goes one step back")
CALL("next", panel.next:GetScript("OnClick"), panel.next)
CALL("done", panel.next:GetScript("OnClick"), panel.next)
check(NS.demo == nil and not panel:IsShown(), "Done on the last step ends the tour")
check(WaterboyReimaginedDB == real and NS.DB() == real, "the real settings are back")
check(real.enabled == realEnabled and real.chatLog == "basic", "settings changed in the tour aren't kept")
check(real.mages["Realalt Surname-Realrealm"] and real.profiles["Realalt Surname-Realrealm"] and NS.Profile("default").players["realfriend"],
  "the real mages, profiles and players are back after the tour")
check(NS.CharInfo(NS.CharKey()) == realMe, "this character goes by its real name again")
check(#real.ledger.entries == 1 and Count(NS.Profile(NS.BaseKey()).players) == realPlayers + 1, "the real ledger and players are untouched")

-- ending ways: a real trade, combat, logout
CALL("demo ledger", SlashCmdList.WATERBOYREIMAGINED, "demo ledger")
check(NS.demo and NS.DEMO_STEPS[NS.demo.step].key == "ledger", "/wbr demo ledger jumps to a step")
FIRE("TRADE_SHOW")
check(NS.demo == nil and WaterboyReimaginedDB == real, "a real trade ends the tour first")
FIRE("TRADE_CLOSED")
CALL("demo", SlashCmdList.WATERBOYREIMAGINED, "demo")
FIRE("PLAYER_REGEN_DISABLED")
check(NS.demo == nil and WaterboyReimaginedDB == real, "combat ends the tour")
CALL("demo", SlashCmdList.WATERBOYREIMAGINED, "demo")
FIRE("PLAYER_LOGOUT")
check(WaterboyReimaginedDB == real, "logging out saves the real settings, not the tour's")
CALL("demo off", SlashCmdList.WATERBOYREIMAGINED, "demo off")
STUB_COMBAT = true
CALL("demo in combat", SlashCmdList.WATERBOYREIMAGINED, "demo")
check(NS.demo == nil, "the tour won't start in combat")
STUB_COMBAT = false
CALL("demo nope", SlashCmdList.WATERBOYREIMAGINED, "demo nope")
check(NS.demo == nil, "an unknown step name doesn't start it")
CreateMacro, DeleteCursorItem, ClickTradeButton = realCreate, realDelete, realClick

-- What's new
local version = "1.3.0"
C_AddOns = C_AddOns or {}
C_AddOns.GetAddOnMetadata = function(_, field) if field == "Version" then return version end end
check(#NS.WhatsNewProblems() == 0, "the What's new table is in order")
local pop = function() return WaterboyReimaginedWhatsNew end
NS.freshInstall = false
real.lastSeenVersion = nil -- an install from before the popups: counts as having seen 1.2.0
NS.WhatsNewDecide()
check(pop() and pop():IsShown() and pop().title:GetText():find("what's new", 1, true), "upgrading to 1.3.0 shows What's new")
check(pop().text:GetText():find("1.3.0", 1, true) and not pop().text:GetText():find("1.2.0", 1, true), "  with 1.3.0's highlights only")
CALL("close", pop().close:GetScript("OnClick"), pop().close)
CALL("hide", pop():GetScript("OnHide"), pop())
check(real.lastSeenVersion == "1.3.0", "closing it remembers 1.3.0")
pop():Hide()
NS.WhatsNewDecide()
check(not pop():IsShown(), "it doesn't show again for the same version")
real.lastSeenVersion = "1.1.0"
NS.WhatsNewDecide()
check(pop():IsShown() and pop().text:GetText():find("1.2.0", 1, true), "from 1.1.0 it shows 1.3.0 and 1.2.0")
CALL("tour", pop().tour:GetScript("OnClick"), pop().tour)
check(NS.demo ~= nil and NS.demo.step == 1, "Take the tour starts the full tour")
CALL("demo off", SlashCmdList.WATERBOYREIMAGINED, "demo off")
NS.freshInstall = true
real.lastSeenVersion = nil
NS.WhatsNewDecide()
check(pop():IsShown() and pop().title:GetText():find("Welcome", 1, true) and real.lastSeenVersion == "1.3.0", "a fresh install gets the Welcome")
version = "v1.3.0-4-gabc1234"
NS.freshInstall = false
real.lastSeenVersion = "1.3.0"
pop():Hide()
NS.WhatsNewDecide()
check(not pop():IsShown(), "a dev build of the same X.Y.Z doesn't pop up")
CALL("whatsnew", SlashCmdList.WATERBOYREIMAGINED, "whatsnew")
check(pop():IsShown(), "/wbr whatsnew shows it again")
check(pop().sub:GetText():find("1.3.0", 1, true), "a test build's title says the version its notes are for (" .. tostring(pop().sub:GetText()) .. ")")
version = "v1.2.0-13-g04cce46"
CALL("whatsnew", SlashCmdList.WATERBOYREIMAGINED, "whatsnew")
check(pop().sub:GetText():find("1.3.0", 1, true) and not pop().sub:GetText():find("1.2.0", 1, true),
  "a 1.2.0 test build showing 1.3.0's notes says 1.3.0 (" .. tostring(pop().sub:GetText()) .. ")")
-- screenshot mode hides the DEMO marker and the tour panel; next still steps
CALL("demo limits", SlashCmdList.WATERBOYREIMAGINED, "demo limits")
CALL("demo shots", SlashCmdList.WATERBOYREIMAGINED, "demo shots")
check(WaterboyReimaginedTourPanel:IsShown() and not WaterboyReimaginedConfig.wbrDemoMark:IsShown() and not (rawget(WaterboyReimaginedConfig.general, "versionLabel") and WaterboyReimaginedConfig.general.versionLabel:IsShown()), "/wbr demo shots hides the marker and the version line, keeps the tour panel")
CALL("demo shots clean", SlashCmdList.WATERBOYREIMAGINED, "demo shots clean")
check(not WaterboyReimaginedTourPanel:IsShown() and not WaterboyReimaginedConfig.wbrDemoMark:IsShown(), "/wbr demo shots clean hides the marker and the tour panel")
CALL("demo next", SlashCmdList.WATERBOYREIMAGINED, "demo next")
check(NS.demo.step == 4 and not WaterboyReimaginedTourPanel:IsShown(), "  /wbr demo next still steps, panel still hidden")
CALL("demo off", SlashCmdList.WATERBOYREIMAGINED, "demo off")

-- tooltips in the tour are built by hand: never from an item, which other addons add the player's data to
local links = 0
rawset(GameTooltip, "SetHyperlink", function() links = links + 1 end)
CALL("demo fill", SlashCmdList.WATERBOYREIMAGINED, "demo fill")
local slot = WaterboyReimaginedTradePopup.slots[1]
CALL("hover a slot", slot:GetScript("OnEnter"), slot)
check(links == 0 and STUB_TT and #STUB_TT > 0, "a trade panel slot's tooltip in the tour is built by hand")
check(NS.DemoBlocked("x", true), "  (the tour is running)")
CALL("demo off", SlashCmdList.WATERBOYREIMAGINED, "demo off")
CALL("hover after", slot:GetScript("OnEnter"), slot)
-- the popup hid with the tour; hovering after uses the real item tooltip again
check(links == 1, "after the tour, item tooltips are the game's own again")

-- scenarios outside the tour, for the Max level screenshots
for _, key in ipairs({ "trades-default", "loadouts-default" }) do
  CALL("demo " .. key, SlashCmdList.WATERBOYREIMAGINED, "demo " .. key)
  check(NS.demo and NS.demo.extra and NS.demo.extra.key == key and WaterboyReimaginedConfig:IsShown(), "/wbr demo " .. key .. " stages its scenario")
  CALL("next", WaterboyReimaginedTourPanel.next:GetScript("OnClick"), WaterboyReimaginedTourPanel.next)
  check(NS.demo and not NS.demo.extra and NS.demo.step == 1, "  Next from it goes to the tour's first step")
  CALL("demo off", SlashCmdList.WATERBOYREIMAGINED, "demo off")
end

-- the Trades step shows Sample Priest on the profile it opens (this character's base, e.g. Levelling)
CALL("demo settings", SlashCmdList.WATERBOYREIMAGINED, "demo settings")
local want, src = NS.Want("Sample Priest", "PRIEST")
check(src:find("player Sample Priest", 1, true) and #want.slots == 4, "Sample Priest has a player setting in the tour (" .. src .. ")")
check(NS.Profile("default").players["sample priest"] and NS.Profile(NS.BaseKey()).players["sample priest"], "  on Max level and on this character's base profile")
CALL("demo off", SlashCmdList.WATERBOYREIMAGINED, "demo off")
check(not NS.Profile("default").players["sample priest"], "  and gone after the tour")
