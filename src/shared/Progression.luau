--!strict
-- Progression rules (G16): zone locks, Mixer Level, upgrades and Shiny results. Pure, tested
-- with Lune; shared so the client can show the same numbers the server enforces. Goals live in
-- Server.Goals (they need the secret recipe table). Design: docs/TASARIM.md "İlerleme".

local Zones = if script then require(script.Parent.Zones) else require("./Zones")
local Products = if script then require(script.Parent.Products) else require("./Products")

local Progression = {}

-------------------------------------------------------------------------------- zone locks
Progression.START_ZONE = "ToyMarket"
-- Discoveries needed to open each zone (ToyMarket and the plaza are open from the start).
-- Flow tuning (G16b, tests/ProgressSim): the median new player opens Slime Lab at ~1.3 min,
-- the Ocean at ~6 min and the Volcano at ~18 min of their first session.
Progression.ZONE_UNLOCKS = { ToyMarket = 0, SlimeLab = 2, Ocean = 4, Volcano = 9 } :: { [string]: number }
-- ...or this Mixer Level, whichever comes first (G16b "two ways"): a child who finds few
-- recipes still gets XP from every mix and opens the gate in the end.
Progression.ZONE_LEVELS = { SlimeLab = 2, Ocean = 4, Volcano = 6 } :: { [string]: number }
-- Guest entry (G16b): near a friend who has the zone open, you may walk in (not collect).
Progression.GUEST_RANGE = 30
-- Until this zone opens, a Gloop or a known result is turned into a new recipe (help for the
-- first lock; PlayerData.finishBrew).
Progression.FIRST_LOCK = "SlimeLab"
-- The order zones open in (by threshold).
Progression.ZONE_ORDER = { "ToyMarket", "SlimeLab", "Ocean", "Volcano" }

local ingredientZone: { [string]: string } = {}
for _, zone in Zones.list do
	for _, id in zone.ingredients do
		ingredientZone[id] = zone.id
	end
	for _, secret in zone.secrets do
		ingredientZone[secret.id] = zone.id
	end
end

-- The zone an ingredient or special element comes from (nil: from nowhere in particular,
-- e.g. an event ingredient; those are never locked by zone).
function Progression.zoneOfIngredient(id: string): string?
	return ingredientZone[id]
end

-- Does this many discoveries or this Mixer Level open `zone`?
function Progression.reaches(zone: string, discoveries: number, level: number?): boolean
	local need = Progression.ZONE_UNLOCKS[zone]
	if need == nil then
		return true
	end
	local byLevel = Progression.ZONE_LEVELS[zone]
	return discoveries >= need or (level ~= nil and byLevel ~= nil and level >= byLevel)
end

-- Zones whose threshold `discoveries` (or `level`) reaches.
function Progression.eligibleZones(discoveries: number, level: number?): { [string]: boolean }
	local set = {}
	for zone in Progression.ZONE_UNLOCKS do
		if Progression.reaches(zone, discoveries, level) then
			set[zone] = true
		end
	end
	return set
end

-- Adds every zone `discoveries` or `level` now reaches to `unlocked`; returns the new ones, in order.
function Progression.unlockReached(unlocked: { [string]: boolean }, discoveries: number, level: number?): { string }
	local new = {}
	for _, zone in Progression.ZONE_ORDER do
		if not unlocked[zone] and Progression.reaches(zone, discoveries, level) then
			unlocked[zone] = true
			table.insert(new, zone)
		end
	end
	return new
end

function Progression.isZoneOpen(unlocked: { [string]: boolean }, zone: string): boolean
	return unlocked[zone] == true or Progression.ZONE_UNLOCKS[zone] == nil
end

-- May this ingredient be collected / bought / used for a goal with these zones open?
function Progression.isIngredientOpen(id: string, unlocked: { [string]: boolean }): boolean
	local zone = ingredientZone[id]
	return zone == nil or unlocked[zone] == true
end

-- The next zone to open, its discovery threshold and its level threshold (nil when all open).
function Progression.nextLock(unlocked: { [string]: boolean }): (string?, number, number)
	for _, zone in Progression.ZONE_ORDER do
		if not unlocked[zone] then
			return zone, Progression.ZONE_UNLOCKS[zone], Progression.ZONE_LEVELS[zone] or 0
		end
	end
	return nil, 0, 0
end

-------------------------------------------------------------------------------- Mixer Level
Progression.MAX_LEVEL = 30
Progression.XP = { mix = 5, discovery = 40, egg = 25, goal = 30 }
local CURVE_A, CURVE_P = 150, 1.4

-- Total XP needed to reach `level` (level 1 = 0).
function Progression.xpForLevel(level: number): number
	if level <= 1 then
		return 0
	end
	return math.floor(CURVE_A * (level - 1) ^ CURVE_P / 10 + 0.5) * 10
end

function Progression.levelFor(xp: number): number
	local level = 1
	while level < Progression.MAX_LEVEL and xp >= Progression.xpForLevel(level + 1) do
		level += 1
	end
	return level
end

-- (level, xp into this level, xp this level needs); at the top level the bar is full.
function Progression.levelProgress(xp: number): (number, number, number)
	local level = Progression.levelFor(xp)
	if level >= Progression.MAX_LEVEL then
		return level, 1, 1
	end
	local from, to = Progression.xpForLevel(level), Progression.xpForLevel(level + 1)
	return level, xp - from, to - from
end

-- Coins for reaching `level`.
function Progression.levelCoins(level: number): number
	return 20 * level
end

-- Title (Shared.Strings key) by level.
Progression.TITLES = {
	{ level = 1, key = "title.apprentice" },
	{ level = 10, key = "title.cauldronMaster" },
	{ level = 20, key = "title.alchemist" },
	{ level = 30, key = "title.legend" },
}
function Progression.titleFor(level: number): string
	local key = Progression.TITLES[1].key
	for _, t in Progression.TITLES do
		if level >= t.level then
			key = t.key
		end
	end
	return key
end

-- Coin cosmetics that open with the Mixer Level (others: level 1).
Progression.ITEM_LEVEL = {
	StrawHat = 3,
	SkyCape = 4,
	PinkTrail = 5,
	SoftAura = 6,
	BubbleMix = 8,
	StarHat = 10,
} :: { [string]: number }
function Progression.itemLevel(itemId: string): number
	return Progression.ITEM_LEVEL[itemId] or 1
end

-------------------------------------------------------------------------------- upgrades
Progression.BASE_BAG = 10
Progression.UPGRADES = {
	fastMix = { prices = { 300, 900, 2500 }, factors = { 0.9, 0.8, 0.7 } },
	bigBag = { prices = { 500, 1500 }, slots = { 2, 4 } },
}
-- With the Quick Cauldron pass too, a brew never gets shorter than this share of the base time.
Progression.MIN_BREW_FACTOR = 0.5

function Progression.isUpgrade(kind: unknown): boolean
	return kind == "fastMix" or kind == "bigBag"
end

-- Price of the next tier (nil when maxed or unknown).
function Progression.upgradePrice(kind: string, tier: number): number?
	local u = (Progression.UPGRADES :: any)[kind]
	return u and u.prices[tier + 1]
end

function Progression.maxTier(kind: string): number
	local u = (Progression.UPGRADES :: any)[kind]
	return if u then #u.prices else 0
end

-- Share of the base brew time the Quick Cauldron pass leaves (from its speed multiplier).
Progression.PASS_FACTOR = 1 / Products.QUICK_BREW.speedMultiplier

-- Share of the base brew time (1 = normal): the upgrade and the pass, at most halved together.
-- The pass alone reaches the floor, so pass owners cannot buy Fast Mix (PlayerData.buyUpgrade).
function Progression.brewFactor(fastMixTier: number, hasPass: boolean): number
	local upgrade = Progression.UPGRADES.fastMix.factors[fastMixTier] or 1
	return math.max(Progression.MIN_BREW_FACTOR, upgrade * (if hasPass then Progression.PASS_FACTOR else 1))
end

function Progression.bagSize(bigBagTier: number): number
	return Progression.BASE_BAG + (Progression.UPGRADES.bigBag.slots[bigBagTier] or 0)
end
Progression.MAX_BAG = Progression.bagSize(#Progression.UPGRADES.bigBag.slots)

-------------------------------------------------------------------------------- Shiny
Progression.SHINY_CHANCE = 0.1
-- A Shiny happens only for players who found every recipe, on a recipe (never Gloop).
function Progression.isShiny(allFound: boolean, isRecipe: boolean, roll: number): boolean
	return allFound and isRecipe and roll < Progression.SHINY_CHANCE
end

return Progression
