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

-- Robux ids (Creator Dashboard, docs/URUNLER.md). 0 = not created yet: the button shows
-- "coming soon" and no purchase is attempted. Keys match Shared.Products.
Config.ProductIds = {
	GalaxyHat = 3740180024,
	GalaxyCape = 3740180048,
	GalaxyAura = 3740180069,
	GalaxyTrail = 3740180035,
	GalaxyMix = 3740180085,
	RainbowHat = 0,
	RainbowCape = 0,
	RainbowAura = 0,
	RainbowTrail = 0,
	RainbowMix = 0,
	SlimeHat = 0,
	SlimeCape = 0,
	SlimeAura = 0,
	SlimeTrail = 0,
	SlimeMix = 0,
	GalaxySet = 3740180105,
	RainbowSet = 0,
	SlimeSet = 0,
	-- Winter Mix (G18f): Frost set, on sale only during the event; created on the Dashboard.
	FrostHat = 0,
	FrostCape = 0,
	FrostAura = 0,
	FrostTrail = 0,
	FrostMix = 0,
	FrostSet = 0,
	IngredientPack = 3740180007,
} :: { [string]: number }
Config.GamePassIds = {
	QuickBrew = 2108396252,
} :: { [string]: number }
Config.PURCHASE_HISTORY = 150 -- processed PurchaseIds kept per profile (receipt idempotency)

-- Timed events (G18a, Shared.Events): UTC dates { year, month, day }; end is exclusive.
Config.EventDates = {
	WinterMix = { start = { 2026, 12, 19 }, stop = { 2027, 1, 7 } },
} :: { [string]: { start: { number }, stop: { number } } }
-- Studio only: an event id to turn on regardless of the date (also the "ForceEvent" attribute on
-- workspace, which wins). Never honoured on live servers.
Config.ForceEvent = ""

-- Remote names (server creates them in ReplicatedStorage.Remotes)
Config.Remotes = {
	-- client -> server
	CollectIngredient = "CollectIngredient",
	BuyIngredient = "BuyIngredient",
	Brew = "Brew",
	SellResult = "SellResult",
	Equip = "Equip", -- (slot, itemId | "") put an owned item into its slot, or empty the slot
	RequestState = "RequestState",
	SetVolume = "SetVolume", -- (slider name, 0-1) from the settings panel
	BreakEgg = "BreakEgg", -- one hit on the player's own Mystery Egg
	IntroSeen = "IntroSeen", -- the first-visit tour finished or was skipped
	CollectSecret = "CollectSecret", -- (elementId) at a Hidden Discovery Spot
	BuyCosmetic = "BuyCosmetic", -- (itemId) a coin-priced boutique item
	SetReduceEffects = "SetReduceEffects", -- (boolean) settings panel
	BoutiqueEvent = "BoutiqueEvent", -- (stepName, itemId?) analytics only: opened / tried / purchase started
	BuyUpgrade = "BuyUpgrade", -- (kind) next tier of a cauldron upgrade for coins (G16)
	ClaimDaily = "ClaimDaily", -- () take today's daily gift at the gift box / Kar Dede (G18d)
	CollectSnow = "CollectSnow", -- (pileId) take from a snow pile: a Snowflake and snowballs (G18e)
	ThrowSnowball = "ThrowSnowball", -- (dx, dy, dz) throw one snowball that way (G18e)
	SetNoSnowballs = "SetNoSnowballs", -- (boolean) settings: snowballs pass through me (G18e)
	CollectWinterSecret = "CollectWinterSecret", -- (secretId) take a hidden Carrot/Coal (G18j)
	GiveSnowballKarDede = "GiveSnowballKarDede", -- () your snowball makes Kar Dede grow (G18j)
	FeedBuddy = "FeedBuddy", -- () give the following Snow Buddy your snowball (G18j)
	BoardSleigh = "BoardSleigh", -- () get on the sleigh at its stop (G18k)
	LeaveSleigh = "LeaveSleigh", -- () get off the sleigh (G18k)
	GiveKarDede = "GiveKarDede", -- ("bag", slot) | ("result", id) give Kar Dede a gift (G18i)
	-- server -> client
	StateUpdate = "StateUpdate",
	BrewStarted = "BrewStarted", -- {a, b, seconds} so the client can play the mixing show
	BrewResult = "BrewResult",
	Announcement = "Announcement",
	EggBroken = "EggBroken", -- the result inside, sent to the owner when it breaks
	MixNearby = "MixNearby", -- {userId, phase, rarity?} so others hear mixes in 3D
	Notice = "Notice", -- short feedback for one player ("Inventory full!")
	SecretFound = "SecretFound", -- {elementId, first, position} after a Hidden Discovery Spot pickup
	Progress = "Progress", -- PlayerData.ProgressNews: level ups, zones opened, goals done (G16)
	DailyGift = "DailyGift", -- PlayerData.DailyClaim: what today's gift was (the box opening show)
	SnowCollected = "SnowCollected", -- {pileId, cooldown} the pile scatters for this player (G18e)
	WinterSecretTaken = "WinterSecretTaken", -- {secretId, cooldown} it hides for this player (G18j)
	KarDedeGrew = "KarDedeGrew", -- {step} to everyone: Kar Dede reached a new height (G18j)
	KarDedeShow = "KarDedeShow", -- {tier, itemId, userId} to everyone: the gift show (G18i)
	SnowballThrown = "SnowballThrown", -- {from, origin, point, target?} to everyone: the flight and the puff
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
	BuyCosmetic = { capacity = 3, refillPerSecond = 1 },
	SetReduceEffects = { capacity = 3, refillPerSecond = 1 },
	BoutiqueEvent = { capacity = 6, refillPerSecond = 2 },
	BuyUpgrade = { capacity = 2, refillPerSecond = 0.5 },
	ClaimDaily = { capacity = 2, refillPerSecond = 0.2 },
	CollectSnow = { capacity = 3, refillPerSecond = 1 },
	ThrowSnowball = { capacity = 3, refillPerSecond = 1.5 },
	SetNoSnowballs = { capacity = 3, refillPerSecond = 1 },
	GiveKarDede = { capacity = 2, refillPerSecond = 0.5 }, -- one show at a time
	CollectWinterSecret = { capacity = 3, refillPerSecond = 1 },
	FeedBuddy = { capacity = 2, refillPerSecond = 1 },
	BoardSleigh = { capacity = 2, refillPerSecond = 0.5 },
	LeaveSleigh = { capacity = 2, refillPerSecond = 0.5 },
	GiveSnowballKarDede = { capacity = 2, refillPerSecond = 1 },
}

return Config
