local T = require("./TestLib")
local FlyTarget = require("../src/shared/FlyTarget")
local Catalog = require("../src/shared/Catalog")

local function kinds(plan): string
	local out = {}
	for _, target in plan.targets do
		table.insert(out, FlyTarget.key(target))
	end
	return table.concat(out, ",")
end

return T.describe("FlyTarget", function()
	T.it("an ingredient flies into the first empty bag slot", function()
		local plan = FlyTarget.resolve("Ingredient", { used = 3, max = 10 }, false)
		T.expectEqual(kinds(plan), "slot4")
		T.expectTrue(not plan.bounce)
	end)

	T.it("a full bag makes the ingredient bounce (and it stays in the world)", function()
		local plan = FlyTarget.resolve("Ingredient", { used = 10, max = 10 }, false)
		T.expectEqual(kinds(plan), "bag")
		T.expectTrue(plan.bounce)
	end)

	T.it("pets and gear go to Items; a new one also to the Book", function()
		T.expectEqual(kinds(FlyTarget.resolve("Pet", { used = 0, max = 10 }, false)), "items")
		T.expectEqual(kinds(FlyTarget.resolve("Gear", { used = 10, max = 10 }, false)), "items")
		T.expectEqual(kinds(FlyTarget.resolve("Pet", { used = 0, max = 10 }, true)), "items,book")
		T.expectEqual(kinds(FlyTarget.resolve("Gear", { used = 0, max = 10 }, true)), "items,book")
	end)

	T.it("wear goes to the Wardrobe when there is one", function()
		T.expectEqual(
			kinds(FlyTarget.resolve("Wear", { used = 0, max = 10, hasWardrobe = true }, true)),
			"wardrobe,book"
		)
		T.expectEqual(kinds(FlyTarget.resolve("Wear", { used = 0, max = 10 }, false)), "items")
	end)

	T.it("arrivals at the same target within 0.5 s count up", function()
		local counter = {}
		T.expectEqual(FlyTarget.arrive(counter, "items", 10), 1)
		T.expectEqual(FlyTarget.arrive(counter, "items", 10.3), 2)
		T.expectEqual(FlyTarget.arrive(counter, "items", 10.7), 3)
		T.expectEqual(FlyTarget.arrive(counter, "book", 10.7), 1)
		T.expectEqual(FlyTarget.arrive(counter, "items", 11.5), 1)
	end)

	T.it("every item has an icon", function()
		for id in Catalog.Results do
			T.expectTrue(FlyTarget.icon(id) ~= "❔", id)
		end
		for _, id in Catalog.allIngredients() do
			T.expectEqual(FlyTarget.icon(id), Catalog.IngredientInfo[id].icon)
		end
	end)

	T.it("the flight curve starts and ends at the right places and rises in the middle", function()
		local from, to = { x = 100, y = 400 }, { x = 500, y = 50 }
		local x0, y0 = FlyTarget.curve(from, to, 80, 0)
		local x1, y1 = FlyTarget.curve(from, to, 80, 1)
		T.expectEqual(x0, 100)
		T.expectEqual(y0, 400)
		T.expectEqual(x1, 500)
		T.expectEqual(y1, 50)
		local _, ym = FlyTarget.curve({ x = 0, y = 300 }, { x = 400, y = 300 }, 100, 0.5)
		T.expectTrue(ym < 300)
	end)
end)
