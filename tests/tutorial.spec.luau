local T = require("./TestLib")
local Tutorial = require("../src/shared/Tutorial")

return T.describe("Tutorial", function()
	T.it("walks through the three steps and then finishes", function()
		T.expectEqual(Tutorial.getStep(0, 0, false, false), 1)
		T.expectEqual(Tutorial.getStep(1, 0, false, true), 1)
		T.expectEqual(Tutorial.getStep(2, 0, false, false), 2)
		T.expectEqual(Tutorial.getStep(2, 0, false, true), 3)
		T.expectEqual(Tutorial.getStep(2, 0, true, true), 0)
		T.expectEqual(Tutorial.getStep(0, 1, false, false), 0)
	end)

	T.it("points at the nearest ingredient when the bag is empty", function()
		local target = Tutorial.pickTarget({}, {
			{ id = "far", ingredient = "Cat", distance = 50 },
			{ id = "near", ingredient = "Banana", distance = 10 },
		})
		T.expectEqual(target, "near")
	end)

	T.it("with one ingredient, prefers the nearest recipe partner", function()
		local target = Tutorial.pickTarget({ "Cat" }, {
			{ id = "gloop", ingredient = "Cat", distance = 5 }, -- Cat+Cat is a recipe too
			{ id = "x", ingredient = "Volcano", distance = 3 }, -- Cat+Volcano is a recipe
			{ id = "y", ingredient = "Banana", distance = 1 }, -- Cat+Banana is a recipe
		})
		T.expectEqual(target, "y")
		local onlyGloop = Tutorial.pickTarget({ "Banana" }, {
			{ id = "a", ingredient = "Volcano", distance = 2 }, -- not a recipe
			{ id = "b", ingredient = "Lightning", distance = 9 }, -- not a recipe
		})
		T.expectEqual(onlyGloop, "a")
		T.expectEqual(Tutorial.pickTarget({ "Cat" }, {}), nil)
	end)

	T.it("suggests an undiscovered recipe pair first", function()
		local pair = Tutorial.suggestPair({ "Banana", "Volcano", "Cat", "Rocket" }, { ["Banana+Cat"] = true }) :: { number }
		-- Banana+Volcano is not a recipe, Banana+Cat is known, Banana+Rocket is new.
		T.expectEqual(pair[1], 1)
		T.expectEqual(pair[2], 4)
		local fallback = Tutorial.suggestPair({ "Banana", "Volcano" }, {}) :: { number }
		T.expectEqual(fallback[1], 1)
		T.expectEqual(fallback[2], 2)
		T.expectEqual(Tutorial.suggestPair({ "Cat" }, {}), nil)
	end)
end)
