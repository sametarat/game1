local T = require("./TestLib")
local SpawnSpread = require("../src/shared/SpawnSpread")
local MapLayout = require("../src/shared/MapLayout")

local function dist(a: { number }, b: { number }): number
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
end

return T.describe("Spawn", function()
	T.it("is at least 30 studs from the Mix Computer, near (0, 55), on the island", function()
		local s, c = MapLayout.PLAYER_SPAWN, MapLayout.COMPUTER
		T.expectTrue(dist(s, c) >= 30, "spawn is " .. dist(s, c) .. " studs from the computer")
		T.expectTrue(dist(s, { 0, 55 }) <= 5, "spawn moved away from (0, 55)")
		T.expectTrue(dist(s, { 0, 0 }) + SpawnSpread.AREA_RADIUS < MapLayout.FENCE_RADIUS)
	end)

	T.it("a lone player lands in the middle", function()
		T.expectEqual(table.concat(SpawnSpread.choose({}), ","), "0,0")
	end)

	T.it("players arriving together never land on each other", function()
		local placed = {}
		for _ = 1, #SpawnSpread.SLOTS do
			local slot = SpawnSpread.choose(placed)
			for _, other in placed do
				T.expectTrue(dist(slot, other) >= 3, "two players closer than 3 studs")
			end
			table.insert(placed, slot)
		end
		for _, slot in SpawnSpread.SLOTS do
			T.expectTrue(dist(slot, { 0, 0 }) <= SpawnSpread.AREA_RADIUS, "slot outside the spawn area")
		end
	end)
end)
