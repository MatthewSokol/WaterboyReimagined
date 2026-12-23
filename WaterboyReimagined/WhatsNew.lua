-- Welcome and What's new: one small popup the first time Waterboy loads after a fresh install (Welcome) or an
-- upgrade with highlights since the version you last saw (What's new). Both offer the tour (Demo.lua).
-- lastSeenVersion (WaterboyReimaginedDB, account-wide) is written when the popup closes, or straight away when
-- there's nothing to show. Dev builds compare their X.Y.Z part only. /wbr whatsnew shows it again.
local ADDON_NAME, ns = ...

-- Newest first. A version's lines come from its changelog's ### Added / ### Changed bold leads, added when its
-- candidate is made; a fix-only patch adds none. At most three per version, each under 90 characters.
ns.WhatsNew = {
    { v = "1.3.0",
        "Tour: /wbr demo shows every feature with made-up players, trades and tips.",
        "Auto-trade limits: only party and raid members, 1 automatic trade per player.",
        "This window: what's new after each update; /wbr whatsnew shows it again." },
    { v = "1.2.0",
        "Ledger tab: who got your water and food, and their tips, by group, guild or friend.",
        "Trim extras: one press deletes a part stack of water or food beyond your loadout.",
        "Served players drop out of group loadouts for 90 minutes." },
    { v = "1.1.0",
        "Profiles: Max level, Levelling, or your own, per character.",
        "Mana gems in loadouts, and an Order dropdown for what the macro conjures next.",
        "Test a trade, and keybindings for Conjure next and each Conjure now button." },
}

-- Installs from before these popups have no lastSeenVersion: they count as having seen this one.
local BEFORE_POPUPS = "1.2.0"
local MAX_LINES = 8

local function Parts(v)
    local a, b, c = tostring(v or ""):match("(%d+)%.(%d+)%.(%d+)")
    if a then return tonumber(a), tonumber(b), tonumber(c) end
end

-- 1 if a is newer than b, -1 if older, 0 if the same (or either can't be read).
function ns.CompareVersions(a, b)
    local a1, a2, a3 = Parts(a)
    local b1, b2, b3 = Parts(b)
    if not (a1 and b1) then return 0 end
    if a1 ~= b1 then return a1 > b1 and 1 or -1 end
    if a2 ~= b2 then return a2 > b2 and 1 or -1 end
    if a3 ~= b3 then return a3 > b3 and 1 or -1 end
    return 0
end

-- The running build's X.Y.Z ("1.2.0" from "v1.2.0" or "candidate/v1.2.0-3-gabc1234"), or nil.
function ns.RunningVersion()
    local Get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local a, b, c = Parts(Get and Get(ADDON_NAME, "Version"))
    return a and (a .. "." .. b .. "." .. c) or nil
end

-- Highlight lines of every version after `since` up to `upto` (nil: no limit), newest first, as display lines.
function ns.WhatsNewLines(since, upto)
    local out, more = {}, false
    for _, e in ipairs(ns.WhatsNew) do
        if (not since or ns.CompareVersions(e.v, since) > 0) and (not upto or ns.CompareVersions(e.v, upto) <= 0) then
            if #out + 1 + math.min(#e, 3) > MAX_LINES then more = true break end
            out[#out + 1] = "|cffffd200" .. e.v .. "|r"
            for i = 1, math.min(#e, 3) do out[#out + 1] = "  - " .. e[i] end
        end
    end
    if more then out[#out + 1] = "and more: see the changelog" end
    return out
end

-- The self-test's checks (Mechanic.lua): versions newest first, each X.Y.Z, short lines, and (in a release
-- build) no entry newer than the running version. Returns a list of problems.
function ns.WhatsNewProblems()
    local problems, v = {}, ns.RunningVersion()
    for i, e in ipairs(ns.WhatsNew) do
        if not tostring(e.v):match("^%d+%.%d+%.%d+$") then problems[#problems + 1] = "bad version " .. tostring(e.v) end
        local nxt = ns.WhatsNew[i + 1]
        if nxt and ns.CompareVersions(e.v, nxt.v) <= 0 then problems[#problems + 1] = e.v .. " isn't newer than " .. nxt.v end
        if #e < 1 or #e > 3 then problems[#problems + 1] = e.v .. " has " .. #e .. " lines" end
        for _, l in ipairs(e) do if #l > 90 then problems[#problems + 1] = e.v .. ": a line over 90 characters" end end
    end
    local top = ns.WhatsNew[1]
    if top and v and not ns.IsDevBuild() and ns.CompareVersions(top.v, v) > 0 then
        problems[#problems + 1] = "newest entry " .. top.v .. " is newer than this build (" .. v .. ")"
    end
    return problems
end

-- The version a What's new window's title shows: the running X.Y.Z, or the newest version its lines list when
-- that's newer (a test build of the next version shows the next version's notes).
function ns.WhatsNewTitleVersion(lines)
    local v = ns.RunningVersion()
    for _, l in ipairs(lines or {}) do
        local listed = l:match("^|cffffd200(%d+%.%d+%.%d+)|r$")
        if listed then
            if not v or ns.CompareVersions(listed, v) > 0 then v = listed end
            break
        end
    end
    return v
end

local popup

local function Popup()
    if popup then return popup end
    local f = CreateFrame("Frame", "WaterboyReimaginedWhatsNew", UIParent, "BackdropTemplate")
    f:SetSize(420, 200)
    f:SetPoint("CENTER", 0, 120)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0.04, 0.04, 0.04, 0.97)
    f:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, "WaterboyReimaginedWhatsNew") -- Esc closes it
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetSize(32, 32)
    icon:SetPoint("TOPLEFT", 12, -12)
    icon:SetTexture("Interface\\AddOns\\WaterboyReimagined\\Icon")
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -1)
    f.sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.sub:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -2)
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.text:SetPoint("TOPLEFT", 14, -54)
    f.text:SetWidth(392)
    f.text:SetJustifyH("LEFT")
    f.tour = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.tour:SetSize(120, 22)
    f.tour:SetPoint("BOTTOMLEFT", 12, 12)
    f.tour:SetText("Take the tour")
    f.tour:SetScript("OnClick", function() f:Hide(); if ns.StartDemo then ns.StartDemo() end end)
    f.close = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.close:SetSize(80, 22)
    f.close:SetPoint("BOTTOMRIGHT", -12, 12)
    f.close:SetText("Close")
    f.close:SetScript("OnClick", function() f:Hide() end)
    f:SetScript("OnHide", function()
        local v, db = ns.RunningVersion(), ns.DB()
        -- the tour's copy is never saved: only the real settings remember what was seen
        if v and db and not ns.demo then db.lastSeenVersion = v end
    end)
    f:Hide()
    popup = f
    return f
end

-- kind "welcome" or "whatsnew"; lines for What's new (nil: every version up to this one; a dev build shows
-- the upcoming version's lines too).
function ns.ShowWhatsNew(kind, lines)
    local f = Popup()
    if kind ~= "welcome" then lines = lines or ns.WhatsNewLines(nil, (not ns.IsDevBuild()) and ns.RunningVersion() or nil) end
    local v = kind == "welcome" and ns.RunningVersion() or ns.WhatsNewTitleVersion(lines)
    f.title:SetText(kind == "welcome" and "Welcome to Waterboy Reimagined" or "Waterboy Reimagined: what's new")
    f.sub:SetText(v and ("Version " .. v .. (ns.IsDevBuild() and " (test build)" or "")) or "")
    local body
    if kind == "welcome" then
        body = "On your mage, trades fill themselves with the water and food each class wants, and one macro "
            .. "conjures your stock.\n\nType /wbr or click the minimap button to set it up. /wbr help lists the commands."
    else
        body = table.concat(lines, "\n")
    end
    f.text:SetText(body .. "\n\nNew here? Take the tour: about two minutes, nothing is traded or conjured.")
    f:SetHeight(54 + (f.text:GetStringHeight() or 100) + 46)
    f:Show()
end

-- After login settles, never in combat: Welcome on a fresh install, What's new after an upgrade with highlights.
local function Decide()
    local db, v = ns.DB(), ns.RunningVersion()
    if not (db and v) or ns.demo then return end
    if ns.freshInstall then db.lastSeenVersion = v; return ns.ShowWhatsNew("welcome") end
    local seen = db.lastSeenVersion or BEFORE_POPUPS
    local lines = ns.CompareVersions(v, seen) > 0 and ns.WhatsNewLines(seen, v) or {}
    if #lines > 0 then ns.ShowWhatsNew("whatsnew", lines)
    elseif ns.CompareVersions(v, seen) ~= 0 then db.lastSeenVersion = v end
end
ns.WhatsNewDecide = Decide -- for tests

local ev = CreateFrame("Frame")
ns.RegisterEvents(ev, { "PLAYER_ENTERING_WORLD" })
ev:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        C_Timer.After(4, function()
            if InCombatLockdown() then ns.RegisterEvents(self, { "PLAYER_REGEN_ENABLED" }) else Decide() end
        end)
    elseif event == "PLAYER_REGEN_ENABLED" then
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        Decide()
    end
end)
