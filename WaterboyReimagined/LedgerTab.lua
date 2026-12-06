-- Waterboy Reimagined: the Ledger tab of the settings window (Config.lua builds it through ns.BuildLedgerPage).
-- Two views of the same trades, filtered by where the other player stood (All, Group, Raid, Real ID, Friend,
-- Guild, Others):
--   Trades:    one row per trade (when, where, who, water, food, tip), oldest at the top and the newest at the
--              bottom, scrolled with the mouse wheel.
--   By person: one row per player (trades, where, who, water, food, tips in all), the best tippers first and
--              those who never tipped last.
-- Under it, the totals (same filter) for this session, today and the last 7 days. The data is Ledger.lua's.

local ADDON_NAME, ns = ...

local ROWS, ROW_H, TOP = 14, 15, -74
-- columns: { trades-view header, by-person header, left x, width, justify }
local COLS = {
    { "When", "Trades", 14, 76, "LEFT" },
    { "Where", "Where", 92, 50, "LEFT" },
    { "Who", "Who", 144, 160, "LEFT" },
    { "Water", "Water", 306, 50, "RIGHT" },
    { "Food", "Food", 358, 44, "RIGHT" },
    { "Tip", "Tips", 410, 104, "LEFT" },
}
-- totals columns: { header, right x }
local TOTAL_COLS = { { "Water", 214 }, { "Food", 262 }, { "Water tips", 340 }, { "Port tips", 422 }, { "Other tips", 510 } }
local CAT_COLOR = { party = "|cff80c0ff", raid = "|cffff8040", bnet = "|cff00ccff", friend = "|cff40ff40",
    guild = "|cff40ff80", other = "|cffc0c0c0" }

local function Label(parent, text, template)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
    fs:SetText(text)
    return fs
end

local function Cell(parent, col, y, template)
    local fs = Label(parent, "", template or "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", col[3], y)
    fs:SetWidth(col[4])
    fs:SetJustifyH(col[5])
    fs:SetWordWrap(false)
    return fs
end

local function SmallButton(parent, text, width, x, y, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 20)
    b:SetPoint("TOPLEFT", x, y)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

function ns.BuildLedgerPage(frame)
    local page = CreateFrame("Frame", nil, frame)
    page:SetPoint("TOPLEFT", 6, -26)
    page:SetPoint("BOTTOMRIGHT", -6, 6)
    page:Hide()
    page.view, page.cat = "trades", false -- false: all players
    Label(page, "Ledger", "GameFontNormalLarge"):SetPoint("TOPLEFT", 14, -10)
    page.range = Label(page, "", "GameFontDisableSmall")
    page.range:SetPoint("TOPRIGHT", page, "TOPLEFT", 514, -14)

    -- the filter (where the other player stood), then the view switch
    page.filters = {}
    local x = 14
    local choices = { { nil, "All" } }
    for _, c in ipairs(ns.LEDGER_CATS) do choices[#choices + 1] = c end
    for _, c in ipairs(choices) do
        local key = c[1] or false
        local b = SmallButton(page, c[2], 58, x, -32, function()
            page.cat = key
            ns.RefreshLedgerPage(page)
        end)
        b.cat = key
        page.filters[#page.filters + 1] = b
        x = x + 58
    end
    page.viewButton = SmallButton(page, "By person", 92, 422, -32, function()
        page.view = page.view == "trades" and "people" or "trades"
        ns.RefreshLedgerPage(page)
    end)

    page.headers = {}
    for c, col in ipairs(COLS) do page.headers[c] = Cell(page, col, TOP + 16, "GameFontNormalSmall") end
    page.rows = {}
    for r = 1, ROWS do
        local row = {}
        for c, col in ipairs(COLS) do row[c] = Cell(page, col, TOP - (r - 1) * ROW_H) end
        page.rows[r] = row
    end
    page.empty = Label(page, "", "GameFontDisableSmall")
    page.empty:SetPoint("TOPLEFT", 18, TOP)
    page.empty:SetWidth(490)
    page.empty:SetJustifyH("LEFT")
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
    page.totalsTitle = Label(page, "Totals", "GameFontNormalSmall")
    page.totalsTitle:SetPoint("TOPLEFT", 14, y - 2)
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

local function Where(cat)
    cat = cat or "other"
    return (CAT_COLOR[cat] or "") .. ns.LedgerCatLabel(cat) .. "|r"
end

local function Who(name, class)
    return name .. (class and (" (" .. class:lower() .. ")") or "")
end

local function Count(v) return v > 0 and tostring(v) or "" end

-- One trade's cells; water or food given with no tip says so in red.
local function TradeCells(e)
    local when = (date and date("%b %d %H:%M", e.t)) or tostring(e.t)
    local tip = e.tip and string.format("|cffffffa0%s %s|r", ns.MoneyText(e.money), e.tip)
        or (e.water + e.food > 0 and "|cffff6060no tip|r" or "")
    return { when, Where(e.cat), Who(e.who, e.class), Count(e.water), Count(e.food), tip }
end

-- One player's cells: never tipped in red.
local function PersonCells(p)
    local tips = p.money > 0 and string.format("|cffffffa0%s|r", ns.MoneyText(p.money)) or "|cffff6060none|r"
    return { tostring(p.trades), Where(p.cat), Who(p.who, p.class), Count(p.water), Count(p.food), tips }
end

-- `keep`: keep the scroll position (a mouse wheel turn); otherwise jump to the start of the list (the newest
-- trades, or the best tippers).
function ns.RefreshLedgerPage(page, keep)
    local people, cat = page.view == "people", page.cat or nil
    local list = people and ns.LedgerPeople(cat) or ns.LedgerEntries(cat)
    local maxOffset = math.max(0, #list - ROWS)
    if not keep then page.offset = people and 0 or maxOffset end
    page.offset = math.min(math.max(page.offset or maxOffset, 0), maxOffset)
    for c, col in ipairs(COLS) do page.headers[c]:SetText(people and col[2] or col[1]) end
    for r = 1, ROWS do
        local item = list[page.offset + r]
        local cells = item and (people and PersonCells(item) or TradeCells(item))
        for c = 1, #COLS do page.rows[r][c]:SetText(cells and cells[c] or "") end
    end
    for _, b in ipairs(page.filters) do
        if b.cat == page.cat then b:LockHighlight() else b:UnlockHighlight() end
    end
    page.viewButton:SetText(people and "Trades" or "By person")
    page.empty:SetText(cat and "No trades with these players yet." or "Nothing yet: trades you give water or "
        .. "food in, and the tips you get, show here.")
    page.empty:SetShown(#list == 0)
    page.range:SetText(#list > ROWS and string.format("rows %d-%d of %d (mouse wheel to scroll)", page.offset + 1,
        page.offset + ROWS, #list) or "")
    page.totalsTitle:SetText(cat and ("Totals: " .. ns.LedgerCatLabel(cat)) or "Totals")
    for p, period in ipairs(ns.LedgerPeriods()) do
        local s, cells = ns.LedgerSince(period[2], cat), page.totals[p]
        cells.label:SetText(period[1])
        cells[1]:SetText(tostring(s.water))
        cells[2]:SetText(tostring(s.food))
        cells[3]:SetText(ns.MoneyText(s.tips.water))
        cells[4]:SetText(ns.MoneyText(s.tips.port))
        cells[5]:SetText(ns.MoneyText(s.tips.other))
    end
end
