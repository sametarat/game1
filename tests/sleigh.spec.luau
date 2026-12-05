local T = require("./TestLib")
local MapLayout = require("../src/shared/MapLayout")
local CommunityTree = require("../src/shared/CommunityTree")
local Sleigh = require("../src/shared/Sleigh")
local WinterLook = require("../src/shared/WinterLook")

local function v(t: { number }): vector
	return vector.create(t[1], t[2], t[3])
end

-- Shortest distance from point q to the segment a-b (3D).
local function toSegment(q: vector, a: vector, b: vector): number
	local ab = b - a
	local t = math.clamp(vector.dot(q - a, ab) / vector.dot(ab, ab), 0, 1)
	return vector.magnitude(q - (a + ab * t))
end

local function samples(): { Sleigh.Point }
	local list = {}
	for _, r in { Sleigh.FLY_ROUTE, Sleigh.TOUR_ROUTE } do
		for i = 0, 400 do
			table.insert(list, Sleigh.sample(r, i / 400))
		end
	end
	return list
end

return T.describe("Reindeer and the flying sleigh (G18k)", function()
	T.it("the cycle: fly 60-90 s, wait 20 s at the stop, a 40 s tour", function()
		T.expectTrue(Sleigh.FLY_SECONDS >= 60 and Sleigh.FLY_SECONDS <= 90)
		T.expectEqual(Sleigh.BOARD_SECONDS, 20)
		T.expectEqual(Sleigh.TOUR_SECONDS, 40)
		local seen, cycles = {}, {}
		for t = 0, Sleigh.CYCLE * 2, 0.5 do
			local phase, into, cycle = Sleigh.phase(t)
			seen[phase] = true
			cycles[cycle] = true
			T.expectTrue(into >= 0)
		end
		T.expectTrue(seen.fly and seen.board and seen.tour)
		T.expectEqual(Sleigh.phase(14), "fly")
		T.expectEqual(Sleigh.phase(16), "board", "lands 15 s after the start")
		T.expectEqual(Sleigh.untilNextBoard(10), 5)
		T.expectEqual(Sleigh.untilNextBoard(16), Sleigh.CYCLE - 1)
		local _, into = Sleigh.phase(40)
		T.expectEqual(Sleigh.untilNextBoard(40), Sleigh.TOUR_SECONDS - into + Sleigh.FLY_SECONDS)
		T.expectEqual(Sleigh.phase(40 + Sleigh.untilNextBoard(40) + 0.01), "board")
	end)

	T.it("routes start and end at the stop, smoothly, never below the ground", function()
		for _, r in { Sleigh.FLY_ROUTE, Sleigh.TOUR_ROUTE } do
			local a, b = Sleigh.sample(r, 0), Sleigh.sample(r, 1)
			T.expectTrue(math.abs(a.x - Sleigh.STOP[1]) < 0.01 and math.abs(b.z - Sleigh.STOP[2]) < 0.01)
			local last = a
			for i = 1, 600 do
				local q = Sleigh.sample(r, i / 600)
				T.expectTrue(q.y >= -0.05, "under the ground")
				local step = math.sqrt((q.x - last.x) ^ 2 + (q.y - last.y) ^ 2 + (q.z - last.z) ^ 2)
				T.expectTrue(step < 3, "a jump in the route")
				last = q
			end
		end
		-- No jump between phases either.
		local prev = Sleigh.position(0)
		for t = 0.1, Sleigh.CYCLE * 1.5, 0.1 do
			local q = Sleigh.position(t)
			T.expectTrue(math.sqrt((q.x - prev.x) ^ 2 + (q.y - prev.y) ^ 2 + (q.z - prev.z) ^ 2) < 4)
			prev = q
		end
	end)

	T.it("flies over every zone, never low over the plaza, zones, the tree or Kar Dede", function()
		local tx, tz = CommunityTree.footprint()
		for _, q in samples() do
			local r = math.sqrt(q.x * q.x + q.z * q.z)
			T.expectTrue(r >= MapLayout.PLAZA_RADIUS + 2, "over the plaza")
			for i in MapLayout.Zones do
				local cx, cz = MapLayout.getZoneCenter(i)
				if math.sqrt((q.x - cx) ^ 2 + (q.z - cz) ^ 2) < MapLayout.ZONE_RADIUS - 2 then
					T.expectTrue(q.y >= 20, "low over a zone")
				end
			end
			if q.y < CommunityTree.HEIGHT + 5 then
				T.expectTrue(math.sqrt((q.x - tx) ^ 2 + (q.z - tz) ^ 2) > 20, "through the tree")
			end
			local kx, kz = WinterLook.KAR_DEDE[1], WinterLook.KAR_DEDE[2]
			T.expectTrue(math.sqrt((q.x - kx) ^ 2 + (q.z - kz) ^ 2) > 15, "through Kar Dede")
		end
		for i in MapLayout.Zones do
			local cx, cz = MapLayout.getZoneCenter(i)
			local over = false
			for j = 0, 400 do
				local q = Sleigh.sample(Sleigh.TOUR_ROUTE, j / 400)
				over = over or math.sqrt((q.x - cx) ^ 2 + (q.z - cz) ^ 2) < 10
			end
			T.expectTrue(over, "the tour misses zone " .. MapLayout.Zones[i].id)
		end
	end)

	T.it("clears the zone walls and the decor by the stop (map review G18h)", function()
		local wallTop = 22 -- lock walls and zone edges
		for _, q in samples() do
			for i in MapLayout.Zones do
				local cx, cz = MapLayout.getZoneCenter(i)
				local d = math.sqrt((q.x - cx) ^ 2 + (q.z - cz) ^ 2)
				if math.abs(d - MapLayout.ZONE_RADIUS) < 3 then
					T.expectTrue(q.y >= wallTop + 4, string.format("through a zone wall at y %.1f", q.y))
				end
			end
			if q.y < 8 then
				for _, o in MapLayout.getObstacles() do
					local gap = math.sqrt((o.x - q.x) ^ 2 + (o.z - q.z) ^ 2) - o.radius
					T.expectTrue(gap > 2, "low past " .. o.name .. string.format(" (%.1f)", gap))
				end
			end
		end
	end)

	T.it("never covers the billboard or the cinematic camera's view", function()
		local cam = MapLayout.CINEMATIC_CAMERA
		local camPos, lookAt = v(cam.position), v(cam.lookAt)
		local bx, bz = MapLayout.BILLBOARD[1], MapLayout.BILLBOARD[2]
		local screen = vector.create(bx, MapLayout.BILLBOARD_BOTTOM + MapLayout.BILLBOARD_SIZE[2] / 2, bz)
		local viewers = { vector.create(0, 6, 8), vector.create(0, 6, MapLayout.PLAYER_SPAWN[2]) }
		for _, q in samples() do
			local here = vector.create(q.x, q.y + MapLayout.PLAZA_HEIGHT, q.z)
			T.expectTrue(toSegment(here, camPos, lookAt) > 12, "in front of the cinematic camera")
			for _, eye in viewers do
				T.expectTrue(toSegment(here, eye, screen) > 10, "in front of the billboard")
			end
		end
		-- The parked sleigh stands outside the plaza, away from both.
		local stop = vector.create(Sleigh.STOP[1], 2, Sleigh.STOP[2])
		T.expectTrue(toSegment(stop, camPos, lookAt) > 12)
	end)

	T.it("boarding: only while it waits, up to 4, not twice", function()
		T.expectEqual(Sleigh.boardProblem("board", 0, false), nil)
		T.expectEqual(Sleigh.boardProblem("board", 4, false), "SleighFull")
		T.expectEqual(Sleigh.boardProblem("tour", 0, false), "SleighNotHere", "no getting on mid-tour")
		T.expectEqual(Sleigh.boardProblem("fly", 0, false), "SleighNotHere")
		T.expectEqual(Sleigh.boardProblem("board", 1, true), "SleighRiding")
	end)

	T.it("part budgets: reindeer at most 25, the sleigh at most 30, 4 seats", function()
		for _, deer in Sleigh.REINDEER do
			local parts = Sleigh.reindeerParts(deer.scarf)
			T.expectTrue(#parts <= 25, "reindeer " .. #parts)
			for _, spec in parts do
				T.expectTrue(not (spec.color[1] > 200 and spec.color[2] < 80 and spec.name == "Nose"), "no red nose")
			end
		end
		local parts = Sleigh.sleighParts()
		T.expectTrue(#parts <= 30, "sleigh " .. #parts)
		local seats = 0
		for _, spec in parts do
			if spec.seat then
				seats += 1
			end
		end
		T.expectEqual(seats, Sleigh.SEATS)
		T.expectEqual(parts[1].name, "Base")
	end)

	T.it("the stop, its exit and the reindeer stand on open grass, off the paths", function()
		local spots = { Sleigh.STOP, Sleigh.EXIT, Sleigh.SIGN }
		for _, deer in Sleigh.REINDEER do
			table.insert(spots, { deer.x, deer.z })
		end
		for _, s in spots do
			T.expectTrue(not MapLayout.isOnPath(s[1], s[2], 2), "on a path " .. s[1] .. "," .. s[2])
			for _, o in MapLayout.getObstacles() do
				T.expectTrue(math.sqrt((o.x - s[1]) ^ 2 + (o.z - s[2]) ^ 2) > o.radius + 1.5, "in " .. o.name)
			end
		end
	end)
end)
