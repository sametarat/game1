--!strict
-- "Wizard Meadow" map layout as pure data (positions in studs, ground top at y = 0, north is -Z).
-- The server map builder places everything from here, and tests/map.spec.luau checks distances,
-- island bounds and overlaps. See docs/GORSEL.md.

local Zones = if script then require(script.Parent.Zones) else require("./Zones")

local MapLayout = {}

MapLayout.ISLAND_RADIUS = 130
MapLayout.FENCE_RADIUS = 126 -- low railing around the edge
MapLayout.PLAZA_RADIUS = 22 -- compact on purpose: players meet in the middle
MapLayout.PLAZA_HEIGHT = 1.5 -- the plaza is raised; the cauldron stands on it
MapLayout.CAULDRON_RADIUS = 6
-- The Mega Mixer model (Assets.Models.MegaMixer) stands where the cauldron was. Its height is
-- capped so the billboard stays visible over it from the spawn (tests/map.spec); G18s (bigger
-- plaza, billboard moved) lets it grow to the planned giant size.
MapLayout.MIXER_HEIGHT = 7.5
MapLayout.ZONE_DISTANCE = 78 -- zone centre distance from the map centre
MapLayout.ZONE_RADIUS = 28
MapLayout.ZONE_FLOOR_TOP = 0.2
MapLayout.PATH_WIDTH = 8
MapLayout.SPAWN_RADIUS = 2 -- footprint of an ingredient spawn point

export type Zone = {
	id: string,
	direction: { number }, -- unit {x, z}
	ingredients: { string },
	floorColor: { number },
	floorMaterial: string, -- Enum.Material name
	model: string, -- Studio model name for the centre piece (ReplicatedStorage.Assets.Models)
}

-- Zones come from their own files (Shared.Zones, one per zone), in their fixed order.
-- Ingredients spawn in their own zone. Zone names are in the zone files (Strings reads them).
MapLayout.Zones = {} :: { Zone }
MapLayout.MARKET_ZONE = 0 -- the shop stands here (set below from the zone marked `market`)
for index, def in Zones.list do
	table.insert(MapLayout.Zones, {
		id = def.id,
		direction = def.direction,
		ingredients = def.ingredients,
		floorColor = def.floorColor,
		floorMaterial = def.floorMaterial,
		model = def.model,
	})
	if def.market then
		MapLayout.MARKET_ZONE = index
	end
end
assert(MapLayout.MARKET_ZONE > 0, "no zone is marked as the market")

-- Zone-local coordinates: s = sideways, f = outwards (away from the plaza).
-- Spawn slots are at least 15 studs apart; the zone centre is kept for the zone's centre piece.
local SPAWN_SLOTS = { { -13, -10 }, { 13, -10 }, { -21, 4 }, { 21, 4 }, { -10, 16 }, { 10, 16 } }
-- The market's back half belongs to the shop, so it uses the centre instead of the back slots.
local MARKET_SPAWN_SLOTS = { { -13, -10 }, { 13, -10 }, { -21, 4 }, { 21, 4 }, { 0, 2 } }
-- Decoration spots inside a zone (between the spawn slots).
local ZONE_DECOR_SPOTS = { { 0, 0 }, { -24, -10 }, { 24, -10 }, { 0, 22 } }
local MARKET_DECOR_SPOTS = { { -24, -10 }, { 24, -10 } }

-- Mystery Egg hide spots (G10k), zone-local: on the zone floor, clear of spawn slots, decor
-- and the shop, at least 10 studs apart (tested in map.spec).
local EGG_SPOTS = { { -18, -18 }, { 18, -18 }, { -22, 12 }, { 22, 12 }, { 0, -14 } }
MapLayout.EGG_SPOT_COUNT = #EGG_SPOTS

-- World (x, z) of hide spot `spotIndex` in zone `zoneIndex`.
function MapLayout.getEggSpot(zoneIndex: number, spotIndex: number): (number, number)
	local spot = EGG_SPOTS[spotIndex]
	assert(spot, "no egg spot " .. tostring(spotIndex))
	return MapLayout.toWorld(zoneIndex, spot[1], spot[2])
end

-- Shop building in the market (zone-local), door facing the plaza.
MapLayout.SHOP_LOCAL = { 0, 24 }
MapLayout.SHOP_SIZE = { 18, 12 } -- width, depth
-- Counter and shopkeeper, measured inwards from the door wall (local -Z edge). The gap between
-- the front wall and the counter must fit a walking agent (engine test: radius 2 -> >= 4 studs).
MapLayout.SHOP_COUNTER_INSET = 6.5 -- counter centre
MapLayout.SHOP_DOOR_WIDTH = 7 -- wide enough for the pathfinding agent (radius 2) and for crowds
MapLayout.SHOP_COUNTER_DEPTH = 2
MapLayout.SHOPKEEPER_INSET = 8.5
MapLayout.SHOP_DISPLAY_LOCAL = { { -10, 15 }, { 10, 15 } } -- display stands left/right of the door

-- Boutique (G12): a small open stall beside the path to the market, left of the player spawn:
-- in view from the spawn camera, but clear of the spawn's sight lines to the cauldron, the
-- billboard and the zones (map.spec). Polar position around the map centre,
-- relative to the market direction.
MapLayout.BOUTIQUE_ANGLE = 26 -- degrees from the market direction
MapLayout.BOUTIQUE_DISTANCE = 55
MapLayout.BOUTIQUE_SIZE = { 14, 10 } -- width, depth (the try-on mirror stands at the front corner)
MapLayout.BOUTIQUE_MAX_PARTS = 150
-- Coin outfits on the side mannequins (Shared.Products coin items); the third is used only if
-- no Robux set is on sale.
MapLayout.BOUTIQUE_OUTFITS = {
	{ "PlainCap", "RedCape", "SoftAura" },
	{ "StrawHat", "SkyCape", "SoftAura" },
	{ "StarHat", "RedCape" },
}

function MapLayout.getZoneCenter(zoneIndex: number): (number, number)
	local zone = MapLayout.Zones[zoneIndex]
	return zone.direction[1] * MapLayout.ZONE_DISTANCE, zone.direction[2] * MapLayout.ZONE_DISTANCE
end

-- Zone-local (s, f) to world (x, z).
function MapLayout.toWorld(zoneIndex: number, s: number, f: number): (number, number)
	local zone = MapLayout.Zones[zoneIndex]
	local dx, dz = zone.direction[1], zone.direction[2]
	local cx, cz = MapLayout.getZoneCenter(zoneIndex)
	return cx - dz * s + dx * f, cz + dx * s + dz * f
end

export type Slot = { zoneIndex: number, x: number, z: number }

local spawnSlots: { Slot } = {}
do
	-- Interleave zones so the first points cover every zone.
	local perZone = {}
	local longest = 0
	for zoneIndex = 1, #MapLayout.Zones do
		local list = if zoneIndex == MapLayout.MARKET_ZONE then MARKET_SPAWN_SLOTS else SPAWN_SLOTS
		perZone[zoneIndex] = list
		longest = math.max(longest, #list)
	end
	for k = 1, longest do
		for zoneIndex, list in perZone do
			local slot = list[k]
			if slot then
				local x, z = MapLayout.toWorld(zoneIndex, slot[1], slot[2])
				table.insert(spawnSlots, { zoneIndex = zoneIndex, x = x, z = z })
			end
		end
	end
end

MapLayout.MAX_SPAWNS = #spawnSlots

-- Spawn point `index` (1 .. MAX_SPAWNS): zone index and world x, z.
function MapLayout.getSpawnPlacement(index: number): (number, number, number)
	local slot = spawnSlots[index]
	assert(slot, "no spawn slot " .. tostring(index))
	return slot.zoneIndex, slot.x, slot.z
end

-- Picks an ingredient of the zone from a random number in [0, 1).
function MapLayout.pickIngredient(zoneIndex: number, roll: number): string
	local list = MapLayout.Zones[zoneIndex].ingredients
	local i = math.clamp(math.floor(roll * #list) + 1, 1, #list)
	return list[i]
end

-- Landmarks (world x, z).
-- Player spawn: an open spot at the start of the south stone path (market edge), facing the
-- cauldron and the billboard, with the Ocean and Slime Lab zones in view on either side. Well
-- away from the Mix Computer so new players see the world first. Arrivals spread over a small
-- area (Shared.SpawnSpread).
MapLayout.PLAYER_SPAWN = { 0, 55 }
MapLayout.PLAYER_SPAWN_HEIGHT = 3 -- character root height above the ground at the spawn
-- Mix computer: on the plaza in front of the cauldron, facing the spawn.
MapLayout.COMPUTER = { 0, 12 }
-- Daily gift box (G18d) on the free plaza diagonal; hidden while Kar Dede gives the gift (winter).
MapLayout.GIFT_BOX = { 7.8, -7.8 }
MapLayout.GIFT_BOX_SIZE = 2.6
-- Giant discovery billboard: a gate over the north path, facing the spawn and the cauldron.
MapLayout.BILLBOARD = { 0, -32 }
MapLayout.BILLBOARD_SIZE = { 26, 14 } -- width, height of the screen
MapLayout.BILLBOARD_BOTTOM = 12 -- screen bottom height; high enough to be seen over the cauldron
MapLayout.BILLBOARD_LEG_OFFSET = 13 -- legs stand left/right of the path
-- Cinematic result camera (G10f): position and look-at point, 3D.
-- High enough that the result above the cauldron shows below the billboard, not over its avatar.
MapLayout.CINEMATIC_CAMERA = { position = { 10, 24, 26 }, lookAt = { 0, 13, -14 }, fov = 60 }

export type Footprint = { name: string, x: number, z: number, radius: number, tall: boolean }

local function add(list: { Footprint }, name: string, x: number, z: number, radius: number, tall: boolean)
	table.insert(list, { name = name, x = x, z = z, radius = radius, tall = tall })
end

-- Decoration placements, all pure data.
function MapLayout.getDecor(): { Footprint }
	local list: { Footprint } = {}
	-- Plaza: torches on the diagonals.
	for i = 1, 4 do
		local a = (i - 0.5) / 4 * 2 * math.pi
		add(list, "Torch", math.cos(a) * 19, math.sin(a) * 19, 0.6, true)
	end
	-- Per zone: decor spots, two lanterns beside the path, a mushroom lamp near the plaza.
	for zoneIndex, zone in MapLayout.Zones do
		local spots: { { number } } = if zoneIndex == MapLayout.MARKET_ZONE
			then MARKET_DECOR_SPOTS
			else ZONE_DECOR_SPOTS
		for i, s in spots do
			local x, z = MapLayout.toWorld(zoneIndex, s[1], s[2])
			local isCentre = i == 1 and zoneIndex ~= MapLayout.MARKET_ZONE
			add(list, zone.id .. (if isCentre then "Centre" else "Decor"), x, z, if isCentre then 4.5 else 3.5, true)
		end
		local dx, dz = zone.direction[1], zone.direction[2]
		local mid = (MapLayout.PLAZA_RADIUS + MapLayout.ZONE_DISTANCE - MapLayout.ZONE_RADIUS) / 2
		for _, side in { -1, 1 } do
			add(list, "Lantern", dx * mid - dz * 6 * side, dz * mid + dx * 6 * side, 0.8, true)
		end
		local between = math.atan2(dz, dx) + math.pi / 4
		add(list, "MushroomLamp", math.cos(between) * 30, math.sin(between) * 30, 1.5, true)
		-- Between this zone and the next: a little grove with a tree, a rock and a lantern.
		add(list, "Tree", math.cos(between) * 66, math.sin(between) * 66, 4, true)
		add(list, "Rock", math.cos(between + 0.12) * 52, math.sin(between + 0.12) * 52, 2.5, true)
		add(list, "Lantern", math.cos(between - 0.1) * 44, math.sin(between - 0.1) * 44, 0.8, true)
	end
	-- Trees along the edge, between the zones.
	for i = 1, 4 do
		local diagonal = (i - 0.5) / 4 * 2 * math.pi
		for _, offset in { -0.25, 0.25 } do
			add(list, "Tree", math.cos(diagonal + offset) * 110, math.sin(diagonal + offset) * 110, 4, true)
		end
	end
	return list
end

-- Everything that takes room on the ground: landmarks, the shop, decor. Used by tests.
function MapLayout.getObstacles(): { Footprint }
	local list = MapLayout.getDecor()
	add(list, "Cauldron", 0, 0, MapLayout.CAULDRON_RADIUS, true)
	add(list, "Computer", MapLayout.COMPUTER[1], MapLayout.COMPUTER[2], 2.5, true)
	add(list, "GiftBox", MapLayout.GIFT_BOX[1], MapLayout.GIFT_BOX[2], MapLayout.GIFT_BOX_SIZE * 0.75, true)
	add(list, "PlayerSpawn", MapLayout.PLAYER_SPAWN[1], MapLayout.PLAYER_SPAWN[2], 5, false) -- 10x10 pad holding the spread
	local bx, bz = MapLayout.BILLBOARD[1], MapLayout.BILLBOARD[2]
	for _, side in { -1, 1 } do
		add(list, "BillboardLeg", bx + side * MapLayout.BILLBOARD_LEG_OFFSET, bz, 1, true)
	end
	local sx, sz = MapLayout.toWorld(MapLayout.MARKET_ZONE, MapLayout.SHOP_LOCAL[1], MapLayout.SHOP_LOCAL[2])
	local w, d = MapLayout.SHOP_SIZE[1], MapLayout.SHOP_SIZE[2]
	add(list, "Shop", sx, sz, math.sqrt(w * w + d * d) / 2, true)
	for _, p in MapLayout.SHOP_DISPLAY_LOCAL do
		local x, z = MapLayout.toWorld(MapLayout.MARKET_ZONE, p[1], p[2])
		add(list, "ShopDisplay", x, z, 2.5, true)
	end
	local bx2, bz2 = MapLayout.getBoutique()
	local bw, bd = MapLayout.BOUTIQUE_SIZE[1], MapLayout.BOUTIQUE_SIZE[2]
	add(list, "Boutique", bx2, bz2, math.sqrt(bw * bw + bd * bd) / 2 + 0.5, true) -- + awning and mirror corners
	return list
end

-- The boutique centre (world x, z); its open front faces the market path.
function MapLayout.getBoutique(): (number, number)
	local d = MapLayout.Zones[MapLayout.MARKET_ZONE].direction
	local angle = math.atan2(d[2], d[1]) + math.rad(MapLayout.BOUTIQUE_ANGLE)
	return math.cos(angle) * MapLayout.BOUTIQUE_DISTANCE, math.sin(angle) * MapLayout.BOUTIQUE_DISTANCE
end

-- The point on the market path the boutique faces (its door looks there).
function MapLayout.getBoutiqueFacing(): (number, number)
	local d = MapLayout.Zones[MapLayout.MARKET_ZONE].direction
	local x, z = MapLayout.getBoutique()
	local along = x * d[1] + z * d[2]
	return d[1] * along, d[2] * along
end

-- The shop building centre (world x, z) and the direction its door faces (towards the plaza).
function MapLayout.getShop(): (number, number)
	return MapLayout.toWorld(MapLayout.MARKET_ZONE, MapLayout.SHOP_LOCAL[1], MapLayout.SHOP_LOCAL[2])
end

-- Path rectangle for a zone: from the plaza edge to the zone edge, PATH_WIDTH wide.
function MapLayout.getPath(zoneIndex: number): (number, number)
	return MapLayout.PLAZA_RADIUS, MapLayout.ZONE_DISTANCE - MapLayout.ZONE_RADIUS
end

-- True if (x, z) lies on one of the four straight paths.
function MapLayout.isOnPath(x: number, z: number, margin: number): boolean
	for zoneIndex, zone in MapLayout.Zones do
		local dx, dz = zone.direction[1], zone.direction[2]
		local from, to = MapLayout.getPath(zoneIndex)
		local along = x * dx + z * dz
		local side = math.abs(-x * dz + z * dx)
		if along >= from - margin and along <= to + margin and side <= MapLayout.PATH_WIDTH / 2 + margin then
			return true
		end
	end
	return false
end

-- Cloud Steps: a small parkour arc of floating cloud platforms behind the market (the shop
-- hides it from the plaza). Both ends start just above the grass beside the shop and climb to a
-- big cloud in the middle; a fall only drops a player onto the grass (no damage). Rises are
-- 2-2.5 studs and gaps at most ~4 studs, well inside a default jump. World {x, top y, z, size}.
MapLayout.CLOUD_STEPS = {
	{ 16, 2.5, 97, 6 },
	{ 21, 5, 103, 6 },
	{ 18, 7.5, 110, 6 },
	{ 10, 10, 116, 6 },
	{ 0, 12, 119, 8 },
	{ -10, 10, 116, 6 },
	{ -18, 7.5, 110, 6 },
	{ -21, 5, 103, 6 },
	{ -16, 2.5, 97, 6 },
}
MapLayout.CLOUD_STEP_THICKNESS = 1.6

-- Scenery outside the walkable island: waterfalls, distant islets, clouds (world x, y, z).
MapLayout.WATERFALL_ANGLES = { 0.6, 2.2, 3.9, 5.4 }
MapLayout.ISLETS = {
	{ 230, -10, -120, 16 },
	{ -210, 15, -160, 12 },
	{ -240, -25, 130, 18 },
	{ 170, 25, 210, 10 },
}
MapLayout.CLOUDS = { { 1.2, 0 }, { 2.6, 12 }, { 4.2, -8 }, { 5.6, 20 } } -- angle, height

return MapLayout
