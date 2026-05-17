--!strict
--[[
	Central tuning knobs. Server modules read these; never trust client copies.
]]

local GameConfig = {
	MAX_CONNECTION_RANGE = 50,
	BASE_CONNECTION_RANGE = 40,
	NORMAL_CONNECTION_RANGE = 15,

	BASE_MAX_TROOPS = 250,
	NORMAL_MAX_TROOPS = 100,
	STARTING_TROOPS_BASE = 25,
	STARTING_TROOPS_NORMAL = 10,

	-- One TroopService tick handles generation + dispatch (no duplicate loops).
	TICK_INTERVAL = 0.25,
	GENERATION_INTERVAL = 1.0,
	TRANSFER_INTERVAL = 0.35,

	-- Reserve troops at source so towers never drain to zero.
	MIN_SOURCE_TROOPS = 2,

	TROOP_VISUAL_SPEED = 28, -- studs/sec along path
	TROOP_VISUAL_SIZE = Vector3.new(1.2, 1.2, 1.2),

	BEAM_WIDTH = 0.35,
	BEAM_CURVE = 0.15, -- slight arc via Beam.CurveSize0/1

	STARTING_COINS = 100,
	COINS_PER_CAPTURE_TICK = 0, -- hook for future passive income

	UPGRADE_COSTS = {
		Defense = { 50, 120, 250 },
		Generator = { 60, 140, 280 },
		Attack = { 70, 160, 300 },
	},

	MAX_UPGRADE_LEVEL = 3,

	-- Rate limits per player (anti-spam / exploit)
	REMOTE_COOLDOWNS = {
		PlaceTower = 0.4,
		PlaceBaseTower = 1.0,
		CreateConnection = 0.25,
		UpgradeTower = 0.5,
	},

	MAX_BASE_TOWERS_PER_PLAYER = 1,
}

return GameConfig
