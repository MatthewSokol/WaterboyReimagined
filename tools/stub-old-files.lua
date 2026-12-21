-- A player who updated while the game ran and only typed /reload: the game still has the old .toc's file list,
-- so files new in this build don't load until a restart. Every call into them from older files must be safe.
--   node tools/harness.js WaterboyReimagined tools/stub-old-files.lua tools/smoke.lua
HARNESS_SKIP = "LagLens.lua"
