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
local realEnabled = real.enabled
real.chatLog = "basic"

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
check(#real.ledger.entries == 1 and Count(NS.Profile(NS.BaseKey()).players) == realPlayers, "the real ledger and players are untouched")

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
