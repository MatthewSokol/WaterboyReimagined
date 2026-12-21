-- Waterboy Reimagined: trimming extra conjured water and food. "Extra" is what's beyond the current loadout
-- (solo, party or raid, with + group's trades, served players and extra rounds counted), including ranks the
-- loadout doesn't use at all. Each press deletes one part-filled stack: never a full one, never one that would
-- take that item below what the loadout keeps or what Make extra made on purpose (even once extra mode ends),
-- never a mana gem, and only Waterboy's own conjured items. Ways to trim:
--   - the Waterboy macro, with "Trim extras on macro press" on (General tab, /wbr trim on): once the loadout is
--     complete, a press trims instead of saying so;
--   - the Trim button (Loadouts tab), /click WaterboyReimaginedTrim in a macro (/wbr trim macro makes one) and
--     its keybinding;
--   - /wbr trim.
-- Deleting needs a key press or click (one stack per press), and never happens in combat or with a trade open.

local ADDON_NAME, ns = ...

local ItemCount = (C_Item and C_Item.GetItemCount) or GetItemCount
local TRIM_BUTTON = "WaterboyReimaginedTrim"
local TRIM_MACRO = "Waterboy Trim"

function ns.TrimOnPress() return ns.DB() and ns.DB().trimOnPress and true or false end
function ns.SetTrimOnPress(on)
    ns.DB().trimOnPress = on and true or nil
    ns.Print("Trim extras on macro press: " .. (on and "on" or "off") .. ".")
end

-- Why nothing can be trimmed right now, or nil.
local function Blocked()
    if InCombatLockdown() then return "not in combat" end
    if TradeFrame and TradeFrame:IsShown() then return "not with a trade open" end
    if UnitCastingInfo and UnitCastingInfo("player") then return "not while casting" end
    if CursorHasItem and CursorHasItem() then return "your cursor is holding something" end
end

-- The stack to delete: a part stack whose whole count is extra. Ranks the loadout doesn't use come first, then
-- the smallest. Returns { bag, slot, id, count } or nil, and the group.
function ns.TrimPlan()
    local need, group = ns.CurrentNeed()
    local best
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            local item = id and ns.ITEMS[id]
            if item and item.kind ~= "gem" and not info.isLocked then
                local keep = math.max(need[id] or 0, ns.ExtraKept(id))
                if info.stackCount < ns.StackSize(id) and info.stackCount <= ItemCount(id) - keep then
                    local unused = keep == 0
                    if not best or (unused and not best.unused)
                        or (unused == best.unused and info.stackCount < best.count) then
                        best = { bag = bag, slot = slot, id = id, count = info.stackCount, unused = unused }
                    end
                end
            end
        end
    end
    return best, group
end

-- Delete one extra stack. `quiet`: say nothing when there's nothing to trim (the macro then goes on).
-- Returns true when it deleted something.
function ns.TrimOne(quiet)
    if not ns.IsMage() then if not quiet then ns.Print("Trimming only works on a mage.") end return false end
    local why = Blocked()
    if why then if not quiet then ns.Print("Nothing trimmed: " .. why .. ".") end return false end
    if ns.DemoBlocked("trimming", quiet) then return false end
    local p, group = ns.TrimPlan()
    if not p then
        if not quiet then ns.Print("Nothing to trim: no part stack of water or food is beyond your " .. group .. " loadout. Full stacks and what Make extra made stay.") end
        return false
    end
    C_Container.PickupContainerItem(p.bag, p.slot)
    local kind, cursorID = GetCursorInfo()
    if kind ~= "item" or cursorID ~= p.id then ClearCursor(); return false end -- not what we picked: leave it
    DeleteCursorItem()
    ns.LagMark("trimmed a stack")
    ns.Print(string.format("Trimmed: deleted %d %s, beyond your %s loadout%s.", p.count, ns.NAMES[p.id] or "?",
        group, p.unused and " (a rank it doesn't use)" or ""))
    ns.Journal("trim", true, string.format("%s rank %d, %d", ns.ITEMS[p.id].kind, ns.ITEMS[p.id].rank, p.count))
    return true
end

-- /wbr trim [on | off | macro]
function ns.TrimSlash(args)
    local want = args[2] and args[2]:lower()
    if want == "on" or want == "off" then ns.SetTrimOnPress(want == "on"); if ns.RefreshConfig then ns.RefreshConfig() end
    elseif want == "macro" then ns.MakeTrimMacro()
    else ns.TrimOne(false) end
end

-- The Trim button: /click WaterboyReimaginedTrim, the Trim macro and the keybinding all click it.
local btn = CreateFrame("Button", TRIM_BUTTON, UIParent)
btn:RegisterForClicks("AnyUp") -- one delete per key press, on the way up
btn:SetScript("OnClick", function() ns.TrimOne(false) end)
_G["BINDING_NAME_CLICK " .. TRIM_BUTTON .. ":LeftButton"] = "Trim extra water and food (one stack per press)"

-- The account macro "Waterboy Trim" on the cursor.
function ns.MakeTrimMacro()
    if InCombatLockdown() then ns.Print("Can't make macros in combat."); return end
    if ns.DemoBlocked("making the macro") then return end
    local body = "/click " .. TRIM_BUTTON
    local idx = GetMacroIndexByName(TRIM_MACRO)
    if idx == 0 then
        if GetNumMacros() >= (MAX_ACCOUNT_MACROS or 120) then ns.Print("No free account macro slots."); return end
        idx = CreateMacro(TRIM_MACRO, "INV_Misc_Bag_10", body, nil)
    else
        EditMacro(idx, TRIM_MACRO, nil, body)
    end
    PickupMacro(idx)
    ns.Print("The \"" .. TRIM_MACRO .. "\" macro is on your cursor: each press deletes one extra part stack of water or food.")
end
