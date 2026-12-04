local T = require("./TestLib")
local Spawns = require("../src/shared/Spawns")
local MapLayout = require("../src/shared/MapLayout")
local Catalog = require("../src/shared/Catalog")

return T.describe("Spawns and map layout", function()
	T.it("scales with players: 2 per player, at least 10", function()
		T.expectEqual(Spawns.getTargetCount(0), 10)
		T.expectEqual(Spawns.getTargetCount(1), 10)
		T.expectEqual(Spawns.getTargetCount(5), 10)
		T.expectEqual(Spawns.getTargetCount(6), 12)
		T.expectEqual(Spawns.getTargetCount(20), 40)
		T.expectEqual(Spawns.getTargetCount(-3), 10)
		T.expectEqual(Spawns.getTargetCount(0 / 0), 10)
	end)

	T.it("every ingredient belongs to exactly one zone", function()
		local seen = {}
		for _, zone in MapLayout.Zones do
			for _, id in zone.ingredients do
				T.expectTrue(Catalog.isIngredient(id), id)
				T.expectTrue(not seen[id], id .. " is in two zones")
				seen[id] = true
			end
		end
		for _, id in Catalog.Ingredients do
			T.expectTrue(seen[id], id .. " has no zone")
		end
	end)

	T.it("spawn points sit inside their zone, apart from each other, for up to 48 points", function()
		local points = {}
		for i = 1, 48 do
			local zoneIndex, x, z = MapLayout.getSpawnPlacement(i)
			local cx, cz = MapLayout.getZoneCenter(zoneIndex)
			local fromZone = math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
			T.expectTrue(fromZone <= MapLayout.ZONE_RADIUS - 2, "point " .. i .. " leaves its zone")
			T.expectTrue(math.sqrt(x * x + z * z) < MapLayout.ISLAND_RADIUS - 5, "point " .. i .. " off the island")
			for j, p in points do
				local d = math.sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2)
				T.expectTrue(d >= 5, string.format("points %d and %d overlap", i, j))
			end
			table.insert(points, { x, z })
		end
	end)

	T.it("the first 10 points cover all four zones", function()
		local zones = {}
		for i = 1, 10 do
			zones[(MapLayout.getSpawnPlacement(i))] = true
		end
		for z = 1, #MapLayout.Zones do
			T.expectTrue(zones[z], "zone " .. z .. " empty")
		end
	end)

	T.it("is stable and picks only zone ingredients", function()
		local _, x1, z1 = MapLayout.getSpawnPlacement(7)
		local _, x2, z2 = MapLayout.getSpawnPlacement(7)
		T.expectEqual(x1, x2)
		T.expectEqual(z1, z2)
		for zoneIndex, zone in MapLayout.Zones do
			local seen = {}
			for r = 0, 99 do
				local id = MapLayout.pickIngredient(zoneIndex, r / 100)
				T.expectTrue(table.find(zone.ingredients, id) ~= nil)
				seen[id] = true
			end
			for _, id in zone.ingredients do
				T.expectTrue(seen[id], id .. " never picked in " .. zone.id)
			end
			T.expectTrue(table.find(zone.ingredients, MapLayout.pickIngredient(zoneIndex, 1)) ~= nil)
		end
	end)

	T.it("landmarks are on the island and off the plaza ring where needed", function()
		for _, p in { MapLayout.PLAYER_SPAWN, MapLayout.SHOP } do
			local r = math.sqrt(p[1] ^ 2 + p[2] ^ 2)
			T.expectTrue(r > MapLayout.PLAZA_RADIUS and r < MapLayout.ISLAND_RADIUS)
		end
		local b = MapLayout.BOARD
		T.expectTrue(math.sqrt(b[1] ^ 2 + b[2] ^ 2) < MapLayout.PLAZA_RADIUS, "board stands on the plaza")
	end)
end)
