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
			{ id = "far", ingredient = "Kitten", distance = 50 },
			{ id = "near", ingredient = "BubbleTea", distance = 10 },
		})
		T.expectEqual(target, "near")
	end)

	T.it("with one ingredient, prefers the nearest partner from the server hint", function()
		local candidates = {
			{ id = "x", ingredient = "DinoEgg", distance = 3 },
			{ id = "y", ingredient = "BubbleTea", distance = 1 },
			{ id = "z", ingredient = "Rainbow", distance = 2 },
		}
		T.expectEqual(Tutorial.pickTarget({ "Kitten" }, candidates, { "Rainbow", "DinoEgg" }), "z")
		-- No hint (after the tutorial) or no partner nearby: just the nearest.
		T.expectEqual(Tutorial.pickTarget({ "Kitten" }, candidates, nil), "y")
		T.expectEqual(Tutorial.pickTarget({ "Kitten" }, candidates, { "Plushie" }), "y")
		T.expectEqual(Tutorial.pickTarget({ "Kitten" }, {}, { "Rainbow" }), nil)
	end)

	T.it("suggests slot 1 with a hinted partner, else the first two slots", function()
		local pair = Tutorial.suggestPair({ "Kitten", "DinoEgg", "Rocket" }, { "Rocket" }) :: { number }
		T.expectEqual(pair[1], 1)
		T.expectEqual(pair[2], 3)
		local fallback = Tutorial.suggestPair({ "BubbleTea", "DinoEgg" }, nil) :: { number }
		T.expectEqual(fallback[1], 1)
		T.expectEqual(fallback[2], 2)
		T.expectEqual(Tutorial.suggestPair({ "Kitten" }, nil), nil)
	end)
end)
