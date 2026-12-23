-- A stand-in for LagLens (its API.md, version 2), loaded before the addon (the harness's 2nd argument):
--   node tools/harness.js WaterboyReimagined tools/stub-laglens.lua tools/smoke-laglens.lua
-- Records what the addon reports.
LL_COUNTS, LL_MARKS, LL_TIME, LL_PROVIDERS = {}, {}, {}, {}
LagLens = { API_VERSION = 2 }
function LagLens.Count(addon, key, n) local k = addon .. ":" .. key; LL_COUNTS[k] = (LL_COUNTS[k] or 0) + (n or 1) end
function LagLens.Mark(addon, text) LL_MARKS[#LL_MARKS + 1] = addon .. ": " .. text end
function LagLens.Time(addon, ms) LL_TIME[addon] = (LL_TIME[addon] or 0) + ms end
function LagLens.Provide(addon, fn) LL_PROVIDERS[addon] = fn end
function LagLens.IsRecording() return true end
GetTimePreciseSec = function() return os.clock() end
