-- Trim (Trim.lua): delete one stack of extra conjured water or food per press, never below the loadout, never a
-- gem; unused ranks first, then the smallest stack. Bags are modelled here: BAGS[slot] = { id, count } in bag 0.
FIRE("ADDON_LOADED", "WaterboyReimagined")
FIRE("PLAYER_LOGIN")
FIRE("SPELLS_CHANGED")
local function check(ok, label) print((ok and "ok " or "ERROR: ") .. label) end
local W, F = NS.Resolve("water1"), NS.Resolve("food1")
local W2 -- a lower water rank than W
for id, item in pairs(NS.ITEMS) do
  if item.kind == "water" and item.rank < NS.ITEMS[W].rank and (not W2 or item.rank > NS.ITEMS[W2].rank) then W2 = id end
end
local GEM
for id, item in pairs(NS.ITEMS) do if item.kind == "gem" then GEM = id; break end end

local BAGS, cursor, deleted = {}, nil, {}
local function recount()
  STUB_ITEMS = {}
  for _, s in pairs(BAGS) do STUB_ITEMS[s.id] = (STUB_ITEMS[s.id] or 0) + s.count end
end
local function fill(list) BAGS = {}; for i, s in ipairs(list) do BAGS[i] = { id = s[1], count = s[2] } end; recount() end
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end
C_Container.GetContainerItemInfo = function(bag, slot)
  local s = bag == 0 and BAGS[slot]
  return s and { itemID = s.id, stackCount = s.count, isLocked = false } or nil
end
C_Container.PickupContainerItem = function(bag, slot) cursor = bag == 0 and slot or nil end
GetCursorInfo = function() local s = cursor and BAGS[cursor]; if s then return "item", s.id end end
CursorHasItem = function() return cursor ~= nil end
ClearCursor = function() cursor = nil end
DeleteCursorItem = function()
  if cursor and BAGS[cursor] then deleted[#deleted + 1] = BAGS[cursor].id .. "x" .. BAGS[cursor].count; BAGS[cursor] = nil end
  cursor = nil; recount()
end

for _, g in ipairs(NS.LOADOUT_GROUPS) do NS.Profile("default").loadouts[g].counts.gem1 = 0; NS.Profile("default").loadouts[g].counts.gem2 = 0 end
-- solo keeps 2 water stacks (40) and 1 food (20). Bags: 3 full water + a part stack of 5, 1 food, a lower water
-- rank, a gem
fill({ { W, 20 }, { W, 20 }, { W, 20 }, { W, 5 }, { F, 20 }, { W2, 20 }, { GEM, 1 } })
local function trim() CALL("/wbr trim", SlashCmdList.WATERBOYREIMAGINED, "trim") end
trim()
check(deleted[1] == W2 .. "x20", "first: the rank the loadout doesn't use (" .. tostring(deleted[1]) .. ")")
trim()
check(deleted[2] == W .. "x5", "then the smallest extra stack: the part stack of 5 (" .. tostring(deleted[2]) .. ")")
trim()
check(deleted[3] == W .. "x20", "then a full extra water stack (" .. tostring(deleted[3]) .. ")")
trim()
check(#deleted == 3 and STUB_ITEMS[W] == 40 and STUB_ITEMS[F] == 20 and STUB_ITEMS[GEM] == 1,
  "then nothing: 40 water and 20 food kept, the gem never touched")

-- never splits: 50 water with a loadout of 40 has 10 extra, but every stack is 20
fill({ { W, 20 }, { W, 20 }, { W, 10 }, { F, 20 } })
trim()
check(#deleted == 4 and deleted[4] == W .. "x10", "a part stack of 10 that's all extra goes")
fill({ { W, 20 }, { W, 15 }, { W, 15 }, { F, 20 } })
trim()
check(#deleted == 4, "50 water as 20+15+15 with 40 kept: no single stack is all extra, nothing deleted")

-- not with a trade open
fill({ { W, 20 }, { W, 20 }, { W, 20 }, { F, 20 } })
TradeFrame = CreateFrame("Frame", "TradeFrame"); TradeFrame:Show()
trim()
check(#deleted == 4, "a trade open: nothing deleted")
TradeFrame:Hide()

-- the Trim button (its macro and keybinding click it)
CALL("Trim button", rawget(WaterboyReimaginedTrim, "__s_OnClick"), WaterboyReimaginedTrim)
check(#deleted == 5, "the Trim button deletes one extra stack")

-- Trim extras on macro press: once the loadout is complete, a macro press trims instead
fill({ { W, 20 }, { W, 20 }, { W, 20 }, { F, 20 } })
STUB_TIME = (STUB_TIME or 100) + 10
local function press() CALL("press", rawget(WaterboyReimaginedConjure, "__s_PreClick"), WaterboyReimaginedConjure, "LeftButton", false); STUB_TIME = STUB_TIME + 1 end
press()
check(#deleted == 5, "trim on press off: a complete press deletes nothing")
CALL("/wbr trim on", SlashCmdList.WATERBOYREIMAGINED, "trim on")
check(NS.TrimOnPress(), "/wbr trim on")
press()
check(#deleted == 6 and STUB_ITEMS[W] == 40, "trim on press: the press deleted the extra water stack")
press()
check(#deleted == 6, "nothing extra left: the press says Loadout complete as before")
CALL("/wbr trim off", SlashCmdList.WATERBOYREIMAGINED, "trim off")
CALL("/wbr trim macro", SlashCmdList.WATERBOYREIMAGINED, "trim macro")
CALL("open the Loadouts tab", NS.OpenLoadouts, nil)
local tm = WaterboyReimaginedConfig.loadouts.trimMacro
check(tm ~= nil, "the Loadouts tab has a Trim macro button")
CALL("Trim macro button", rawget(tm, "__s_OnClick"), tm)
check(not NS.TrimOnPress(), "/wbr trim off")
