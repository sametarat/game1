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

	T.it("with one ingredient, prefers the nearest partner from the server hint", function()
		local candidates = {
			{ id = "x", ingredient = "Volcano", distance = 3 },
			{ id = "y", ingredient = "Banana", distance = 1 },
			{ id = "z", ingredient = "Ice", distance = 2 },
		}
		T.expectEqual(Tutorial.pickTarget({ "Cat" }, candidates, { "Ice", "Volcano" }), "z")
		-- No hint (after the tutorial) or no partner nearby: just the nearest.
		T.expectEqual(Tutorial.pickTarget({ "Cat" }, candidates, nil), "y")
		T.expectEqual(Tutorial.pickTarget({ "Cat" }, candidates, { "Pizza" }), "y")
		T.expectEqual(Tutorial.pickTarget({ "Cat" }, {}, { "Ice" }), nil)
	end)

	T.it("suggests slot 1 with a hinted partner, else the first two slots", function()
		local pair = Tutorial.suggestPair({ "Cat", "Volcano", "Rocket" }, { "Rocket" }) :: { number }
		T.expectEqual(pair[1], 1)
		T.expectEqual(pair[2], 3)
		local fallback = Tutorial.suggestPair({ "Banana", "Volcano" }, nil) :: { number }
		T.expectEqual(fallback[1], 1)
		T.expectEqual(fallback[2], 2)
		T.expectEqual(Tutorial.suggestPair({ "Cat" }, nil), nil)
	end)
end)
