local T = require("./TestLib")
local RateLimiter = require("../src/shared/RateLimiter")

local function fakeClock()
	local now = 0
	return function()
		return now
	end, function(dt: number)
		now += dt
	end
end

return T.describe("RateLimiter", function()
	T.it("allows a burst up to capacity, then blocks", function()
		local clock = fakeClock()
		local limiter = RateLimiter.new(3, 1, clock)
		T.expectTrue(limiter:allow("p1"))
		T.expectTrue(limiter:allow("p1"))
		T.expectTrue(limiter:allow("p1"))
		T.expectTrue(not limiter:allow("p1"), "4th call in the same instant must be blocked")
	end)

	T.it("refills over time but never above capacity", function()
		local clock, advance = fakeClock()
		local limiter = RateLimiter.new(2, 2, clock)
		T.expectTrue(limiter:allow("p"))
		T.expectTrue(limiter:allow("p"))
		T.expectTrue(not limiter:allow("p"))
		advance(0.5) -- +1 token
		T.expectTrue(limiter:allow("p"))
		T.expectTrue(not limiter:allow("p"))
		advance(100) -- capped at 2
		T.expectTrue(limiter:allow("p"))
		T.expectTrue(limiter:allow("p"))
		T.expectTrue(not limiter:allow("p"))
	end)

	T.it("tracks keys separately and can forget a key", function()
		local clock = fakeClock()
		local limiter = RateLimiter.new(1, 1, clock)
		T.expectTrue(limiter:allow("a"))
		T.expectTrue(not limiter:allow("a"))
		T.expectTrue(limiter:allow("b"))
		limiter:remove("a")
		T.expectTrue(limiter:allow("a"))
	end)

	T.it("survives a clock going backwards", function()
		local clock, advance = fakeClock()
		local limiter = RateLimiter.new(1, 1, clock)
		advance(10)
		T.expectTrue(limiter:allow("p"))
		advance(-5)
		T.expectTrue(not limiter:allow("p"))
	end)
end)
