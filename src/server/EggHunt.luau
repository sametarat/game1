--!strict
-- Mystery Egg hunt rules (G10k). Pure, tested with Lune. A first-time Rare or Epic discovery does
-- not open at the cauldron: it flies as an egg to a hide spot in the zone of one of its
-- ingredients, and the player has to find it and break it (3 hits) to get the result.
-- The server decides where it lands and what is inside; clients only get the position.

local Catalog: typeof(require(game.ReplicatedStorage.Shared.Catalog)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Catalog)
	else (require :: any)("../shared/Catalog")
local MapLayout: typeof(require(game.ReplicatedStorage.Shared.MapLayout)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.MapLayout)
	else (require :: any)("../shared/MapLayout")

local EggHunt = {}

EggHunt.HITS_TO_BREAK = 3
EggHunt.EXPIRE_SECONDS = 10 * 60 -- an egg older than this opens by itself on rejoin
EggHunt.HINT_AFTER_SECONDS = 60 -- stronger hints after this long

export type PendingEgg = {
	resultId: string,
	recipeKey: string,
	zone: number,
	spot: number,
	createdAt: number, -- os.time()
}

-- Only first-time Rare and Epic discoveries become eggs (never the very first mix: onboarding).
function EggHunt.isEligible(resultId: string, isNewDiscovery: boolean, mixesBefore: number): boolean
	local info = Catalog.Results[resultId]
	if not info or not isNewDiscovery or mixesBefore < 1 then
		return false
	end
	return info.rarity == "Rare" or info.rarity == "Epic"
end

-- Zone indexes where one of the recipe's ingredients grows.
function EggHunt.zonesFor(recipeKey: string): { number }
	local a, b = Catalog.parseKey(recipeKey)
	local zones = {}
	for index, zone in MapLayout.Zones do
		for _, id in zone.ingredients do
			if id == a or id == b then
				table.insert(zones, index)
				break
			end
		end
	end
	return zones
end

-- Picks the landing zone and hide spot from two random numbers in [0, 1).
function EggHunt.pickSpot(recipeKey: string, rollZone: number, rollSpot: number): (number, number)
	local zones = EggHunt.zonesFor(recipeKey)
	if #zones == 0 then
		zones = { 1 }
	end
	local zone = zones[math.clamp(math.floor(rollZone * #zones) + 1, 1, #zones)]
	local spot = math.clamp(math.floor(rollSpot * MapLayout.EGG_SPOT_COUNT) + 1, 1, MapLayout.EGG_SPOT_COUNT)
	return zone, spot
end

function EggHunt.positionOf(egg: PendingEgg): (number, number)
	return MapLayout.getEggSpot(egg.zone, egg.spot)
end

function EggHunt.isExpired(egg: PendingEgg, now: number): boolean
	return now - egg.createdAt > EggHunt.EXPIRE_SECONDS
end

-- True when `value` is a well-formed pending egg (save data can be old or edited).
function EggHunt.isValid(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local egg = value :: { [string]: any }
	if not Catalog.isResult(egg.resultId) or type(egg.recipeKey) ~= "string" then
		return false
	end
	if type(egg.zone) ~= "number" or egg.zone % 1 ~= 0 or egg.zone < 1 or egg.zone > #MapLayout.Zones then
		return false
	end
	if type(egg.spot) ~= "number" or egg.spot % 1 ~= 0 or egg.spot < 1 or egg.spot > MapLayout.EGG_SPOT_COUNT then
		return false
	end
	return type(egg.createdAt) == "number" and egg.createdAt == egg.createdAt
end

return EggHunt
