-- Optional reports to LagLens, the lag snapshot recorder (its API.md): what Waterboy was doing in the seconds
-- before a hitch, its state at a snapshot, and the time spent in its tooltip hook, which the game's profiler
-- charges to the game. Without LagLens (or with an older one) every helper does nothing. Counts and plain
-- numbers only: never a player name, an item list or chat text.
local ADDON_NAME, ns = ...

local LL = rawget(_G, "LagLens")
local clock = rawget(_G, "GetTimePreciseSec") -- never debugprofilestart(): it resets every addon's clock

-- key: a constant word of ours ("updates", "items placed"); n: how many (default 1).
function ns.LagCount(key, n) if LL and LL.Count then LL.Count(ADDON_NAME, key, n) end end
-- A rare moment, a few times a minute at most.
function ns.LagMark(text) if LL and LL.Mark then LL.Mark(ADDON_NAME, text) end end
-- t0 = ns.LagClock() before work in a hook on the game's frames, ns.LagTime(t0) after: nil (no timing) when
-- LagLens isn't recording.
function ns.LagClock()
    if LL and LL.Time and clock and (not LL.IsRecording or LL.IsRecording()) then return clock() end
end
function ns.LagTime(t0) if t0 then LL.Time(ADDON_NAME, (clock() - t0) * 1000) end end

-- State at each snapshot and for /laglens api: values Waterboy already keeps, read without scanning.
local function State()
    local db, t = ns.DB(), { mage = ns.IsMage() and true or false, demo = ns.demo ~= nil }
    if ns.LagConjureState then ns.LagConjureState(t) end
    if db then
        t["ledger rows"] = db.ledger and db.ledger.entries and #db.ledger.entries or 0
        t["auto-fill"] = db.enabled and true or false
    end
    return t
end
if LL and LL.Provide then LL.Provide(ADDON_NAME, State) end
ns.LagState = State -- for the smoke test
