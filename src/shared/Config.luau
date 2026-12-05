--!strict
-- Shared tuning values and remote names. Pure data, no Roblox APIs.

local Config = {}

-- Interaction
Config.INTERACT_RANGE = 12 -- studs; shown to the client (prompt distance)
Config.RANGE_TOLERANCE = 6 -- extra studs the server allows for latency

-- Ingredient spawn points
Config.MIN_SPAWNS = 10
Config.SPAWNS_PER_PLAYER = 2
Config.SPAWN_RESPAWN_SECONDS = 5

-- Brewing
Config.BREW_SECONDS = 5
Config.EGG_HINT_AFTER_SECONDS = 60 -- Mystery Egg: stronger hints after this long
Config.CAULDRON_PANEL_RANGE = 10 -- studs from the Mix Computer; the big mix panel opens within this distance

-- Economy
Config.STARTING_COINS = 20

-- Remote names (server creates them in ReplicatedStorage.Remotes)
Config.Remotes = {
	-- client -> server
	CollectIngredient = "CollectIngredient",
	BuyIngredient = "BuyIngredient",
	Brew = "Brew",
	SellResult = "SellResult",
	Equip = "Equip",
	RequestState = "RequestState",
	SetVolume = "SetVolume", -- (slider name, 0-1) from the settings panel
	BreakEgg = "BreakEgg", -- one hit on the player's own Mystery Egg
	IntroSeen = "IntroSeen", -- the first-visit tour finished or was skipped
	CollectSecret = "CollectSecret", -- (elementId) at a Hidden Discovery Spot
	-- server -> client
	StateUpdate = "StateUpdate",
	BrewStarted = "BrewStarted", -- {a, b, seconds} so the client can play the mixing show
	BrewResult = "BrewResult",
	Announcement = "Announcement",
	EggBroken = "EggBroken", -- the result inside, sent to the owner when it breaks
	MixNearby = "MixNearby", -- {userId, phase, rarity?} so others hear mixes in 3D
	Notice = "Notice", -- short feedback for one player ("Inventory full!")
	SecretFound = "SecretFound", -- {elementId, first, position} after a Hidden Discovery Spot pickup
}

-- Rate limits per player per remote: burst capacity and refill tokens per second.
Config.RateLimits = {
	CollectIngredient = { capacity = 5, refillPerSecond = 5 },
	BuyIngredient = { capacity = 5, refillPerSecond = 3 },
	Brew = { capacity = 3, refillPerSecond = 1 },
	SellResult = { capacity = 6, refillPerSecond = 4 },
	Equip = { capacity = 4, refillPerSecond = 2 },
	RequestState = { capacity = 3, refillPerSecond = 0.5 },
	SetVolume = { capacity = 10, refillPerSecond = 4 },
	BreakEgg = { capacity = 3, refillPerSecond = 3 },
	IntroSeen = { capacity = 2, refillPerSecond = 0.2 },
	CollectSecret = { capacity = 3, refillPerSecond = 1 },
}

return Config
