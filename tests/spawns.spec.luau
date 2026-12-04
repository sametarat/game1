local T = require("./TestLib")
local Spawns = require("../src/shared/Spawns")
local Recipes = require("../src/shared/Recipes")

return T.describe("Spawns", function()
	T.it("scales with players: 2 per player, at least 10", function()
		T.expectEqual(Spawns.getTargetCount(0), 10)
		T.expectEqual(Spawns.getTargetCount(1), 10)
		T.expectEqual(Spawns.getTargetCount(5), 10)
		T.expectEqual(Spawns.getTargetCount(6), 12)
		T.expectEqual(Spawns.getTargetCount(20), 40)
		T.expectEqual(Spawns.getTargetCount(-3), 10)
		T.expectEqual(Spawns.getTargetCount(0 / 0), 10)
	end)

	T.it("places points apart and away from the center", function()
		local points = {}
		for i = 1, 40 do
			local x, z = Spawns.getOffset(i)
			T.expectTrue(math.sqrt(x * x + z * z) >= Spawns.FIRST_RING_RADIUS - 0.001, "point " .. i .. " too close")
			for j, p in points do
				local dx, dz = x - p[1], z - p[2]
				T.expectTrue(math.sqrt(dx * dx + dz * dz) > 5, string.format("points %d and %d overlap", i, j))
			end
			table.insert(points, { x, z })
		end
	end)

	T.it("is stable: the same index always gets the same place", function()
		local x1, z1 = Spawns.getOffset(7)
		local x2, z2 = Spawns.getOffset(7)
		T.expectEqual(x1, x2)
		T.expectEqual(z1, z2)
	end)

	T.it("picks every ingredient across the roll range", function()
		local seen = {}
		for i = 0, 99 do
			local id = Spawns.pickIngredient(i / 100)
			T.expectTrue(Recipes.isIngredient(id))
			seen[id] = true
		end
		for _, id in Recipes.Ingredients do
			T.expectTrue(seen[id], id .. " never picked")
		end
		T.expectTrue(Recipes.isIngredient(Spawns.pickIngredient(1)), "roll of 1 is clamped")
	end)
end)
