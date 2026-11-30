-- SavedVariables as Waterboy Reimagined 1.0.0 writes them, made by playing 1.0.0 in the harness: a priest set
-- to 3 water 2 food on the default profile, this mage's own warrior setting and solo loadout (5 water), a player
-- setting (a made-up name), and the old debug switch on. tools/smoke-upgrade.lua loads the current build on it.
WaterboyReimaginedDB = {
	["debug"] = true,
	["enabled"] = true,
	["mages"] = {
		["Aldren Brightwater-Forever"] = {
			["food"] = 7,
			["level"] = 60,
			["name"] = "Aldren Brightwater",
			["water"] = 7,
			["where"] = "PvP Horde",
		},
	},
	["minimap"] = {
	},
	["profiles"] = {
		["Aldren Brightwater-Forever"] = {
			["classes"] = {
				["WARRIOR"] = {
					["slots"] = {
						[1] = "food1",
					},
				},
			},
			["loadouts"] = {
				["solo"] = {
					["counts"] = {
						["food1"] = 1,
						["water1"] = 5,
					},
					["makeup"] = false,
				},
			},
			["players"] = {
			},
		},
		["default"] = {
			["classes"] = {
				["DRUID"] = {
					["slots"] = {
						[1] = "water1",
						[2] = "water1",
						[3] = "water1",
						[4] = "food1",
					},
				},
				["HUNTER"] = {
					["slots"] = {
						[1] = "water1",
						[2] = "water1",
						[3] = "food1",
						[4] = "food1",
					},
				},
				["MAGE"] = {
					["slots"] = {
					},
				},
				["PALADIN"] = {
					["slots"] = {
						[1] = "water1",
						[2] = "water1",
						[3] = "water1",
						[4] = "food1",
					},
				},
				["PRIEST"] = {
					["slots"] = {
						[1] = "water1",
						[2] = "water1",
						[3] = "water1",
						[4] = "food1",
						[5] = "food1",
					},
				},
				["ROGUE"] = {
					["slots"] = {
						[1] = "food1",
						[2] = "food1",
					},
				},
				["SHAMAN"] = {
					["slots"] = {
						[1] = "water1",
						[2] = "water1",
						[3] = "water1",
						[4] = "food1",
					},
				},
				["WARLOCK"] = {
					["slots"] = {
						[1] = "water1",
						[2] = "water1",
						[3] = "food1",
					},
				},
				["WARRIOR"] = {
					["slots"] = {
						[1] = "food1",
						[2] = "food1",
					},
				},
			},
			["loadouts"] = {
				["party"] = {
					["counts"] = {
						["food1"] = 1,
						["water1"] = 2,
					},
					["makeup"] = true,
				},
				["raid"] = {
					["counts"] = {
						["food1"] = 2,
						["water1"] = 8,
						["water2"] = 4,
					},
					["makeup"] = false,
				},
				["solo"] = {
					["counts"] = {
						["food1"] = 1,
						["water1"] = 2,
					},
					["makeup"] = false,
				},
			},
			["players"] = {
				["grimbold"] = {
					["slots"] = {
						[1] = "water1",
						[2] = "food1",
					},
				},
			},
		},
	},
	["version"] = 3,
}
