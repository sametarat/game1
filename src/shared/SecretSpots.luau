--!strict
-- Hidden Discovery Spots: every zone hides its own special element at one of a few hand-picked,
-- safe and reachable candidate spots. The server places each element on a random candidate and
-- moves it to a different one every 15 minutes (a per-server seed, so servers differ). Each
-- player can collect from every spot once (personal: one player's pickup never removes it for
-- anyone else); no daily limit. Pure data and rules, no Roblox APIs; tested with Lune.
--
-- Candidates are listed per element under their zone id, so a new zone only adds its own block
-- (see docs/TASARIM.md, "Gizli Keşif Noktaları").

local MapLayout = if script then require(script.Parent.MapLayout) else require("./MapLayout")

local SecretSpots = {}

SecretSpots.ROTATION_SECONDS = 15 * 60
SecretSpots.HOVER = 1.6 -- studs above the ground (or cloud top) the element floats
SecretSpots.HINT_RANGE = 28 -- studs: within this the client plays the soft sparkle sound

export type Element = {
	id: string,
	zone: string, -- zone id (MapLayout.Zones), "ToyMarket" for the Cloud Steps
	catalyst: string, -- transformation catalyst it stands for (design 4.8): Water, Light, Fire, Nature, Ice
	candidates: { { number } }, -- world {x, y, z}
}

-- Zone-local (s, f) spots, picked by hand: clear of spawn slots, decor, egg spots and the path
-- (checked in tests/secretspots.spec.luau).
local function zoneSpots(zoneId: string, list: { { number } }): { { number } }
	local zoneIndex = 0
	for i, zone in MapLayout.Zones do
		if zone.id == zoneId then
			zoneIndex = i
		end
	end
	assert(zoneIndex > 0, "unknown zone " .. zoneId)
	local out = {}
	for _, sf in list do
		local x, z = MapLayout.toWorld(zoneIndex, sf[1], sf[2])
		table.insert(out, { x, MapLayout.ZONE_FLOOR_TOP + SecretSpots.HOVER, z })
	end
	return out
end

-- On top of the Cloud Steps (all but the two lowest ends).
local function cloudSpots(): { { number } }
	local out = {}
	for i, step in MapLayout.CLOUD_STEPS do
		if i > 1 and i < #MapLayout.CLOUD_STEPS then
			table.insert(out, { step[1], step[2] + SecretSpots.HOVER, step[3] })
		end
	end
	return out
end

-- In the order the Map page shows them.
SecretSpots.Elements = {
	{
		id = "Pearl",
		zone = "Ocean",
		catalyst = "Water",
		-- The sandy front and the far sides, by the water.
		candidates = zoneSpots(
			"Ocean",
			{ { -6, -20 }, { 6, -20 }, { -4, -8 }, { 4, -8 }, { -24, 0 }, { 24, 0 }, { -17, -3 } }
		),
	},
	{
		id = "RainbowDust",
		zone = "Ocean",
		catalyst = "Light",
		-- The back half, under the rainbow arch.
		candidates = zoneSpots(
			"Ocean",
			{ { -8, 6 }, { 8, 6 }, { 0, 12 }, { -16, 10 }, { 16, 10 }, { -7, 21 }, { 7, 21 } }
		),
	},
	{
		id = "LavaCrystal",
		zone = "Volcano",
		catalyst = "Fire",
		-- Never near the lava pool in the centre: at least 8 studs from it.
		candidates = zoneSpots(
			"Volcano",
			{ { -6, -20 }, { 6, -20 }, { -17, -3 }, { 17, -3 }, { -16, 10 }, { 16, 10 }, { -7, 21 }, { 7, 21 } }
		),
	},
	{
		id = "SlimeCore",
		zone = "SlimeLab",
		catalyst = "Nature",
		candidates = zoneSpots(
			"SlimeLab",
			{ { -6, -20 }, { 6, -20 }, { -8, 6 }, { 8, 6 }, { 0, 12 }, { -24, 0 }, { 24, 0 }, { -4, -8 } }
		),
	},
	{
		id = "CloudPuff",
		zone = "ToyMarket",
		catalyst = "Ice",
		candidates = cloudSpots(),
	},
} :: { Element }

local byId: { [string]: Element } = {}
for _, element in SecretSpots.Elements do
	byId[element.id] = element
end

function SecretSpots.get(elementId: unknown): Element?
	return if type(elementId) == "string" then byId[elementId] else nil
end

-- Zone ids that hide at least one element, in Map page order (the zone list order).
function SecretSpots.zones(): { string }
	local list = {}
	for _, zone in MapLayout.Zones do
		for _, element in SecretSpots.Elements do
			if element.zone == zone.id then
				table.insert(list, zone.id)
				break
			end
		end
	end
	return list
end

------------------------------------------------------------------ randomness

-- Small deterministic generator (Park-Miller), so tests can fix the seed. Returns numbers in [0, 1).
function SecretSpots.newRandom(seed: number): () -> number
	local state = math.floor(math.abs(seed)) % 2147483646 + 1
	return function()
		state = (state * 48271) % 2147483647
		return (state - 1) / 2147483646
	end
end

-- A candidate index from `count` candidates; never `previous` again when there is a choice.
function SecretSpots.pickNext(count: number, previous: number?, roll: number): number
	if count <= 1 then
		return 1
	end
	local choices = if previous then count - 1 else count
	local index = math.clamp(math.floor(math.clamp(roll, 0, 0.999999) * choices) + 1, 1, choices)
	if previous and index >= previous then
		index += 1
	end
	return index
end

------------------------------------------------------------------ rotation (server)

export type Rotation = {
	random: () -> number,
	current: { [string]: number }, -- element id -> candidate index
	nextAt: number, -- time of the next move
}

function SecretSpots.newRotation(seed: number, now: number): Rotation
	local random = SecretSpots.newRandom(seed)
	local current = {}
	for _, element in SecretSpots.Elements do
		current[element.id] = SecretSpots.pickNext(#element.candidates, nil, random())
	end
	return { random = random, current = current, nextAt = now + SecretSpots.ROTATION_SECONDS }
end

-- Moves every element to another candidate once its 15 minutes are up. Returns the moved ids
-- (empty when it is not time yet). A long stall moves once and restarts the clock.
function SecretSpots.advance(rotation: Rotation, now: number): { string }
	local moved = {}
	if now < rotation.nextAt then
		return moved
	end
	for _, element in SecretSpots.Elements do
		local previous = rotation.current[element.id]
		rotation.current[element.id] = SecretSpots.pickNext(#element.candidates, previous, rotation.random())
		table.insert(moved, element.id)
	end
	rotation.nextAt += SecretSpots.ROTATION_SECONDS
	if rotation.nextAt <= now then
		rotation.nextAt = now + SecretSpots.ROTATION_SECONDS
	end
	return moved
end

-- World position {x, y, z} of an element at a candidate.
function SecretSpots.position(elementId: string, index: number): { number }?
	local element = byId[elementId]
	return if element then element.candidates[index] else nil
end

------------------------------------------------------------------ personal collection (save data)

-- Save key of one spot: "Pearl:3".
function SecretSpots.spotKey(elementId: string, index: number): string
	return elementId .. ":" .. index
end

function SecretSpots.isSpotKey(value: unknown): boolean
	if type(value) ~= "string" then
		return false
	end
	local id, n = string.match(value, "^(%a+):(%d+)$")
	local element = id and byId[id]
	local index = tonumber(n)
	return element ~= nil and index ~= nil and index >= 1 and index <= #element.candidates
end

-- Cleaned copy of saved spots.
function SecretSpots.sanitize(value: unknown): { [string]: boolean }
	local out = {}
	if type(value) == "table" then
		for key, flag in value :: { [any]: any } do
			if flag == true and SecretSpots.isSpotKey(key) then
				out[key] = true
			end
		end
	end
	return out
end

-- Element types the player has found at least once.
function SecretSpots.foundTypes(spots: { [string]: boolean }): { [string]: boolean }
	local found = {}
	for key in spots do
		local id = string.match(key, "^(%a+):")
		if id and byId[id] then
			found[id] = true
		end
	end
	return found
end

function SecretSpots.isZoneComplete(spots: { [string]: boolean }, zoneId: string): boolean
	local found = SecretSpots.foundTypes(spots)
	local any = false
	for _, element in SecretSpots.Elements do
		if element.zone == zoneId then
			any = true
			if not found[element.id] then
				return false
			end
		end
	end
	return any
end

export type CollectResult = {
	key: string,
	firstOfType: boolean, -- first time this player finds this element at all
	zoneCompleted: string?, -- zone id whose element types are now all found
}

-- Records a pickup of `elementId` at candidate `index` (the server passes the current index).
function SecretSpots.collect(
	spots: { [string]: boolean },
	elementId: unknown,
	index: unknown
): (CollectResult?, string?)
	local element = SecretSpots.get(elementId)
	if not element or type(index) ~= "number" then
		return nil, "InvalidSecret"
	end
	local key = SecretSpots.spotKey(element.id, index :: number)
	if not SecretSpots.isSpotKey(key) then
		return nil, "InvalidSecret"
	end
	if spots[key] then
		return nil, "AlreadyCollected"
	end
	local firstOfType = not SecretSpots.foundTypes(spots)[element.id]
	local wasComplete = SecretSpots.isZoneComplete(spots, element.zone)
	spots[key] = true
	local nowComplete = SecretSpots.isZoneComplete(spots, element.zone)
	return {
		key = key,
		firstOfType = firstOfType,
		zoneCompleted = if nowComplete and not wasComplete then element.zone else nil,
	},
		nil
end

------------------------------------------------------------------ Map page

export type MapZone = {
	zone: string,
	elements: { { id: string, found: boolean } }, -- types only, never spot positions
	found: number,
	total: number,
	complete: boolean,
}

function SecretSpots.mapSummary(spots: { [string]: boolean }): { MapZone }
	local found = SecretSpots.foundTypes(spots)
	local out = {}
	for _, zoneId in SecretSpots.zones() do
		local entry: MapZone = { zone = zoneId, elements = {}, found = 0, total = 0, complete = false }
		for _, element in SecretSpots.Elements do
			if element.zone == zoneId then
				local isFound = found[element.id] == true
				table.insert(entry.elements, { id = element.id, found = isFound })
				entry.total += 1
				if isFound then
					entry.found += 1
				end
			end
		end
		entry.complete = entry.found == entry.total
		table.insert(out, entry)
	end
	return out
end

------------------------------------------------------------------ pet hook

-- The nearest placed element to a position (for the pet's "look and hop" hint later).
-- `placed` maps element id -> world {x, y, z}. Returns (elementId, distance) or nil.
function SecretSpots.nearest(position: { number }, placed: { [string]: { number } }): (string?, number)
	local bestId, best = nil, math.huge
	for id, p in placed do
		local d = math.sqrt((p[1] - position[1]) ^ 2 + (p[2] - position[2]) ^ 2 + (p[3] - position[3]) ^ 2)
		if d < best then
			bestId, best = id, d
		end
	end
	return bestId, best
end

return SecretSpots
