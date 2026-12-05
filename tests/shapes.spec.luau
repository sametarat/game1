local T = require("./TestLib")
local Shapes = require("../src/shared/Shapes")
local Catalog = require("../src/shared/Catalog")

return T.describe("Shapes", function()
	T.it("every ingredient has a recognisable shape of 2-8 parts", function()
		for _, id in Catalog.allIngredients() do
			local list = Shapes.Ingredients[id]
			T.expectTrue(list, "no shape for " .. id)
			T.expectTrue(#list >= 2 and #list <= Shapes.MAX_PARTS, id .. " has " .. #list .. " parts")
			for i, spec in list do
				T.expectTrue(spec.size[1] > 0 and spec.size[2] > 0 and spec.size[3] > 0, id .. " part " .. i)
				T.expectEqual(#spec.color, 3, id .. " colour " .. i)
			end
		end
	end)

	T.it("shapes stand on the ground and are about 2-3 studs big", function()
		for _, id in Catalog.allIngredients() do
			local minX, minY, minZ, maxX, maxY, maxZ = Shapes.bounds(Shapes.Ingredients[id])
			T.expectTrue(minY > -0.3, id .. " sinks into the ground")
			local largest = math.max(maxX - minX, maxY - minY, maxZ - minZ)
			T.expectTrue(largest >= 1.5 and largest <= 3.5, id .. " size " .. largest)
		end
	end)

	T.it("every result can be drawn from its two ingredient shapes", function()
		for id, info in Catalog.Results do
			T.expectTrue(Shapes.Ingredients[info.visual.base], id .. " base")
			if info.visual.extra then
				T.expectTrue(Shapes.Ingredients[info.visual.extra], id .. " extra")
			end
		end
	end)
end)
