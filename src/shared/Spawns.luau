--!strict
-- Ingredient spawn point layout and scaling. Pure.

local Config = if script then require(script.Parent.Config) else require("./Config")
local Catalog = if script then require(script.Parent.Catalog) else require("./Catalog")

local Spawns = {}

Spawns.FIRST_RING_RADIUS = 30
Spawns.RING_GAP = 12
Spawns.PER_RING = 12

-- Number of spawn points for a player count: 2 per player, at least 10.
function Spawns.getTargetCount(playerCount: number): number
	if type(playerCount) ~= "number" or playerCount ~= playerCount or playerCount < 0 then
		playerCount = 0
	end
	return math.max(Config.MIN_SPAWNS, Config.SPAWNS_PER_PLAYER * math.floor(playerCount))
end

-- Horizontal offset (x, z) from the map center for spawn index 1, 2, ...
-- Points fill rings of PER_RING; each ring is further out and rotated so points don't line up.
function Spawns.getOffset(index: number): (number, number)
	local ring = (index - 1) // Spawns.PER_RING
	local slot = (index - 1) % Spawns.PER_RING
	local radius = Spawns.FIRST_RING_RADIUS + ring * Spawns.RING_GAP
	local angle = (slot / Spawns.PER_RING) * 2 * math.pi + ring * (math.pi / Spawns.PER_RING)
	return math.cos(angle) * radius, math.sin(angle) * radius
end

-- Picks an ingredient from a random number in [0, 1).
function Spawns.pickIngredient(roll: number): string
	local count = #Catalog.Ingredients
	local index = math.clamp(math.floor(roll * count) + 1, 1, count)
	return Catalog.Ingredients[index]
end

return Spawns
