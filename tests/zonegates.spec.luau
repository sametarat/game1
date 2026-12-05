local T = require("./TestLib")
local ZoneGates = require("../src/shared/ZoneGates")
local MapLayout = require("../src/shared/MapLayout")
local SecretSpots = require("../src/shared/SecretSpots")
local Progression = require("../src/shared/Progression")

local function dist(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- Zones that can be locked (all but the start zone).
local function lockable(): { number }
	local list = {}
	for index, zone in MapLayout.Zones do
		if Progression.ZONE_UNLOCKS[zone.id] and Progression.ZONE_UNLOCKS[zone.id] > 0 then
			table.insert(list, index)
		end
	end
	return list
end

return T.describe("Zone lock fences (G16)", function()
	T.it("three zones can be locked; the start zone never is", function()
		T.expectEqual(#lockable(), 3)
		for _, index in lockable() do
			T.expectTrue(MapLayout.Zones[index].id ~= Progression.START_ZONE)
		end
	end)

	T.it("each ring is closed: pieces overlap, the gate sits on the path facing the plaza", function()
		for _, index in lockable() do
			local pieces = ZoneGates.pieces(index)
			T.expectEqual(#pieces, ZoneGates.SEGMENTS)
			T.expectTrue(ZoneGates.largestGap(index) < -0.5, "gap " .. ZoneGates.largestGap(index))
			local gx, gz, fx, fz = ZoneGates.gate(index)
			T.expectTrue(MapLayout.isOnPath(gx, gz, 0), MapLayout.Zones[index].id .. " gate on the path")
			-- Facing the plaza: the plaza centre is in front of the gate.
			T.expectTrue(-gx * fx + -gz * fz > 0)
			-- The gate is wide enough to cover the path.
			T.expectTrue(pieces[1].length >= MapLayout.PATH_WIDTH)
			for _, p in pieces do
				local cx, cz = MapLayout.getZoneCenter(index)
				T.expectTrue(math.abs(dist(p.x, p.z, cx, cz) - ZoneGates.RADIUS) < 0.01)
			end
		end
		T.expectTrue(ZoneGates.WALL_HEIGHT >= ZoneGates.JUMP_HEIGHT * 3)
		-- A square zone centre model of the capped size keeps its corners inside the wall.
		local half = ZoneGates.maxCentreModel() / 2
		T.expectTrue(math.sqrt(2) * half < ZoneGates.RADIUS - ZoneGates.WALL_THICKNESS)
		-- Sign letters (TextScaled in the smallest, 28 % row) can reach the readable size.
		T.expectTrue(0.28 * ZoneGates.SIGN_SIZE[2] >= ZoneGates.SIGN_MIN_LETTER)
	end)

	T.it("everything of a locked zone is inside its ring, everything else outside", function()
		for _, index in lockable() do
			local zone = MapLayout.Zones[index]
			local cx, cz = MapLayout.getZoneCenter(index)
			local inner = ZoneGates.RADIUS - ZoneGates.WALL_THICKNESS
			for k = 1, MapLayout.MAX_SPAWNS do
				local zi, x, z = MapLayout.getSpawnPlacement(k)
				local d = dist(x, z, cx, cz)
				if zi == index then
					T.expectTrue(d + MapLayout.SPAWN_RADIUS < inner, zone.id .. " spawn " .. k)
				else
					T.expectTrue(not ZoneGates.isInside(index, x, z), "other spawn " .. k .. " inside " .. zone.id)
				end
			end
			for s = 1, MapLayout.EGG_SPOT_COUNT do
				local x, z = MapLayout.getEggSpot(index, s)
				T.expectTrue(dist(x, z, cx, cz) < inner, zone.id .. " egg spot " .. s)
			end
			for _, element in SecretSpots.Elements do
				local own = Progression.zoneOfIngredient(element.id) == zone.id
				for i, c in element.candidates do
					T.expectEqual(ZoneGates.isInside(index, c[1], c[3]), own, element.id .. " spot " .. i)
				end
			end
			-- Plaza, cauldron, computer, spawn, shop and boutique stay outside every ring.
			T.expectTrue(dist(0, 0, cx, cz) - MapLayout.PLAZA_RADIUS > ZoneGates.RADIUS)
			for _, p in { MapLayout.PLAYER_SPAWN, MapLayout.COMPUTER, MapLayout.BILLBOARD } do
				T.expectTrue(not ZoneGates.isInside(index, p[1], p[2]))
			end
			local sx, sz = MapLayout.getShop()
			local bx, bz = MapLayout.getBoutique()
			T.expectTrue(dist(sx, sz, cx, cz) > ZoneGates.RADIUS + 9)
			T.expectTrue(dist(bx, bz, cx, cz) > ZoneGates.RADIUS + 7)
			-- The ring stays on the island, inside the edge railing.
			T.expectTrue(dist(0, 0, cx, cz) + ZoneGates.RADIUS < MapLayout.FENCE_RADIUS - 4)
		end
	end)

	T.it("no decor is cut by a wall, and nothing tall stands close outside to climb over", function()
		for _, index in lockable() do
			local cx, cz = MapLayout.getZoneCenter(index)
			for _, f in MapLayout.getObstacles() do
				local d = dist(f.x, f.z, cx, cz)
				local inside = d + f.radius <= ZoneGates.RADIUS - ZoneGates.WALL_THICKNESS
				local outside = d - f.radius >= ZoneGates.RADIUS + ZoneGates.WALL_THICKNESS
				T.expectTrue(inside or outside, f.name .. " crosses the " .. MapLayout.Zones[index].id .. " wall")
				if outside and f.tall then
					T.expectTrue(
						d - f.radius >= ZoneGates.RADIUS + ZoneGates.CLIMB_CLEARANCE,
						f.name .. " is a step over the wall"
					)
				end
			end
			-- Cloud steps (secret path) never cross a locked ring.
			for _, c in MapLayout.CLOUD_STEPS do
				T.expectTrue(not ZoneGates.isInside(index, c[1], c[3]))
				T.expectTrue(dist(c[1], c[3], cx, cz) - c[4] / 2 > ZoneGates.RADIUS + ZoneGates.CLIMB_CLEARANCE)
			end
		end
	end)
end)
