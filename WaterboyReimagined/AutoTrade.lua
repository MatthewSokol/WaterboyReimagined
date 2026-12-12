-- Waterboy Reimagined: limits on "Fill trades automatically". Both are sub-options of it, on by default:
--   Only for party and raid members: anyone else gets the trade panel (Add to trade) instead.
--   Limit automatic trades per session (N per player, default 1): once you've given someone water or food N
--   times since you logged in, their next trades show the trade panel instead.
-- A /reload keeps the counts; a new login starts them over (the session is the Ledger's).
--
-- Saved: db.autoGroupOnly, db.autoLimit (true/false; nil means on), db.autoLimitCount (nil means 1),
--        db.autoCounts = { session = <login time>, [player] = trades }

local ADDON_NAME, ns = ...

local function DB() return ns.DB() end

function ns.AutoGroupOnly() return DB().autoGroupOnly ~= false end
function ns.SetAutoGroupOnly(on) DB().autoGroupOnly = on and true or false end
function ns.AutoLimitOn() return DB().autoLimit ~= false end
function ns.SetAutoLimitOn(on) DB().autoLimit = on and true or false end
function ns.AutoLimitCount() return math.max(1, math.floor(tonumber(DB().autoLimitCount) or 1)) end
function ns.SetAutoLimitCount(n) DB().autoLimitCount = math.max(1, math.floor(tonumber(n) or 1)) end

-- This session's counts, started over when the session (login) changed.
local function Counts()
    local db = DB()
    local session = ns.LedgerSession and ns.LedgerSession() or 0
    if not db.autoCounts or db.autoCounts.session ~= session then db.autoCounts = { session = session } end
    return db.autoCounts
end

function ns.AutoTradeCount(name) return tonumber(Counts()[name]) or 0 end

-- A completed trade that gave `name` water or food (Served.lua calls this).
function ns.CountAutoTrade(name)
    if not name then return end
    local c = Counts()
    c[name] = (tonumber(c[name]) or 0) + 1
end

-- Why a trade with `unit` ("NPC") named `name` shouldn't be filled automatically, or nil when it may.
function ns.AutoTradeHeldBack(unit, name)
    if ns.AutoGroupOnly() and not (ns.InMyGroup and ns.InMyGroup(unit)) then
        return "not in your party or raid"
    end
    if ns.AutoLimitOn() then
        local n, max = ns.AutoTradeCount(name), ns.AutoLimitCount()
        if n >= max then
            return string.format("already traded %d %s this session", n, n == 1 and "time" or "times")
        end
    end
end
