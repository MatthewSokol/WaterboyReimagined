-- Waterboy Reimagined: the Ledger tab of the settings window (Config.lua builds it through ns.BuildLedgerPage).
-- At the top, this session, today and the last 7 days side by side; below, every entry, newest first, in a
-- box that scrolls. The data is Ledger.lua's.

local ADDON_NAME, ns = ...

local LIST_TOP, LIST_HEIGHT, WIDTH = -150, 228, 490
local SUMMARY_ROWS = {
    { "Trades", function(s) return tostring(s.trades) end },
    { "Water given", function(s) return tostring(s.water) end },
    { "Food given", function(s) return tostring(s.food) end },
    { "Water tips", function(s) return ns.MoneyText(s.tips.water) end },
    { "Port tips", function(s) return ns.MoneyText(s.tips.port) end },
    { "Other tips", function(s) return ns.MoneyText(s.tips.other) end },
}

local function Label(parent, text, template)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
    fs:SetText(text)
    return fs
end

function ns.BuildLedgerPage(frame)
    local page = CreateFrame("Frame", nil, frame)
    page:SetPoint("TOPLEFT", 6, -26)
    page:SetPoint("BOTTOMRIGHT", -6, 6)
    page:Hide()
    Label(page, "Ledger", "GameFontNormalLarge"):SetPoint("TOPLEFT", 14, -10)

    -- the summary: a label column, then one column per period
    page.cells = {}
    for r, row in ipairs(SUMMARY_ROWS) do
        Label(page, row[1], "GameFontHighlightSmall"):SetPoint("TOPLEFT", 18, -38 - r * 14)
    end
    for p = 1, 3 do
        local head = Label(page, "", "GameFontNormalSmall")
        head:SetPoint("TOPRIGHT", page, "TOPLEFT", 230 + (p - 1) * 120, -38)
        page.cells[p] = { head = head }
        for r = 1, #SUMMARY_ROWS do
            local cell = Label(page, "", "GameFontHighlightSmall")
            cell:SetPoint("TOPRIGHT", page, "TOPLEFT", 230 + (p - 1) * 120, -38 - r * 14)
            page.cells[p][r] = cell
        end
    end

    Label(page, "Entries, newest first"):SetPoint("TOPLEFT", 14, LIST_TOP + 16)
    local scroll = CreateFrame("ScrollFrame", "WaterboyReimaginedLedgerScroll", page, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 18, LIST_TOP)
    scroll:SetSize(WIDTH - 24, LIST_HEIGHT)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(WIDTH - 24, LIST_HEIGHT)
    scroll:SetScrollChild(child)
    page.list = Label(child, "", "GameFontHighlightSmall")
    page.list:SetPoint("TOPLEFT", 0, 0)
    page.list:SetWidth(WIDTH - 24)
    page.list:SetJustifyH("LEFT")
    page.list:SetSpacing(2)
    page.scroll, page.child = scroll, child
    return page
end

-- One entry as a line: "Dec 3 21:04  Elisande Moonwell (priest): 80 water, 20 food; tip 1g 20s (water)".
local function EntryLine(e)
    local when = (date and date("%b %d %H:%M", e.t)) or tostring(e.t)
    if e.k == "goal" then
        local parts = {}
        if e.water ~= 0 then parts[#parts + 1] = string.format("%+d water", e.water) end
        if e.food ~= 0 then parts[#parts + 1] = string.format("%+d food", e.food) end
        local color = (e.water + e.food) > 0 and "|cffffd040" or "|cff40ff40"
        return string.format("%s  %sGroup goal %s stacks: %s %s|r", when, color, table.concat(parts, ", "), e.who, e.why)
    end
    local gave = {}
    if e.water > 0 then gave[#gave + 1] = e.water .. " water" end
    if e.food > 0 then gave[#gave + 1] = e.food .. " food" end
    local text = string.format("%s  %s%s: %s", when, e.who, e.class and (" (" .. e.class:lower() .. ")") or "",
        #gave > 0 and table.concat(gave, ", ") or "nothing conjured")
    if e.tip then text = text .. string.format("; |cffffffa0tip %s (%s)|r", ns.MoneyText(e.money), e.tip) end
    return text
end

function ns.RefreshLedgerPage(page)
    for p, period in ipairs(ns.LedgerPeriods()) do
        local s = ns.LedgerSince(period[2])
        page.cells[p].head:SetText(period[1])
        for r, row in ipairs(SUMMARY_ROWS) do page.cells[p][r]:SetText(row[2](s)) end
    end
    local entries, lines = ns.LedgerEntries(), {}
    for i = #entries, 1, -1 do lines[#lines + 1] = EntryLine(entries[i]) end
    page.list:SetText(#lines > 0 and table.concat(lines, "\n")
        or "Nothing yet: trades you give water or food in, tips, and the group goal moving show here.")
    local h = tonumber(page.list:GetStringHeight()) or 0
    page.child:SetHeight(math.max(LIST_HEIGHT, h + 4))
end
