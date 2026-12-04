--!strict
-- "Wizard Meadow" map layout as pure data (positions in studs, ground top at y = 0).
-- Used by the server map builder and by tests. See docs/GORSEL.md.

local MapLayout = {}

MapLayout.ISLAND_RADIUS = 100
MapLayout.PLAZA_RADIUS = 22
MapLayout.PLAZA_HEIGHT = 1.5 -- the plaza is raised; the cauldron stands on it
MapLayout.ZONE_DISTANCE = 62 -- zone centre distance from the map centre
MapLayout.ZONE_RADIUS = 22
MapLayout.ZONE_FLOOR_TOP = 0.2

export type Zone = {
	id: string,
	displayName: string,
	direction: { number }, -- unit {x, z}; north is -Z
	ingredients: { string },
	floorColor: { number },
	floorMaterial: string, -- Enum.Material name
}

-- Ingredients spawn in their own zone.
MapLayout.Zones = {
	{
		id = "Lava",
		displayName = "Lava Corner",
		direction = { 0, -1 },
		ingredients = { "Volcano", "Lightning" },
		floorColor = { 110, 45, 40 },
		floorMaterial = "Basalt",
	},
	{
		id = "Ice",
		displayName = "Ice Corner",
		direction = { 1, 0 },
		ingredients = { "Ice", "Ghost" },
		floorColor = { 225, 240, 255 },
		floorMaterial = "Snow",
	},
	{
		id = "Market",
		displayName = "Market Corner",
		direction = { 0, 1 },
		ingredients = { "Pizza", "Banana", "Cat" },
		floorColor = { 242, 227, 198 },
		floorMaterial = "Cobblestone",
	},
	{
		id = "Workshop",
		displayName = "Inventor's Workshop",
		direction = { -1, 0 },
		ingredients = { "Rocket", "Skateboard", "Slime" },
		floorColor = { 150, 110, 80 },
		floorMaterial = "WoodPlanks",
	},
} :: { Zone }

-- Player spawn: start of the south path, facing the cauldron.
MapLayout.PLAYER_SPAWN = { 0, 32 }
-- Shop stall in the Market corner, next to the south path.
MapLayout.SHOP = { 16, 56 }
-- Discovery board at the north-west edge of the plaza.
MapLayout.BOARD = { -14, -14 }

function MapLayout.getZoneCenter(zoneIndex: number): (number, number)
	local zone = MapLayout.Zones[zoneIndex]
	return zone.direction[1] * MapLayout.ZONE_DISTANCE, zone.direction[2] * MapLayout.ZONE_DISTANCE
end

-- Spawn point `index` (1, 2, ...): zones take turns, and inside a zone points fill rings of 6
-- around the zone centre. Returns zone index and world x, z.
MapLayout.SPAWN_RING_FIRST = 7
MapLayout.SPAWN_RING_GAP = 6
MapLayout.SPAWNS_PER_RING = 6

function MapLayout.getSpawnPlacement(index: number): (number, number, number)
	local zoneCount = #MapLayout.Zones
	local zoneIndex = (index - 1) % zoneCount + 1
	local k = (index - 1) // zoneCount -- 0-based position inside the zone
	local ring = k // MapLayout.SPAWNS_PER_RING
	local slot = k % MapLayout.SPAWNS_PER_RING
	local radius = MapLayout.SPAWN_RING_FIRST + ring * MapLayout.SPAWN_RING_GAP
	local angle = slot / MapLayout.SPAWNS_PER_RING * 2 * math.pi + ring * (math.pi / MapLayout.SPAWNS_PER_RING)
	local cx, cz = MapLayout.getZoneCenter(zoneIndex)
	return zoneIndex, cx + math.cos(angle) * radius, cz + math.sin(angle) * radius
end

-- Picks an ingredient of the zone from a random number in [0, 1).
function MapLayout.pickIngredient(zoneIndex: number, roll: number): string
	local list = MapLayout.Zones[zoneIndex].ingredients
	local i = math.clamp(math.floor(roll * #list) + 1, 1, #list)
	return list[i]
end

return MapLayout
