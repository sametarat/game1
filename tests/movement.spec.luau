local T = require("./TestLib")
local MovementCheck = require("../src/server/MovementCheck")

return T.describe("MovementCheck", function()
	T.it("first action is always allowed", function()
		T.expectTrue(MovementCheck.isPlausible(nil, 500, 500, 0, 16))
	end)

	T.it("allows walking and running speed", function()
		local prev = { x = 0, z = 0, t = 0 }
		-- 16 studs/s for 5 s = 80 studs
		T.expectTrue(MovementCheck.isPlausible(prev, 80, 0, 5, 16))
		-- Within 3x speed plus slack: 16*3*1 + 12 = 60
		T.expectTrue(MovementCheck.isPlausible(prev, 36, 48, 1, 16))
	end)

	T.it("rejects teleports", function()
		local prev = { x = 0, z = 0, t = 0 }
		T.expectTrue(not MovementCheck.isPlausible(prev, 200, 0, 1, 16))
		T.expectTrue(not MovementCheck.isPlausible(prev, 30, 0, 0, 16), "30 studs in no time")
	end)

	T.it("ignores height (falling is not teleporting) and handles bad numbers", function()
		local prev = { x = 0, z = 0, t = 0 }
		T.expectTrue(MovementCheck.isPlausible(prev, 0, 0, 0.1, 16))
		T.expectTrue(not MovementCheck.isPlausible(prev, 0 / 0, 0, 1, 16))
		-- Invalid WalkSpeed falls back to the default 16.
		T.expectTrue(MovementCheck.isPlausible(prev, 50, 0, 1, 0 / 0))
		T.expectTrue(not MovementCheck.isPlausible(prev, 70, 0, 1, -5))
	end)

	T.it("a clock going backwards does not open a window", function()
		local prev = { x = 0, z = 0, t = 10 }
		T.expectTrue(not MovementCheck.isPlausible(prev, 100, 0, 5, 16))
	end)
end)
