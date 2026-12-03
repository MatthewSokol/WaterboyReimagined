-- Waterboy Reimagined: the Ledger tab of the settings window (Config.lua builds it through ns.BuildLedgerPage).
-- A line-item view: one row per entry in columns (when, what, water, food, tip), oldest at the top and the
-- newest at the bottom, scrolled with the mouse wheel; under it, the totals for this session, today and the
-- last 7 days. The data is Ledger.lua's.

local ADDON_NAME, ns = ...

local ROWS, ROW_H, TOP = 14, 15, -52
-- entry columns: { header, left x, width, justify }
local COLS = {
    { "When", 14, 78, "LEFT" },
    { "Entry", 94, 210, "LEFT" },
    { "Water", 306, 50, "RIGHT" },
    { "Food", 358, 44, "RIGHT" },
    { "Tip", 410, 104, "LEFT" },
}
-- totals columns: { header, right x }
local TOTAL_COLS = { { "Water", 214 }, { "Food", 262 }, { "Water tips", 340 }, { "Port tips", 422 }, { "Other tips", 510 } }

local function Label(parent, text, template)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
    fs:SetText(text)
    return fs
end

local function Cell(parent, col, y, template)
    local fs = Label(parent, "", template or "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", col[2], y)
    fs:SetWidth(col[3])
    fs:SetJustifyH(col[4])
    fs:SetWordWrap(false)
    return fs
end

function ns.BuildLedgerPage(frame)
    local page = CreateFrame("Frame", nil, frame)
    page:SetPoint("TOPLEFT", 6, -26)
    page:SetPoint("BOTTOMRIGHT", -6, 6)
    page:Hide()
    Label(page, "Ledger", "GameFontNormalLarge"):SetPoint("TOPLEFT", 14, -10)
    page.range = Label(page, "", "GameFontDisableSmall")
    page.range:SetPoint("TOPRIGHT", page, "TOPLEFT", 514, -14)

    for _, col in ipairs(COLS) do Cell(page, col, TOP + 16, "GameFontNormalSmall"):SetText(col[1]) end
    page.rows = {}
    for r = 1, ROWS do
        local row = {}
        for c, col in ipairs(COLS) do row[c] = Cell(page, col, TOP - (r - 1) * ROW_H) end
        page.rows[r] = row
    end
    page.empty = Label(page, "Nothing yet: trades you give water or food in, tips, and the group goal moving show "
        .. "here.", "GameFontDisableSmall")
    page.empty:SetPoint("TOPLEFT", 18, TOP)
    page.empty:SetWidth(490)
    page.empty:SetJustifyH("LEFT")
    -- the mouse wheel scrolls the rows (newest at the bottom; it starts there)
    page:EnableMouseWheel(true)
    page:SetScript("OnMouseWheel", function(self, delta)
        self.offset = (self.offset or 0) - delta * 3
        ns.RefreshLedgerPage(self, true)
    end)

    -- the totals, under the rows
    local y = TOP - ROWS * ROW_H - 12
    local line = page:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 0.82, 0, 0.4)
    line:SetPoint("TOPLEFT", 14, y + 4)
    line:SetSize(500, 1)
    Label(page, "Totals", "GameFontNormalSmall"):SetPoint("TOPLEFT", 14, y - 2)
    for _, col in ipairs(TOTAL_COLS) do
        local h = Label(page, col[1], "GameFontNormalSmall")
        h:SetPoint("TOPRIGHT", page, "TOPLEFT", col[2], y - 2)
    end
    page.totals = {}
    for p = 1, 3 do
        local ty = y - 2 - p * ROW_H
        local cells = { label = Label(page, "", "GameFontHighlightSmall") }
        cells.label:SetPoint("TOPLEFT", 14, ty)
        for c, col in ipairs(TOTAL_COLS) do
            cells[c] = Label(page, "", "GameFontHighlightSmall")
            cells[c]:SetPoint("TOPRIGHT", page, "TOPLEFT", col[2], ty)
        end
        page.totals[p] = cells
    end
    return page
end

-- One entry's cells: when, what, water, food, tip.
local function EntryCells(e)
    local when = (date and date("%b %d %H:%M", e.t)) or tostring(e.t)
    if e.k == "goal" then
        local up = (e.water + e.food) > 0
        local color = up and "|cffffd040" or "|cff40ff40"
        local function n(v) return v ~= 0 and string.format("%s%+d st|r", color, v) or "" end
        return { when, string.format("%sGoal: %s %s|r", color, e.who, e.why), n(e.water), n(e.food), "" }
    end
    local who = e.who .. (e.class and (" (" .. e.class:lower() .. ")") or "")
    local tip = e.tip and string.format("|cffffffa0%s %s|r", ns.MoneyText(e.money), e.tip) or ""
    return { when, who, e.water > 0 and tostring(e.water) or "", e.food > 0 and tostring(e.food) or "", tip }
end

-- `keep`: keep the scroll position (a mouse wheel turn); otherwise show the newest rows.
function ns.RefreshLedgerPage(page, keep)
    local entries = ns.LedgerEntries()
    local maxOffset = math.max(0, #entries - ROWS)
    if not keep then page.offset = maxOffset end
    page.offset = math.min(math.max(page.offset or maxOffset, 0), maxOffset)
    for r = 1, ROWS do
        local e = entries[page.offset + r]
        local cells = e and EntryCells(e)
        for c = 1, #COLS do page.rows[r][c]:SetText(cells and cells[c] or "") end
    end
    page.empty:SetShown(#entries == 0)
    page.range:SetText(#entries > ROWS and string.format("rows %d-%d of %d (mouse wheel to scroll)", page.offset + 1,
        page.offset + ROWS, #entries) or "")
    for p, period in ipairs(ns.LedgerPeriods()) do
        local s, cells = ns.LedgerSince(period[2]), page.totals[p]
        cells.label:SetText(period[1])
        cells[1]:SetText(tostring(s.water))
        cells[2]:SetText(tostring(s.food))
        cells[3]:SetText(ns.MoneyText(s.tips.water))
        cells[4]:SetText(ns.MoneyText(s.tips.port))
        cells[5]:SetText(ns.MoneyText(s.tips.other))
    end
end
