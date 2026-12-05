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

-- The map's zones in index order (MapLayout.Zones), for callers that only have EggHunt.
function EggHunt.zoneList(): { { id: string } }
	return MapLayout.Zones :: any
end

-- Zone indexes where one of the recipe's ingredients grows. A recipe of event ingredients only
-- (Carrot + Coal, G18j) can land in any zone.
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
	if #zones == 0 and Catalog.parseKey(recipeKey) then
		for index in MapLayout.Zones do
			table.insert(zones, index)
		end
	end
	return zones
end

-- Key of a hide spot in the `occupied` sets ("zone:spot").
function EggHunt.spotKey(zone: number, spot: number): string
	return zone .. ":" .. spot
end

-- First free spot in `zone`, starting at `spot` and going round; nil when the zone is full.
local function freeIn(zone: number, spot: number, occupied: { [string]: boolean }): number?
	for k = 0, MapLayout.EGG_SPOT_COUNT - 1 do
		local candidate = (spot - 1 + k) % MapLayout.EGG_SPOT_COUNT + 1
		if not occupied[EggHunt.spotKey(zone, candidate)] then
			return candidate
		end
	end
	return nil
end

-- Picks the landing zone and hide spot from two random numbers in [0, 1), skipping spots where
-- another player's egg already lies (`occupied`). If every spot is taken it shares one.
-- `open` (zone index -> true) keeps eggs out of zones the player has not opened yet (G16):
-- when none of the recipe's zones is open, any open zone is used.
function EggHunt.pickSpot(
	recipeKey: string,
	rollZone: number,
	rollSpot: number,
	occupied: { [string]: boolean }?,
	open: { [number]: boolean }?
): (number, number)
	local zones = EggHunt.zonesFor(recipeKey)
	if open then
		local allowed = {}
		for _, zone in zones do
			if open[zone] then
				table.insert(allowed, zone)
			end
		end
		if #allowed == 0 then
			for index in MapLayout.Zones do
				if open[index] then
					table.insert(allowed, index)
				end
			end
		end
		if #allowed > 0 then
			zones = allowed
		end
	end
	if #zones == 0 then
		zones = { 1 }
	end
	local first = math.clamp(math.floor(rollZone * #zones) + 1, 1, #zones)
	local spot = math.clamp(math.floor(rollSpot * MapLayout.EGG_SPOT_COUNT) + 1, 1, MapLayout.EGG_SPOT_COUNT)
	local taken = occupied or {}
	for k = 0, #zones - 1 do
		local zone = zones[(first - 1 + k) % #zones + 1]
		local free = freeIn(zone, spot, taken)
		if free then
			return zone, free
		end
	end
	return zones[first], spot
end

-- A free spot in the same zone for an egg that lands again (rejoin); its own spot if free or
-- if the zone is full.
function EggHunt.relocate(egg: PendingEgg, occupied: { [string]: boolean }): number
	return freeIn(egg.zone, egg.spot, occupied) or egg.spot
end

-- Seconds until the egg opens by itself (also during the session, so nobody stays stuck).
function EggHunt.secondsLeft(egg: PendingEgg, now: number): number
	return math.max(0, egg.createdAt + EggHunt.EXPIRE_SECONDS - now)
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
