-- Waterboy Reimagined: config window (/wbr). Three tabs along the bottom:
--   General  - addon-wide options (fill trades automatically, debug), this character and the known mages
--   Trades   - what each class or player gets in a trade (below)
--   Loadouts - how many stacks to keep in your bags (solo / party / raid) and the macro
-- The profile dropdown (top left) applies to Trades and Loadouts.
--
-- Trades tab:
-- Left: pick a profile (Default, or any mage on this account), then a class or player to edit.
-- Middle: a fake trade window with 6 slots: what that class or player gets.
-- Right: palette of every rank of conjured water and food.
--   Drag from the palette (or a real conjured item from your bags) onto a slot, or click a palette item
--   to add it to the next empty slot. Drag a slot onto another slot to swap, or off the window to remove it.
--   Right-click a slot to remove it.
-- On a mage's profile, anything without an override shows the default's setting dimmed; changing a slot
-- makes that mage's own copy. "Use default" drops the override again.

local ADDON_NAME, ns = ...

local GetIcon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
local SLOT_SIZE = 37
local MAX_PLAYERS = 5

local PAGES = { "general", "trades", "loadouts", "profiles", "ledger" }
local PAGE_NAMES = { general = "General", trades = "Trades", loadouts = "Loadouts", profiles = "Profiles", ledger = "Ledger" }

local frame
-- playerOffset: how far the Players list is scrolled (rows hidden above the first visible one)
local state = { page = "trades", profile = "default", field = "classes", key = "WARRIOR", playerOffset = 0 }
local revealedKey -- the player last scrolled into view, so scrolling by hand doesn't snap back to them
local slotButtons, classButtons, playerButtons = {}, {}, {}
local dragIcon, drag -- drag = { id = itemID, from = slot index or nil }

local function ClassName(class)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class
end

-- Short: "Aldren Brightwater", plus "(you)" for the current character.
local function ProfileLabel(key)
    if ns.IsBaseKey(key) then return ns.ProfileName(key) end
    local label = ns.CharInfo(key)
    if key == ns.CharKey() then label = label .. " (you)" end
    return label
end

-- Long, for lists: "Aldren Brightwater, level 60 - PvP Horde (you)".
local function CharLabel(key)
    if ns.IsBaseKey(key) then return ns.ProfileName(key) end
    local name, where, level = ns.CharInfo(key)
    local label = name
    if level then label = label .. ", level " .. level end
    if where then label = label .. " - " .. where end
    if key == ns.CharKey() then label = label .. " (you)" end
    return label
end

local function ClassColor(class)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

---------------------------------------------------------------------------------------------------
-- Model
---------------------------------------------------------------------------------------------------

-- Returns the entry shown for the current selection and whether it is inherited from the base profile the
-- character being edited builds on (Max level, Levelling or your own).
local function CurrentEntry()
    local p = ns.Profile(state.profile)
    local e = p and p[state.field][state.key]
    if e then return e, false end
    if not ns.IsBaseKey(state.profile) then
        local d = ns.Profile(ns.BaseKey(state.profile))[state.field][state.key]
        if d then return d, true end
    end
    return nil, false
end

-- The entry to change: makes this profile's own copy first if needed.
local function EditableEntry()
    local p = ns.Profile(state.profile, true)
    local e = p[state.field][state.key]
    if not e then
        local shown = CurrentEntry()
        e = shown and ns.CopyEntry(shown) or { slots = {} }
        p[state.field][state.key] = e
    end
    return e
end

local Refresh

local function SetSlot(i, id)
    local slots = EditableEntry().slots
    if i > #slots then i = #slots + 1 end
    if i > ns.TRADE_SLOTS then return end
    slots[i] = id
    Refresh()
end

local function RemoveSlot(i)
    local slots = EditableEntry().slots
    if slots[i] then table.remove(slots, i) end
    Refresh()
end

local function MoveSlot(from, to)
    local slots = EditableEntry().slots
    if to > #slots then
        local id = table.remove(slots, from)
        slots[#slots + 1] = id
    else
        slots[from], slots[to] = slots[to], slots[from]
    end
    Refresh()
end

local function AddToNextSlot(id)
    local shown = CurrentEntry()
    SetSlot(shown and #shown.slots + 1 or 1, id)
end

local function Reset()
    local p = ns.Profile(state.profile)
    if p then p[state.field][state.key] = nil end
    if ns.IsBaseKey(state.profile) and state.field == "classes" then
        p.classes[state.key] = ns.DefaultClassEntry(state.key, ns.ProfileKind(state.profile))
    end
    if state.field == "players" and not CurrentEntry() then
        state.field, state.key = "classes", "WARRIOR"
    end
    Refresh()
end

local function Select(field, key)
    state.field, state.key = field, key
    Refresh()
end

-- Players shown in the list: this profile's, plus its base profile's when editing a character.
local function PlayerList()
    local seen, list = {}, {}
    local function add(p)
        if not p then return end
        for name in pairs(p.players) do
            if not seen[name] then seen[name] = true; list[#list + 1] = name end
        end
    end
    add(ns.Profile(state.profile))
    if not ns.IsBaseKey(state.profile) then add(ns.Profile(ns.BaseKey(state.profile))) end
    table.sort(list)
    return list
end

---------------------------------------------------------------------------------------------------
-- Dragging
---------------------------------------------------------------------------------------------------

-- The mage whose ranks relative slots resolve against: the selected mage, or this character for a base profile.
local function ViewMage()
    return not ns.IsBaseKey(state.profile) and state.profile or nil
end

-- Icon for a slot, as mage `key` would hand it out (nil key: this character). Shared with TradePopup.lua.
function ns.SlotIcon(slot, key)
    return slot and GetIcon(ns.Resolve(slot, key)) or nil
end

-- "Highest water (Conjured Crystal Water)" or "Conjured Sweet Roll (rank 6)", with a warning when the mage
-- doesn't know that rank
function ns.SlotText(slot, key)
    local item = ns.Resolve(slot, key)
    local info = ns.ITEMS[item]
    if ns.ParseRelative(slot) then
        return ns.SlotName(slot) .. " |cff888888(" .. info.name .. ")|r"
    end
    local text = info.name .. " |cff888888(rank " .. info.rank .. ")|r"
    local top = ns.TopRank(info.kind, key)
    if top and top < info.rank then text = text .. " |cffff8800not known: uses rank " .. top .. "|r" end
    return text
end

local function SlotIcon(slot) return ns.SlotIcon(slot, ViewMage()) end
local function SlotText(slot) return ns.SlotText(slot, ViewMage()) end

local function StartDrag(id, from)
    if not id then return end
    drag = { id = id, from = from }
    dragIcon.tex:SetTexture(SlotIcon(id))
    dragIcon:Show()
end

local function StopDrag()
    if not drag then return end
    local d = drag
    drag = nil
    dragIcon:Hide()
    local target
    for i, b in ipairs(slotButtons) do
        if b:IsMouseOver() then target = i end
    end
    if target then
        if d.from then
            if target ~= d.from then MoveSlot(d.from, target) end
        else
            SetSlot(target, d.id)
        end
    elseif d.from and not frame:IsMouseOver() then
        RemoveSlot(d.from)
    end
end

-- a real conjured item on the cursor (picked up from the bags)
local function CursorConjured()
    local kind, id = GetCursorInfo()
    if kind == "item" and ns.ITEMS[id] and ns.ITEMS[id].kind ~= "gem" then return id end -- gems aren't traded
end

---------------------------------------------------------------------------------------------------
-- Widgets
---------------------------------------------------------------------------------------------------

local function ItemTooltip(self, id, ...)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if ns.ParseRelative(id) then
        local item = ns.Resolve(id, ViewMage())
        GameTooltip:SetText(ns.SlotName(id))
        GameTooltip:AddLine("The highest ranks the mage knows, counting down.", 1, 1, 1, true)
        GameTooltip:AddLine("Now: " .. ns.NAMES[item] .. " (rank " .. ns.ITEMS[item].rank .. ")", 1, 1, 1)
    elseif id then
        ns.ItemTooltip(GameTooltip, id)
    end
    for _, line in ipairs({ ... }) do GameTooltip:AddLine(line, 0.6, 0.8, 1) end
    GameTooltip:Show()
end

local function MakeIconButton(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:RegisterForDrag("LeftButton")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    return b
end

local function MakeListButton(parent, width)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 18)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", 6, 0)
    b.text:SetJustifyH("LEFT")
    b.sel = b:CreateTexture(nil, "BACKGROUND")
    b.sel:SetAllPoints()
    b.sel:SetColorTexture(0.3, 0.6, 1, 0.3)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    return b
end

local function Label(parent, text, template)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
    fs:SetText(text)
    return fs
end

---------------------------------------------------------------------------------------------------
-- General tab: addon-wide options and who's who
---------------------------------------------------------------------------------------------------

local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata

-- A dropdown menu of `choices()` = { { value, text, tip }, ... }, checked at `cur()`; picking one calls
-- `set(value)` and refreshes the window. Each choice's tip shows when you hover it in the open menu.
local function ChoiceDropDown(name, parent, width, choices, cur, set)
    local dd = CreateFrame("Frame", name, parent, "UIDropDownMenuTemplate")
    UIDropDownMenu_SetWidth(dd, width)
    UIDropDownMenu_Initialize(dd, function(_, level)
        for _, c in ipairs(choices()) do
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.arg1, info.checked = c.text, c.value, cur() == c.value
            info.tooltipTitle, info.tooltipText, info.tooltipOnButton = c.text, c.tip, true
            info.func = function(_, v) set(v); CloseDropDownMenus(); Refresh() end
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    return dd
end


local MAGES_BOX = 40 -- height of the General tab's mage list (about three mages) before it scrolls

local function BuildGeneralPage()
    local page = CreateFrame("Frame", nil, frame)
    page:SetPoint("TOPLEFT", 6, -26)
    page:SetPoint("BOTTOMRIGHT", -6, 6)
    page:Hide()
    frame.general = page

    Label(page, "General settings", "GameFontNormalLarge"):SetPoint("TOPLEFT", frame.portrait and 36 or 14, -10)

    page.checks = {}
    local function Check(y, text, help, get, set)
        local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        cb:SetSize(24, 24)
        cb:SetPoint("TOPLEFT", 14, y)
        cb.label = Label(cb, text, "GameFontHighlight")
        cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 0)
        local h = Label(page, help, "GameFontDisableSmall")
        h:SetPoint("TOPLEFT", 42, y - 24)
        h:SetWidth(470)
        h:SetJustifyH("LEFT")
        cb.get = get
        cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); Refresh() end)
        page.checks[#page.checks + 1] = cb
    end
    Check(-40, "Fill trades automatically",
        "On a mage, when someone opens a trade, put in their stacks right away. When off, a panel next to "
            .. "the trade window shows what they'd get, with Add to trade.",
        function() return ns.DB().enabled end, function(v) ns.DB().enabled = v end)
    -- its two limits, indented under it (AutoTrade.lua); greyed out while it is off
    page.subs = {}
    local function SubCheck(y, text, tip, get, set)
        local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        cb:SetSize(22, 22)
        cb:SetPoint("TOPLEFT", 38, y)
        cb.label = Label(cb, text, "GameFontHighlightSmall")
        cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 0)
        cb.get = get
        cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); Refresh() end)
        cb:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(text)
            GameTooltip:AddLine(tip, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", GameTooltip_Hide)
        page.checks[#page.checks + 1] = cb
        page.subs[#page.subs + 1] = cb
        return cb
    end
    SubCheck(-92, "Only for party and raid members",
        "Anyone else who opens a trade gets the trade panel (Add to trade) instead of being filled right away.",
        function() return ns.AutoGroupOnly() end, function(v) ns.SetAutoGroupOnly(v) end)
    local limit = SubCheck(-114, "Limit automatic trades per session to",
        "Once you've given a player water or food this many times since you logged in, their next trades show the "
            .. "trade panel instead. A /reload keeps the count; logging in starts it over.",
        function() return ns.AutoLimitOn() end, function(v) ns.SetAutoLimitOn(v) end)
    local box = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    box:SetSize(26, 18)
    box:SetPoint("LEFT", limit.label, "RIGHT", 8, 0)
    box:SetAutoFocus(false)
    box:SetNumeric(true)
    box:SetMaxLetters(2)
    box:SetJustifyH("CENTER")
    box:SetScript("OnTextChanged", function(self, userInput)
        if userInput and tonumber(self:GetText()) then ns.SetAutoLimitCount(self:GetText()) end
    end)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    box:SetScript("OnEditFocusLost", function(self) self:SetText(tostring(ns.AutoLimitCount())) end)
    page.limitBox = box
    Label(page, "per player", "GameFontHighlightSmall"):SetPoint("LEFT", box, "RIGHT", 4, 0)
    -- chat logging: Off, Basic, plus Verbose on dev builds or once chosen (same as /wbr log)
    local LOG_TIPS = {
        off = "Only what you need: warnings, a short trade, a finished loadout and replies to your commands.",
        basic = "Also what each trade got and what the macro casts and makes (Casting, Next, Conjured).",
        verbose = "Also the addon's debugging detail (same as /wbr debug). For developers.",
    }
    local logLabel = Label(page, "Chat logging", "GameFontHighlight")
    logLabel:SetPoint("TOPLEFT", 18, -144)
    page.chatLog = ChoiceDropDown("WaterboyReimaginedChatLogDropDown", page, 90, function()
        local list = {}
        for _, l in ipairs({ "off", "basic", "verbose" }) do
            if l ~= "verbose" or ns.IsDevBuild() or ns.ChatLevel() == "verbose" then
                list[#list + 1] = { value = l, text = l:sub(1, 1):upper() .. l:sub(2), tip = LOG_TIPS[l] }
            end
        end
        return list
    end, function() return ns.ChatLevel() end, function(v) ns.DB().chatLog = v end)
    page.chatLog:SetPoint("LEFT", logLabel, "RIGHT", -8, -2)
    local logHelp = Label(page, "Warnings and replies to your commands always show. Default: Off. Updates keep "
        .. "your choice (/wbr log).", "GameFontDisableSmall")
    logHelp:SetPoint("TOPLEFT", 42, -168)
    logHelp:SetWidth(470)
    logHelp:SetJustifyH("LEFT")
    Check(-186, "Minimap button",
        "Show the Waterboy button around the minimap (same as /wbr minimap). Drag it to move it.",
        function() return ns.MinimapButtonShown() end, function(v) ns.SetMinimapButtonShown(v) end)

    Check(-240, "Trim extras on macro press",
        "Once your loadout is complete, each Waterboy macro press deletes one part stack of water or food beyond "
            .. "it (never a full stack, a mana gem or what Make extra made). The Trim button on the Loadouts tab, its macro and /wbr trim work anyway.",
        function() return ns.TrimOnPress() end, function(v) ns.SetTrimOnPress(v) end)

    Label(page, "This character"):SetPoint("TOPLEFT", 14, -294)
    page.me = Label(page, "", "GameFontHighlightSmall")
    page.me:SetPoint("TOPLEFT", 18, -312)
    page.me:SetWidth(490)
    page.me:SetJustifyH("LEFT")

    -- the account's mages scroll in a fixed box, so a long list never runs into Commands below
    Label(page, "Mages on this account"):SetPoint("TOPLEFT", 14, -336)
    local scroll = CreateFrame("ScrollFrame", "WaterboyReimaginedMagesScroll", page, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 18, -354)
    scroll:SetSize(466, MAGES_BOX)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(466, MAGES_BOX)
    scroll:SetScrollChild(child)
    page.mages = Label(child, "", "GameFontHighlightSmall")
    page.mages:SetPoint("TOPLEFT", 0, 0)
    page.mages:SetWidth(466)
    page.mages:SetJustifyH("LEFT")
    page.mages:SetSpacing(2)
    page.magesScroll, page.magesChild = scroll, child

    Label(page, "Commands"):SetPoint("TOPLEFT", 14, -398)
    local cmds = Label(page, "/wbr or /wb opens this window. /wbr help lists the rest, "
        .. "e.g. /wbr set Grimbold 1 1.", "GameFontHighlightSmall")
    cmds:SetPoint("TOPLEFT", 18, -414)
    cmds:SetWidth(490)
    cmds:SetJustifyH("LEFT")

    local version = GetMeta and GetMeta(ADDON_NAME, "Version")
    -- on the Commands heading's line, right-aligned: clear of the commands text however long the version is
    if version then
        page.versionLabel = Label(page, "Version " .. version, "GameFontDisableSmall")
        page.versionLabel:SetPoint("TOPRIGHT", -14, -400)
    end
end

local function MageLine(key)
    local m = ns.DB().mages[key] or {}
    return string.format("%s: water rank %s, food rank %s", CharLabel(key), tostring(m.water or "?"),
        tostring(m.food or "?"))
end

local function RefreshGeneralPage()
    local page = frame.general
    for _, cb in ipairs(page.checks) do cb:SetChecked(cb.get()) end
    local filling = ns.DB().enabled and true or false
    for _, cb in ipairs(page.subs) do
        cb:SetEnabled(filling)
        cb.label:SetFontObject(filling and "GameFontHighlightSmall" or "GameFontDisableSmall")
    end
    if not page.limitBox:HasFocus() then page.limitBox:SetText(tostring(ns.AutoLimitCount())) end
    page.limitBox:SetEnabled(filling and ns.AutoLimitOn())
    UIDropDownMenu_SetText(page.chatLog, ns.ChatLevel():sub(1, 1):upper() .. ns.ChatLevel():sub(2))
    if ns.IsMage() then
        page.me:SetText(MageLine(ns.CharKey()))
    else
        page.me:SetText(CharLabel(ns.CharKey()) .. " is not a mage: settings you change save, "
            .. "but only mages fill trades and conjure.")
    end
    local lines = {}
    for _, key in ipairs(ns.KnownMages()) do lines[#lines + 1] = MageLine(key) end
    page.mages:SetText(#lines > 0 and table.concat(lines, "\n")
        or "None yet: each mage is added the first time it logs in with the addon.")
    -- the scroll child is as tall as the text; the scroll bar shows only when the list doesn't fit
    local h = tonumber(page.mages:GetStringHeight()) or 0
    page.magesChild:SetHeight(math.max(MAGES_BOX, h + 4))
    local bar = page.magesScroll.ScrollBar
    if type(bar) ~= "table" then bar = _G["WaterboyReimaginedMagesScrollScrollBar"] end
    if type(bar) == "table" then bar:SetShown(h > MAGES_BOX) end
    if h <= MAGES_BOX then page.magesScroll:SetVerticalScroll(0) end
end

---------------------------------------------------------------------------------------------------
-- Loadouts tab: stacks to keep in your bags (solo / party / raid) and the macro.
---------------------------------------------------------------------------------------------------

local GROUP_NAMES = { solo = "Solo", party = "Party", raid = "Raid" }
local SLOT_HEADERS = { water1 = "Water", water2 = "Water -1", food1 = "Food", food2 = "Food -1", gem1 = "Gem", gem2 = "Gem -1" }
-- One line per group: name, Order dropdown, + group's trades box, the stack columns, Reset.
local COL_X = { water1 = 214, water2 = 252, food1 = 290, food2 = 328, gem1 = 366, gem2 = 404 }
local ROW_Y, ROW_STEP = -102, 30
-- What each conjure order does, for its choice's tooltip in the Order dropdown.
local ORDER_TIPS = {
    ratio = "Conjures whatever keeps your bags closest to this row's mix (2 water to 1 food stays 2:1 as you go). "
        .. "Counts what's in your bags, so it works however much one conjure makes at your level.",
    category = "All the water first, then the food, highest rank first.",
    character = "Your own stacks first, then each healer's, then each tank's, then everyone else's (with + group's "
        .. "trades). Roles are guessed: the game's role if set, else bear druids and party warriors tank, and "
        .. "priests, druids, paladins and shamans heal.",
}

local function EditableLoadout(group)
    local p = ns.Profile(state.profile, true)
    p.loadouts = p.loadouts or {}
    if not p.loadouts[group] then p.loadouts[group] = ns.CopyLoadout(ns.Loadout(group, state.profile)) end
    return p.loadouts[group]
end

local function BuildLoadoutsPage()
    local page = CreateFrame("Frame", nil, frame)
    page:SetPoint("TOPLEFT", 6, -26)
    page:SetPoint("BOTTOMRIGHT", -6, 6)
    page:Hide()
    frame.loadouts = page

    local title = Label(page, "Loadouts", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 200, -10)
    local sub = Label(page, "Stacks to keep in your bags. The macro conjures what's missing.", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", 200, -30)
    sub:SetWidth(320)
    sub:SetJustifyH("LEFT")

    -- where mana gems go in the macro's order (per profile)
    local gemLabel = Label(page, "Mana gems", "GameFontHighlightSmall")
    gemLabel:SetPoint("TOPLEFT", 14, ROW_Y - 3 * ROW_STEP - 10)
    local GEM_TIPS = {
        first = "One or two quick casts, and a gem in your bags can refill your mana during a long conjuring "
            .. "session. (The default.)",
        last = "The water and food come first, the gems once they're done.",
    }
    local gemOrder = ChoiceDropDown("WaterboyReimaginedGemOrderDropDown", page, 150, function()
        local list = {}
        for _, o in ipairs({ "first", "last" }) do
            list[#list + 1] = { value = o, text = ns.GEM_ORDER_NAMES[o], tip = GEM_TIPS[o]
                .. " Gems are never part of the ratio: you carry at most one of each." }
        end
        return list
    end, function() return (ns.GemOrder(state.profile)) end,
    function(v) ns.Profile(state.profile, true).gemOrder = v end)
    gemOrder:SetPoint("LEFT", gemLabel, "RIGHT", -12, -2)
    page.gemOrder = gemOrder

    page.headers = {}
    for _, slot in ipairs(ns.LOADOUT_SLOTS) do
        local icon = page:CreateTexture(nil, "ARTWORK")
        icon:SetSize(20, 20)
        icon:SetPoint("TOPLEFT", COL_X[slot] + 10, -62)
        local text = Label(page, SLOT_HEADERS[slot], "GameFontHighlightSmall")
        text:SetPoint("TOP", icon, "BOTTOM", 0, -1)
        page.headers[slot] = icon
    end

    Label(page, "Order", "GameFontHighlightSmall"):SetPoint("TOPLEFT", 64, -84)
    local tradesHead = Label(page, "+ trades", "GameFontHighlightSmall")
    tradesHead:SetPoint("TOP", page, "TOPLEFT", 192, -84)

    page.rows = {}
    for i, group in ipairs(ns.LOADOUT_GROUPS) do
        local y = ROW_Y - (i - 1) * ROW_STEP
        local row = { boxes = {} }
        row.name = Label(page, GROUP_NAMES[group])
        row.name:SetPoint("TOPLEFT", 14, y - 4)
        if group ~= "solo" then
            local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
            cb:SetSize(24, 24)
            cb:SetPoint("TOPLEFT", 180, y + 2)
            cb:SetScript("OnClick", function(self)
                EditableLoadout(group).makeup = self:GetChecked() and true or false
                Refresh()
            end)
            cb:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText("Add the group's trade settings")
                GameTooltip:AddLine("Adds up what everyone in your " .. group .. " would get in a trade (their "
                    .. "class or player setting), on top of the stacks in this row.", 1, 1, 1, true)
                GameTooltip:Show()
            end)
            cb:SetScript("OnLeave", GameTooltip_Hide)
            row.makeup = cb
        end
        for _, slot in ipairs(ns.LOADOUT_SLOTS) do
            local box = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
            box:SetSize(34, 20)
            box:SetPoint("TOPLEFT", COL_X[slot] + 6, y)
            box:SetAutoFocus(false)
            box:SetNumeric(true)
            local gem = slot:sub(1, 3) == "gem" -- 0 or 1: a mage carries one of each gem
            box:SetMaxLetters(gem and 1 or 3)
            box:SetJustifyH("CENTER")
            box:SetScript("OnTextChanged", function(self, userInput)
                if not userInput then return end
                local n = tonumber(self:GetText()) or 0
                if gem and n > 1 then n = 1; self:SetText("1") end
                EditableLoadout(group).counts[slot] = n
            end)
            box:SetScript("OnEnterPressed", box.ClearFocus)
            box:SetScript("OnEscapePressed", box.ClearFocus)
            box:SetScript("OnEditFocusLost", function() Refresh() end)
            row.boxes[slot] = box
        end
        -- the conjure order: a dropdown of the orders this group offers
        local ob = ChoiceDropDown("WaterboyReimaginedOrderDropDown_" .. group, page, 86, function()
            local list, lo = {}, ns.Loadout(group, state.profile)
            for _, o in ipairs(ns.LOADOUT_ORDERS[group]) do
                local tip = ORDER_TIPS[o]
                if o == "character" and not lo.makeup then
                    tip = tip .. " Turn on + group's trades for this to count anyone but you."
                end
                list[#list + 1] = { value = o, text = ns.ORDER_NAMES[o], tip = tip }
            end
            return list
        end, function() return ns.LoadoutOrder(ns.Loadout(group, state.profile), group) end,
        function(v) EditableLoadout(group).order = v end)
        ob:SetPoint("TOPLEFT", 42, y + 5)
        row.order = ob
        local reset = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
        reset:SetSize(78, 22)
        reset:SetPoint("TOPLEFT", 446, y + 1)
        reset:SetScript("OnClick", function()
            local p = ns.Profile(state.profile)
            if ns.IsBaseKey(state.profile) then
                p.loadouts[group] = ns.DefaultLoadout(group, ns.ProfileKind(state.profile))
            elseif p and p.loadouts then p.loadouts[group] = nil end
            Refresh()
        end)
        row.reset = reset
        page.rows[group] = row
    end

    local now = Label(page, "Right now (this character)")
    now:SetPoint("TOPLEFT", 14, -226)
    -- start "make extra" without the three extra presses (same as /wbr extra)
    local more = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    more:SetSize(100, 22)
    more:SetPoint("TOPLEFT", 424, -222)
    more:SetText("Make extra")
    more:SetScript("OnClick", function() ns.StartExtra() end)
    more:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Make extra")
        GameTooltip:AddLine("Keep conjuring past your loadout in the same ratio, one round at a time, until you go a "
            .. "minute without conjuring (same as /wbr extra, or Temporary after three more presses). Then press "
            .. "the macro.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    more:SetScript("OnLeave", GameTooltip_Hide)
    page.more = more
    -- delete one extra stack of water or food (same as the Trim macro, its keybinding and /wbr trim)
    local trim = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    trim:SetSize(80, 22)
    trim:SetPoint("RIGHT", more, "LEFT", -6, 0)
    trim:SetText("Trim")
    trim:SetScript("OnClick", function() ns.TrimOne(false); Refresh() end)
    trim:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Trim extras")
        GameTooltip:AddLine("Delete one part stack of conjured water or food beyond this loadout, or of a rank it "
            .. "doesn't use. Never a full stack, a mana gem or what Make extra made, never below the loadout. Same as /wbr trim; /wbr trim macro makes "
            .. "a macro for it, and Key Bindings > AddOns has a key for it.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    trim:SetScript("OnLeave", GameTooltip_Hide)
    page.trim = trim
    -- the Waterboy Trim macro on the cursor (same as /wbr trim macro)
    local trimMacro = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    trimMacro:SetSize(96, 22)
    trimMacro:SetPoint("RIGHT", trim, "LEFT", -6, 0)
    trimMacro:SetText("Trim macro")
    trimMacro:SetScript("OnClick", function() ns.MakeTrimMacro() end)
    trimMacro:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Trim macro")
        GameTooltip:AddLine("Put the \"Waterboy Trim\" macro on your cursor: drop it on a bar, and each press deletes one "
            .. "extra part stack of water or food, like the Trim button (same as /wbr trim macro).", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    trimMacro:SetScript("OnLeave", GameTooltip_Hide)
    page.trimMacro = trimMacro
    page.status = Label(page, "", "GameFontHighlightSmall")
    page.status:SetPoint("TOPLEFT", 18, -244)
    page.status:SetWidth(490)
    page.status:SetJustifyH("LEFT")
    page.status:SetSpacing(2)

    local macroLabel = Label(page, "Macro")
    macroLabel:SetPoint("TOPLEFT", 14, -336)
    local make = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    make:SetSize(150, 24)
    make:SetPoint("TOPLEFT", 14, -354)
    make:SetText("Put macro on cursor")
    make:SetScript("OnClick", function() ns.MakeMacro() end)

    -- the macro's icon: the addon's images, or the next conjure's own icon; the chosen one has a gold border
    local iconLabel = Label(page, "Macro icon", "GameFontHighlightSmall")
    iconLabel:SetPoint("TOPLEFT", 262, -330)
    page.iconButtons = {}
    for i, opt in ipairs(ns.MACRO_ICONS) do
        local b = CreateFrame("Button", nil, page)
        b:SetSize(24, 24)
        b:SetPoint("TOPLEFT", 330 + (i - 1) * 28, -324)
        b.border = b:CreateTexture(nil, "BACKGROUND")
        b.border:SetAllPoints()
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 2, -2)
        b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        b.icon:SetTexture(ns.MacroIconTexture(opt))
        b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        b.key = opt.key
        b:SetScript("OnClick", function() ns.SetMacroIcon(opt.key); Refresh() end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(opt.label)
            GameTooltip:AddLine(opt.tip or "Use this picture as the Waterboy macro's icon.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        page.iconButtons[i] = b
    end

    local text = CreateFrame("EditBox", nil, page)
    text:SetMultiLine(true)
    text:SetFontObject(ChatFontNormal)
    text:SetSize(330, 36)
    text:SetPoint("TOPLEFT", 180, -350)
    text:SetAutoFocus(false)
    local tbg = text:CreateTexture(nil, "BACKGROUND")
    tbg:SetPoint("TOPLEFT", -4, 4)
    tbg:SetPoint("BOTTOMRIGHT", 4, -4)
    tbg:SetColorTexture(0, 0, 0, 0.6)
    text:SetText(ns.MacroText())
    text:SetScript("OnTextChanged", function(self, userInput) if userInput then self:SetText(ns.MacroText()) end end)
    text:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    text:SetScript("OnEscapePressed", text.ClearFocus)
    local hint = Label(page, "Creates the account macro \"Waterboy\" (or click the text and Ctrl+C to copy it). "
        .. "Each press restacks, then conjures one thing that's missing. The made macro fades when you can't "
        .. "cast the next conjure (no mana, say) and shows the loadout in its tooltip.", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 14, -386)
    hint:SetWidth(490)
    hint:SetJustifyH("LEFT")
end

local function RefreshLoadoutsPage()
    local page = frame.loadouts
    for slot, icon in pairs(page.headers) do icon:SetTexture(SlotIcon(slot)) end
    local gemOrder, gemInherited = ns.GemOrder(state.profile)
    UIDropDownMenu_SetText(page.gemOrder, ns.GEM_ORDER_NAMES[gemOrder])
    page.gemOrder:SetAlpha(gemInherited and 0.6 or 1)
    for group, row in pairs(page.rows) do
        local lo, inherited = ns.Loadout(group, state.profile)
        local alpha = inherited and 0.5 or 1
        row.name:SetAlpha(alpha)
        if row.makeup then
            row.makeup:SetChecked(lo.makeup)
            row.makeup:SetAlpha(alpha)
        end
        UIDropDownMenu_SetText(row.order, ns.ORDER_NAMES[ns.LoadoutOrder(lo, group)])
        row.order:SetAlpha(alpha)
        for slot, box in pairs(row.boxes) do
            if not box:HasFocus() then box:SetText(tostring(lo.counts[slot] or 0)) end
            box:SetAlpha(alpha)
        end
        if ns.IsBaseKey(state.profile) then
            row.reset:SetText("Reset")
            row.reset:SetEnabled(true)
        else
            row.reset:SetText("Use default")
            row.reset:SetEnabled(not inherited)
        end
    end
    page.status:SetText(ns.IsMage() and table.concat(ns.LoadoutStatus(), "\n")
        or "Not a mage: loadouts save, but only a mage conjures.")
    local chosen = ns.MacroIconChoice()
    for _, b in ipairs(page.iconButtons) do
        if b.key == chosen then b.border:SetColorTexture(1, 0.82, 0) else b.border:SetColorTexture(0.15, 0.15, 0.15) end
    end
end

---------------------------------------------------------------------------------------------------
-- Profiles tab: for the profile picked top left, what it uses, Reset to,
-- and Save / Save as / Cancel (plus Delete for profiles you made).
---------------------------------------------------------------------------------------------------

-- Ask first with a Blizzard confirm box (or just do it where the client has none).
local function Confirm(which, text, onAccept)
    if not (StaticPopupDialogs and StaticPopup_Show) then onAccept(); return end
    StaticPopupDialogs[which] = {
        text = text:gsub("%%", "%%%%"), button1 = YES or "Yes", button2 = NO or "No", timeout = 0,
        whileDead = true, hideOnEscape = true, preferredIndex = 3, OnAccept = function() onAccept() end,
    }
    StaticPopup_Show(which)
end

-- What Reset to offers for `target`, the profile picked top left:
--   a character: Automatic and each profile (it then uses that one and follows it), and each other character
--                (the same pick, with a copy of its own changes)
--   a profile:   the two starting sets, a copy of each other profile, and each character's current settings
local function ResetChoices(target)
    local list = {}
    if not ns.IsBaseKey(target) then
        list[1] = { value = "auto", text = "Automatic",
            tip = "Levelling below level " .. ns.MaxLevel() .. ", Max level at it: switches by itself." }
        for _, key in ipairs(ns.NamedProfiles()) do
            list[#list + 1] = { value = key, text = ns.ProfileName(key),
                tip = "Uses this profile from now on, so later changes to it reach this character too." }
        end
    else
        list[1] = { value = "starting:levelling", text = "Levelling's starting set",
            tip = "One stack per class in trades; 2 water, 1 food and your top gem for yourself." }
        list[2] = { value = "starting:max", text = "Max level's starting set",
            tip = "The trades and loadouts the addon starts with, made for level " .. ns.MaxLevel() .. "." }
        for _, key in ipairs(ns.NamedProfiles()) do
            if key ~= target then
                list[#list + 1] = { value = key, text = "A copy of " .. ns.ProfileName(key),
                    tip = "That profile's trades, loadouts and gem order as they are now." }
            end
        end
    end
    for _, key in ipairs(ns.KnownMages()) do
        if key ~= target then
            list[#list + 1] = { value = key, text = "Same as " .. ProfileLabel(key),
                tip = ns.IsBaseKey(target)
                    and ("What that character uses now: " .. ns.UsesText(key) .. ", plus its own changes.")
                    or ("Uses what that character uses (" .. ns.UsesText(key) .. "), with a copy of its own changes.") }
        end
    end
    return list
end

-- Ask for a new profile's name (a Blizzard box with a text field), then call onName(text).
local function AskName(onName)
    if not (StaticPopupDialogs and StaticPopup_Show) then return end
    local function field(popup) return (popup.GetEditBox and popup:GetEditBox()) or popup.editBox or popup.EditBox end
    StaticPopupDialogs.WATERBOYREIMAGINED_SAVEAS = {
        text = "Save as a new profile named:", button1 = SAVE or "Save", button2 = CANCEL or "Cancel",
        hasEditBox = true, maxLetters = 24, timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
        OnShow = function(self)
            local b = field(self)
            if b then b:SetText(""); b:SetFocus() end
        end,
        OnAccept = function(self)
            local b = field(self)
            onName(b and b:GetText() or "")
        end,
        EditBoxOnEnterPressed = function(self)
            local popup = self:GetParent()
            onName(self:GetText())
            popup:Hide()
        end,
        EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    }
    StaticPopup_Show("WATERBOYREIMAGINED_SAVEAS")
end

local function PageButton(parent, text, width)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(text)
    return b
end

local function BuildProfilesPage()
    local page = CreateFrame("Frame", nil, frame)
    page:SetPoint("TOPLEFT", 6, -26)
    page:SetPoint("BOTTOMRIGHT", -6, 6)
    page:Hide()
    frame.profiles = page

    Label(page, "Profiles", "GameFontNormalLarge"):SetPoint("TOPLEFT", 200, -10)
    local sub = Label(page, "For the profile picked top left: what it uses, and saving or undoing your changes.",
        "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", 200, -30)
    sub:SetWidth(320)
    sub:SetJustifyH("LEFT")
    page.about = Label(page, "", "GameFontHighlight")
    page.about:SetPoint("TOPLEFT", 14, -66)
    page.about:SetWidth(500)
    page.about:SetJustifyH("LEFT")

    -- one list for both: use a profile (and follow it), or copy another one's settings
    local resetLabel = Label(page, "Reset to", "GameFontHighlight")
    resetLabel:SetPoint("TOPLEFT", 14, -114)
    page.resetTo = ChoiceDropDown("WaterboyReimaginedResetToDropDown", page, 230, function()
        return ResetChoices(state.profile)
    end, function() return nil end, function(v) ns.ResetTo(state.profile, v) end)
    page.resetTo:SetPoint("LEFT", resetLabel, "RIGHT", -6, -2)

    page.status = Label(page, "", "GameFontHighlightSmall")
    page.status:SetPoint("TOPLEFT", 14, -150)
    page.status:SetWidth(500)
    page.status:SetJustifyH("LEFT")

    -- save points: Save keeps it as it is now, Cancel puts back what it had, Save as makes a new profile of it
    page.save = PageButton(page, "Save", 90)
    page.save:SetPoint("TOPLEFT", 14, -174)
    page.save:SetScript("OnClick", function()
        ns.SaveProfile(state.profile)
        ns.Print("Saved " .. ProfileLabel(state.profile) .. ".")
        Refresh()
    end)
    page.saveAs = PageButton(page, "Save as...", 110)
    page.saveAs:SetPoint("LEFT", page.save, "RIGHT", 6, 0)
    page.saveAs:SetScript("OnClick", function()
        AskName(function(name)
            local from = state.profile
            local key, why = ns.SaveAsProfile(from, name)
            if not key then ns.Print(why); return end
            if ns.IsBaseKey(from) then
                ns.Print("Saved as " .. ns.ProfileName(key) .. ". " .. ProfileLabel(from) .. " is back as it was when last saved.")
            else
                ns.Print("Saved as " .. ns.ProfileName(key) .. ". " .. ProfileLabel(from) .. " uses it now.")
            end
            state.profile = key
            Refresh()
        end)
    end)
    page.cancel = PageButton(page, "Cancel", 90)
    page.cancel:SetPoint("LEFT", page.saveAs, "RIGHT", 6, 0)
    page.cancel:SetScript("OnClick", function()
        ns.CancelProfile(state.profile)
        ns.Print(ProfileLabel(state.profile) .. " is back as it was.")
        Refresh()
    end)
    -- only for profiles you made (asks first)
    page.delete = PageButton(page, "Delete", 90)
    page.delete:SetPoint("TOPLEFT", 424, -174)
    page.delete:SetScript("OnClick", function()
        local target = state.profile
        Confirm("WATERBOYREIMAGINED_DELETE", string.format("Delete the profile %s?\n\nCharacters that use it go "
            .. "back to Automatic.", ProfileLabel(target)), function()
            if ns.DeleteProfile(target) then state.profile = ns.BaseKey(); Refresh() end
        end)
    end)

    local help = Label(page, "Changes on every tab apply as you make them. Cancel puts back what the profile picked "
        .. "top left had when you picked it (or last saved), and Save keeps it as it is now; closing the window keeps "
        .. "your changes too. Save as makes a new profile of it, and a character then uses the new one. Reset to never "
        .. "touches player settings. /wbr profile <name> picks a profile in chat.", "GameFontDisableSmall")
    help:SetPoint("TOPLEFT", 14, -214)
    help:SetWidth(500)
    help:SetJustifyH("LEFT")
end

local function RefreshProfilesPage()
    local page, key = frame.profiles, state.profile
    local isChar = not ns.IsBaseKey(key)
    if isChar then
        local n = ns.OwnChanges(key)
        page.about:SetText(string.format("%s uses %s%s.", ProfileLabel(key), ns.UsesText(key), n > 0
            and string.format(", plus %d change%s of its own (marked * on the other tabs)", n, n > 1 and "s" or "") or ""))
    else
        local users = {}
        for _, k in ipairs(ns.UsersOf(key)) do users[#users + 1] = ProfileLabel(k) end
        page.about:SetText(string.format("%s starts from the %s starting set. Used by: %s.", ns.ProfileName(key),
            ns.ProfileKind(key) == "levelling" and "Levelling" or "Max level",
            #users > 0 and table.concat(users, ", ") or "nobody yet"))
    end
    UIDropDownMenu_SetText(page.resetTo, "Pick one")
    local changed = ns.ProfileChanged(key)
    page.status:SetText(changed and "|cffffd040Changed since you picked it or last saved.|r Save keeps it; Cancel puts back what it had."
        or "No changes since you picked it or last saved.")
    page.save:SetEnabled(changed)
    page.cancel:SetEnabled(changed)
    page.delete:SetShown(not isChar and key ~= "default" and key ~= "@Levelling")
end

local function Build()
    frame = ns.CreateWindow("WaterboyReimaginedConfig", 540, 470, "Waterboy Reimagined")
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if ns.PlaceManualConjure then ns.PlaceManualConjure() end
    end)
    -- the manual conjure buttons (Conjure.lua) sit beside this window on a mage
    frame:SetScript("OnShow", function(self) if ns.ShowManualConjure then ns.ShowManualConjure(self) end end)
    frame:SetFrameStrata("DIALOG")
    frame:Hide()
    tinsert(UISpecialFrames, "WaterboyReimaginedConfig")

    -- profile: Default or one of the mages on this account (the label sits right of the portrait logo)
    local prof = Label(frame, "Profile")
    prof:SetPoint("TOPLEFT", frame.portrait and 40 or 16, -34)
    frame.profileLabel = prof
    local dd = CreateFrame("Frame", "WaterboyReimaginedProfileDropDown", frame, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", 0, -46)
    UIDropDownMenu_SetWidth(dd, 140)
    UIDropDownMenu_Initialize(dd, function(_, level)
        local function add(text, value)
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.arg1, info.checked = text, value, state.profile == value
            info.func = function(_, v) state.profile = v; CloseDropDownMenus(); Refresh() end
            UIDropDownMenu_AddButton(info, level)
        end
        if ns.ProfilesOn() then -- named profiles, then the mages
            local function title(text)
                local info = UIDropDownMenu_CreateInfo()
                info.text, info.isTitle, info.notCheckable = text, true, true
                UIDropDownMenu_AddButton(info, level)
            end
            title("Profiles")
            for _, key in ipairs(ns.NamedProfiles()) do add(ns.ProfileName(key), key) end
            title("Characters")
        else
            add("Default", "default")
        end
        for _, key in ipairs(ns.KnownMages()) do add(CharLabel(key), key) end
    end)
    frame.profileDD = dd

    -- Trades tab: everything below lives on this page
    local tp = CreateFrame("Frame", nil, frame)
    tp:SetAllPoints()
    tp:Hide()
    frame.trades = tp

    -- classes
    local cl = Label(tp, "Classes")
    cl:SetPoint("TOPLEFT", 16, -80)
    for i, class in ipairs(ns.CLASSES) do
        local b = MakeListButton(tp, 160)
        b:SetPoint("TOPLEFT", 12, -94 - (i - 1) * 18)
        b.text:SetText(ClassName(class))
        b.text:SetTextColor(ClassColor(class))
        b:SetScript("OnClick", function() Select("classes", class) end)
        classButtons[class] = b
    end

    -- players
    local pl = Label(tp, "Players")
    pl:SetPoint("TOPLEFT", 16, -264)
    local box = CreateFrame("EditBox", nil, tp, "InputBoxTemplate")
    box:SetSize(104, 20)
    box:SetPoint("TOPLEFT", 20, -278)
    box:SetAutoFocus(false)
    local add = CreateFrame("Button", nil, tp, "UIPanelButtonTemplate")
    add:SetSize(50, 22)
    add:SetPoint("LEFT", box, "RIGHT", 4, 0)
    add:SetText("Add")
    -- The key of a player who already has a setting on the profile being edited (or, on a mage's profile, the
    -- default's): their full name, else their first name alone (settings typed by first name).
    local function ExistingPlayerKey(name)
        local full = ns.PlayerKey(name)
        local first = full:match("^(%S+) ")
        local own = ns.Profile(state.profile)
        local function has(k)
            return (own and own.players[k])
                or (not ns.IsBaseKey(state.profile) and ns.Profile(ns.BaseKey(state.profile)).players[k])
        end
        if has(full) then return full end
        if first and has(first) then return first end
    end
    -- Add / Target / Trade: a player who already has a setting is just selected (nothing is copied; editing a
    -- slot is what gives a mage its own copy). Only a new name gets a new, empty setting.
    local function AddPlayer(name)
        name = strtrim(name or "")
        if name == "" then return end
        local key = ExistingPlayerKey(name)
        state.field, state.key = "players", key or ns.PlayerKey(name)
        if not key then EditableEntry() end
        Refresh()
    end
    frame.addPlayer = AddPlayer -- also used by the smoke test
    local function AddTyped()
        local name = box:GetText()
        box:SetText("")
        box:ClearFocus()
        AddPlayer(name)
    end
    add:SetScript("OnClick", AddTyped)
    box:SetScript("OnEnterPressed", AddTyped)
    box:SetScript("OnEscapePressed", box.ClearFocus)

    local fromTarget = CreateFrame("Button", nil, tp, "UIPanelButtonTemplate")
    fromTarget:SetSize(78, 22)
    fromTarget:SetPoint("TOPLEFT", 14, -302)
    fromTarget:SetText("Target")
    fromTarget:SetScript("OnClick", function()
        if UnitExists("target") and UnitIsPlayer("target") then AddPlayer(ns.UnitFullName("target"))
        else ns.Print("Target a player first.") end
    end)
    local fromTrade = CreateFrame("Button", nil, tp, "UIPanelButtonTemplate")
    fromTrade:SetSize(78, 22)
    fromTrade:SetPoint("LEFT", fromTarget, "RIGHT", 2, 0)
    fromTrade:SetText("Trade")
    fromTrade:SetScript("OnClick", function()
        local name = TradeFrame and TradeFrame:IsShown() and ns.UnitFullName("NPC")
        if name then AddPlayer(name) else ns.Print("No trade open.") end
    end)
    for _, b in ipairs({ fromTarget, fromTrade }) do
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self == fromTarget and "Add your current target" or "Add who you're trading with")
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
    end

    -- the Players list: MAX_PLAYERS rows that scroll (mouse wheel over the list, or the arrows beside it)
    local function ScrollPlayers(rows)
        state.playerOffset = state.playerOffset + rows
        Refresh()
    end
    local function Wheel(_, delta) ScrollPlayers(-delta) end
    for i = 1, MAX_PLAYERS do
        local b = MakeListButton(tp, 150)
        b:SetPoint("TOPLEFT", 12, -328 - (i - 1) * 18)
        b:SetScript("OnClick", function(self) Select("players", self.key) end)
        b:EnableMouseWheel(true)
        b:SetScript("OnMouseWheel", Wheel)
        playerButtons[i] = b
    end
    local function Arrow(dir, y)
        local b = CreateFrame("Button", nil, tp)
        b:SetSize(16, 16)
        b:SetPoint("TOPLEFT", 166, y)
        local base = "Interface\\Buttons\\UI-ScrollBar-Scroll" .. (dir < 0 and "Up" or "Down") .. "Button-"
        b:SetNormalTexture(base .. "Up")
        b:SetPushedTexture(base .. "Down")
        b:SetDisabledTexture(base .. "Disabled")
        b:SetHighlightTexture(base .. "Highlight", "ADD")
        b:SetScript("OnClick", function() ScrollPlayers(dir * (MAX_PLAYERS - 1)) end)
        b:EnableMouseWheel(true)
        b:SetScript("OnMouseWheel", Wheel)
        return b
    end
    frame.playersUp = Arrow(-1, -329)
    frame.playersDown = Arrow(1, -401)
    frame.playerButtons = playerButtons
    frame.morePlayers = Label(tp, "", "GameFontDisableSmall")
    frame.morePlayers:SetPoint("TOPLEFT", 18, -420)

    -- fake trade window
    local trade = CreateFrame("Frame", nil, tp, "InsetFrameTemplate")
    trade:SetSize(220, 366)
    trade:SetPoint("TOPLEFT", 190, -34)
    frame.heading = Label(trade, "", "GameFontNormalLarge")
    frame.heading:SetPoint("TOP", 0, -8)
    frame.source = Label(trade, "", "GameFontDisableSmall")
    frame.source:SetPoint("TOP", frame.heading, "BOTTOM", 0, -2)
    for i = 1, ns.TRADE_SLOTS do
        local b = MakeIconButton(trade, SLOT_SIZE)
        b:SetPoint("TOPLEFT", 12, -48 - (i - 1) * (SLOT_SIZE + 9))
        b.num = Label(b, tostring(i), "NumberFontNormalSmall")
        b.num:SetPoint("BOTTOMRIGHT", -2, 2)
        b.name = Label(trade, "", "GameFontHighlightSmall")
        b.name:SetPoint("LEFT", b, "RIGHT", 8, 0)
        b.name:SetWidth(150)
        b.name:SetJustifyH("LEFT")
        b:SetScript("OnDragStart", function(self) StartDrag(self.id, i) end)
        b:SetScript("OnDragStop", StopDrag)
        b:SetScript("OnReceiveDrag", function()
            local id = CursorConjured()
            if id then ClearCursor(); SetSlot(i, id) end
        end)
        b:SetScript("OnClick", function(self, button)
            local id = CursorConjured()
            if id then ClearCursor(); SetSlot(i, id)
            elseif button == "RightButton" and self.id then RemoveSlot(i) end
        end)
        b:SetScript("OnEnter", function(self)
            ItemTooltip(self, self.id, self.id and "Drag to move, drag off the window or right-click to remove"
                or "Drag water or food here")
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        slotButtons[i] = b
    end

    local reset = CreateFrame("Button", nil, trade, "UIPanelButtonTemplate")
    reset:SetSize(96, 22)
    reset:SetPoint("BOTTOMLEFT", 10, 8)
    reset:SetScript("OnClick", Reset)
    frame.reset = reset
    local clear = CreateFrame("Button", nil, trade, "UIPanelButtonTemplate")
    clear:SetSize(96, 22)
    clear:SetPoint("BOTTOMRIGHT", -10, 8)
    clear:SetText("Give nothing")
    clear:SetScript("OnClick", function() EditableEntry().slots = {}; Refresh() end)

    -- check what a trade with the selected class or player would get, and whether your bags have it
    local test = CreateFrame("Button", nil, tp, "UIPanelButtonTemplate")
    test:SetSize(96, 22)
    test:SetPoint("TOPLEFT", 432, -402)
    test:SetText("Test")
    test:SetScript("OnClick", function()
        ns.TestTrade(state.field == "classes" and state.key or ns.PlayerName(state.key))
    end)
    test:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Test this trade")
        GameTooltip:AddLine("Says in chat what a trade with the selected class or player gets, which setting it "
            .. "comes from, and whether your bags have it right now (same as /wbr test). Touches no trade.",
            1, 1, 1, true)
        GameTooltip:Show()
    end)
    test:SetScript("OnLeave", GameTooltip_Hide)
    frame.testTrade = test

    -- palette
    local pal = Label(tp, "Drag to a slot")
    pal:SetPoint("TOPLEFT", 432, -34)
    -- top: relative ranks (highest, 2nd highest, ...) - good for the default profile, since mages of
    -- different levels know different ranks; below: each exact rank, 7 down to 1
    frame.relativeButtons = {}
    local function PaletteButton(id, col, y, badge, hint)
        local b = MakeIconButton(tp, 30)
        b:SetPoint("TOPLEFT", 434 + col * 44, y)
        b.icon:SetTexture(SlotIcon(id))
        b.id = id
        b.badge = Label(b, badge, "NumberFontNormalSmall")
        b.badge:SetPoint("BOTTOMRIGHT", -2, 2)
        b:SetScript("OnDragStart", function() StartDrag(id) end)
        b:SetScript("OnDragStop", StopDrag)
        b:SetScript("OnClick", function() AddToNextSlot(id) end)
        b:SetScript("OnEnter", function(self) ItemTooltip(self, id, hint, "Drag to a slot, or click to add") end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        return b
    end
    for col, kind in ipairs({ "water", "food" }) do
        local list = kind == "water" and ns.WATER or ns.FOOD
        for n = 1, ns.RELATIVE_COUNT do
            local slot = kind .. n
            local b = PaletteButton(slot, col - 1, -54 - (n - 1) * 34, n == 1 and "top" or ("-" .. (n - 1)), nil)
            frame.relativeButtons[#frame.relativeButtons + 1] = b
        end
        for r = #list, 1, -1 do
            PaletteButton(list[r], col - 1, -54 - ns.RELATIVE_COUNT * 34 - 8 - (#list - r) * 34, tostring(r), "Rank " .. r)
        end
    end

    -- under the fake trade window: whether trades get filled (the option itself is on the General tab)
    frame.tradeNote = Label(tp, "", "GameFontDisableSmall")
    frame.tradeNote:SetPoint("TOPLEFT", 194, -406)
    frame.tradeNote:SetWidth(230)
    frame.tradeNote:SetJustifyH("LEFT")

    -- drag icon follows the cursor
    dragIcon = CreateFrame("Frame", nil, UIParent)
    dragIcon:SetSize(32, 32)
    dragIcon:SetFrameStrata("TOOLTIP")
    dragIcon.tex = dragIcon:CreateTexture(nil, "OVERLAY")
    dragIcon.tex:SetAllPoints()
    dragIcon:Hide()
    dragIcon:SetScript("OnUpdate", function(self)
        local x, y = GetCursorPosition()
        local s = UIParent:GetEffectiveScale()
        self:ClearAllPoints()
        self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / s, y / s)
    end)

    frame:SetScript("OnHide", function()
        if drag then drag = nil; dragIcon:Hide() end
        if ns.ForgetProfile then ns.ForgetProfile() end -- closing keeps your changes
        if ns.HideManualConjure then ns.HideManualConjure() end
    end)

    BuildGeneralPage()
    BuildLoadoutsPage()
    BuildProfilesPage()
    frame.ledger = ns.BuildLedgerPage(frame) -- LedgerTab.lua

    -- tabs hanging off the bottom edge, like the character window's. Falls back to plain buttons if this
    -- client lacks the tab template.
    local useTabs = PanelTemplates_TabResize and PanelTemplates_SelectTab and PanelTemplates_DeselectTab
    frame.tabs = {}
    for i, page in ipairs(PAGES) do
        local name = "WaterboyReimaginedConfigTab" .. i
        local tab
        if useTabs then
            tab = CreateFrame("Button", name, frame, "PanelTabButtonTemplate")
            if not (tab.Text or _G[name .. "Text"]) then useTabs = false; tab:Hide(); tab = nil end
        end
        if tab then
            tab:SetText(PAGE_NAMES[page])
            pcall(PanelTemplates_TabResize, tab, 0)
            if i == 1 then
                tab:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 8, 2)
            else
                -- newer tab art sits side by side, the older art overlaps
                tab:SetPoint("TOPLEFT", frame.tabs[i - 1], "TOPRIGHT", tab.LeftActive and 3 or -15, 0)
            end
        else
            tab = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
            tab:SetSize(84, 22)
            tab:SetText(PAGE_NAMES[page])
            tab.plain = true
            tab:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 8 + (i - 1) * 88, -2)
        end
        tab:SetScript("OnClick", function() state.page = page; Refresh() end)
        tab.page = page
        frame.tabs[i] = tab
    end
end

local function RefreshTabs()
    for _, tab in ipairs(frame.tabs) do
        tab:SetShown(tab.page ~= "profiles" or ns.ProfilesOn())
        local selected = tab.page == state.page
        if tab.plain then
            tab:SetEnabled(not selected)
        else
            pcall(selected and PanelTemplates_SelectTab or PanelTemplates_DeselectTab, tab)
        end
    end
end

---------------------------------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------------------------------

local function RefreshTradesPage()
    local isChar = not ns.IsBaseKey(state.profile)
    local base = isChar and ns.BaseKey(state.profile) or state.profile
    for class, b in pairs(classButtons) do
        b.sel:SetShown(state.field == "classes" and state.key == class)
        local own = ns.Profile(state.profile)
        local mark = (isChar and own and own.classes[class]) and " *" or ""
        b.text:SetText(ClassName(class) .. mark)
    end

    local players = PlayerList()
    local own = ns.Profile(state.profile)
    -- a newly selected player (Add, Target, Trade, Edit setting) is scrolled into view
    if state.field == "players" and state.key ~= revealedKey then
        for i, name in ipairs(players) do
            if name == state.key then
                if i <= state.playerOffset then state.playerOffset = i - 1
                elseif i > state.playerOffset + MAX_PLAYERS then state.playerOffset = i - MAX_PLAYERS end
                break
            end
        end
    end
    revealedKey = state.field == "players" and state.key or nil
    local maxOffset = math.max(0, #players - MAX_PLAYERS)
    state.playerOffset = math.min(math.max(state.playerOffset, 0), maxOffset)
    for i, b in ipairs(playerButtons) do
        local name = players[state.playerOffset + i]
        b.key = name
        b:SetShown(name ~= nil)
        if name then
            local mark = (isChar and own and own.players[name]) and " *" or ""
            b.text:SetText(ns.PlayerName(name) .. mark)
            b.sel:SetShown(state.field == "players" and state.key == name)
        end
    end
    local scrolls = #players > MAX_PLAYERS
    frame.playersUp:SetShown(scrolls)
    frame.playersDown:SetShown(scrolls)
    frame.playersUp:SetEnabled(state.playerOffset > 0)
    frame.playersDown:SetEnabled(state.playerOffset < maxOffset)
    frame.morePlayers:SetText(scrolls and string.format("%d-%d of %d (scroll for more)", state.playerOffset + 1,
        math.min(state.playerOffset + MAX_PLAYERS, #players), #players) or "")

    local entry, inherited = CurrentEntry()
    if state.field == "classes" then
        frame.heading:SetText(ClassName(state.key))
        frame.heading:SetTextColor(ClassColor(state.key))
    else
        frame.heading:SetText(ns.PlayerName(state.key))
        frame.heading:SetTextColor(1, 0.82, 0)
    end
    local beta = ns.ProfilesOn()
    local where = isChar and (ProfileLabel(state.profile) .. "'s profile")
        or (beta and (ns.ProfileName(state.profile) .. " profile") or "default profile")
    if inherited then
        frame.source:SetText("from " .. (beta and ns.ProfileName(base) or "the default profile")
            .. " - change a slot to override")
    elseif entry then
        frame.source:SetText(where)
    else
        frame.source:SetText("not set")
    end

    local slots = entry and entry.slots or {}
    for i, b in ipairs(slotButtons) do
        local id = slots[i]
        b.id = id
        b.icon:SetTexture(SlotIcon(id))
        b.icon:SetDesaturated(inherited)
        b.icon:SetAlpha(inherited and 0.5 or 1)
        b.name:SetText(id and SlotText(id) or "")
        b.name:SetAlpha(inherited and 0.5 or 1)
    end
    for _, b in ipairs(frame.relativeButtons) do b.icon:SetTexture(SlotIcon(b.id)) end

    local p = ns.Profile(state.profile)
    local hasOwn = p and p[state.field][state.key]
    if isChar and state.field == "players" and not ns.Profile(base).players[state.key] then
        -- a player only this character has: removing it deletes the player, there's no default to fall back on
        frame.reset:SetText("Delete player")
        frame.reset:SetEnabled(hasOwn ~= nil)
    elseif isChar then
        frame.reset:SetText("Use default")
        frame.reset:SetEnabled(hasOwn ~= nil)
    elseif state.field == "classes" then
        frame.reset:SetText("Reset")
        frame.reset:SetEnabled(true)
    else
        frame.reset:SetText("Delete player")
        frame.reset:SetEnabled(hasOwn ~= nil)
    end

    if not ns.IsMage() then
        frame.tradeNote:SetText("Not a mage: settings save, but trades are only filled on a mage.")
    elseif ns.DB().enabled then
        frame.tradeNote:SetText("Trades are filled automatically (General tab).")
    else
        frame.tradeNote:SetText("Trades aren't filled automatically: a panel offers Add to trade (General tab).")
    end
end

function Refresh()
    if not frame or not frame:IsShown() then return end
    -- the profile picked top left was deleted
    if not ns.ProfilesOn() then
        if state.page == "profiles" then state.page = "general" end
        if state.profile ~= "default" and ns.IsBaseKey(state.profile) then state.profile = "default" end
        if ns.ForgetProfile then ns.ForgetProfile() end
    else
        if ns.IsBaseKey(state.profile) and not ns.Profile(state.profile) then state.profile = ns.BaseKey() end
        -- for Cancel on the Profiles tab (no-op while it's the same profile)
        if ns.RememberProfile then ns.RememberProfile(state.profile) end
    end
    local hasProfile = state.page ~= "general" and state.page ~= "ledger"
    frame.profileLabel:SetShown(hasProfile)
    frame.profileDD:SetShown(hasProfile)
    UIDropDownMenu_SetText(frame.profileDD, ProfileLabel(state.profile))
    frame.general:SetShown(state.page == "general")
    frame.trades:SetShown(state.page == "trades")
    frame.loadouts:SetShown(state.page == "loadouts")
    frame.profiles:SetShown(state.page == "profiles")
    frame.ledger:SetShown(state.page == "ledger")
    RefreshTabs()
    if state.page == "general" then RefreshGeneralPage()
    elseif state.page == "trades" then RefreshTradesPage()
    elseif state.page == "profiles" then RefreshProfilesPage()
    elseif state.page == "ledger" then ns.RefreshLedgerPage(frame.ledger)
    else RefreshLoadoutsPage() end
end

function ns.RefreshConfig() Refresh() end

function ns.ToggleConfig()
    if not frame then Build() end
    if frame:IsShown() then frame:Hide() else frame:Show(); Refresh() end
end

-- Open on one setting: field "classes" or "players", key = class token or player key.
function ns.OpenConfig(field, key)
    if not frame then Build() end
    state.page, state.field, state.key = "trades", field, key
    frame:Show()
    Refresh()
end

-- Show profile `key` on the open tab (the tour's Max level screenshots).
function ns.ShowProfileInConfig(key)
    if not frame then Build() end
    state.profile = key
    Refresh()
end

-- Open the General tab.
function ns.OpenGeneral()
    if not frame then Build() end
    state.page = "general"
    frame:Show()
    Refresh()
end

-- Open the Profiles tab on profile `key` (nil = this character).
-- Open the Ledger tab (LedgerTab.lua).
function ns.OpenLedger()
    if not frame then Build() end
    state.page = "ledger"
    frame:Show()
    Refresh()
end

function ns.OpenProfiles(key)
    if not ns.ProfilesOn() then return end
    if not frame then Build() end
    state.page, state.profile = "profiles", key or ns.CharKey()
    frame:Show()
    Refresh()
end

-- Open the Loadouts tab on profile `key` (a character key or a base profile; nil = the one this character
-- builds on).
function ns.OpenLoadouts(key)
    if not frame then Build() end
    state.page, state.profile = "loadouts", key or ns.BaseKey()
    frame:Show()
    Refresh()
end

---------------------------------------------------------------------------------------------------
-- Minimap button: left-click opens or closes the window, right-click opens the Loadouts tab, drag it around
-- the minimap. Hidden with the General tab's "Minimap button" box or /wbr minimap. Saved account-wide in
-- db.minimap = { hide = bool, angle = degrees }. Placed the way most addons place theirs (round minimaps keep it
-- on the edge, square corners push it into the corner), so minimap-shape addons work.
---------------------------------------------------------------------------------------------------

-- which of the four quadrants of each minimap shape are round (the rest are square corners)
local MINIMAP_SHAPES = {
    ROUND = { true, true, true, true }, SQUARE = { false, false, false, false },
    ["CORNER-TOPLEFT"] = { false, false, false, true }, ["CORNER-TOPRIGHT"] = { false, false, true, false },
    ["CORNER-BOTTOMLEFT"] = { false, true, false, false }, ["CORNER-BOTTOMRIGHT"] = { true, false, false, false },
    ["SIDE-LEFT"] = { false, true, false, true }, ["SIDE-RIGHT"] = { true, false, true, false },
    ["SIDE-TOP"] = { false, false, true, true }, ["SIDE-BOTTOM"] = { true, true, false, false },
    ["TRICORNER-TOPLEFT"] = { false, true, true, true }, ["TRICORNER-TOPRIGHT"] = { true, false, true, true },
    ["TRICORNER-BOTTOMLEFT"] = { true, true, false, true }, ["TRICORNER-BOTTOMRIGHT"] = { true, true, true, false },
}
local atan2 = math.atan2 or math.atan
local minimapButton

local function MinimapSettings()
    local db = ns.DB()
    db.minimap = db.minimap or {}
    return db.minimap
end

local function PlaceMinimapButton()
    if not minimapButton then return end
    local angle = math.rad(MinimapSettings().angle or 200)
    local x, y, q = math.cos(angle), math.sin(angle), 1
    if x < 0 then q = q + 1 end
    if y > 0 then q = q + 2 end
    local round = (MINIMAP_SHAPES[GetMinimapShape and GetMinimapShape() or "ROUND"] or MINIMAP_SHAPES.ROUND)[q]
    local w, h = Minimap:GetWidth() / 2 + 5, Minimap:GetHeight() / 2 + 5
    if round then
        x, y = x * w, y * h
    else
        local dw, dh = math.sqrt(2 * w * w) - 10, math.sqrt(2 * h * h) - 10
        x = math.max(-w, math.min(x * dw, w))
        y = math.max(-h, math.min(y * dh, h))
    end
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function MinimapTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("Waterboy Reimagined")
    if ns.IsMage() then
        for _, line in ipairs(ns.LoadoutStatus()) do GameTooltip:AddLine(line, 0.85, 0.85, 0.85) end
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Left-click: open or close the window", 1, 1, 1)
    GameTooltip:AddLine("Right-click: Loadouts tab", 1, 1, 1)
    GameTooltip:AddLine("Drag: move this button", 1, 1, 1)
    GameTooltip:Show()
end

local function CreateMinimapButton()
    if minimapButton or not Minimap then return end
    local b = CreateFrame("Button", "WaterboyReimaginedMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("AnyUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    -- the usual minimap-button art; clients with the addon compartment use the newer, centred layout
    local modern = AddonCompartmentFrame ~= nil
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(modern and 50 or 53, modern and 50 or 53)
    border:SetPoint("TOPLEFT")
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ns.ICON)
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
    if modern then
        bg:SetSize(24, 24); bg:SetPoint("CENTER")
        icon:SetSize(18, 18); icon:SetPoint("CENTER")
    else
        bg:SetSize(20, 20); bg:SetPoint("TOPLEFT", 7, -5)
        icon:SetSize(17, 17); icon:SetPoint("TOPLEFT", 7, -6)
    end
    b:SetScript("OnClick", function(_, button)
        if button == "RightButton" then ns.OpenLoadouts(ns.IsMage() and ns.CharKey() or nil)
        else ns.ToggleConfig() end
    end)
    b:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:LockHighlight()
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local px, py = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            MinimapSettings().angle = math.deg(atan2(py / scale - my, px / scale - mx)) % 360
            PlaceMinimapButton()
        end)
    end)
    b:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self:UnlockHighlight()
    end)
    b:SetScript("OnEnter", MinimapTooltip)
    b:SetScript("OnLeave", GameTooltip_Hide)
    minimapButton = b
end

-- Show or hide the button per the setting (called at login, and after the setting changes).
function ns.UpdateMinimapButton()
    if not ns.DB() then return end
    if MinimapSettings().hide then
        if minimapButton then minimapButton:Hide() end
        return
    end
    CreateMinimapButton()
    if not minimapButton then return end
    minimapButton:Show()
    PlaceMinimapButton()
    -- once more a moment later, for minimap addons that set their shape after logging in
    C_Timer.After(2, PlaceMinimapButton)
end

function ns.SetMinimapButtonShown(shown)
    MinimapSettings().hide = not shown
    ns.UpdateMinimapButton()
end

function ns.MinimapButtonShown() return not (ns.DB() and MinimapSettings().hide) end
