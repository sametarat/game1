local T = require("./TestLib")
local CommunityTree = require("../src/shared/CommunityTree")
local MapLayout = require("../src/shared/MapLayout")
local WinterLook = require("../src/shared/WinterLook")

local function segDist(px, pz, ax, az, bx, bz)
	local dx, dz = bx - ax, bz - az
	local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
	return math.sqrt((px - ax - t * dx) ^ 2 + (pz - az - t * dz) ^ 2)
end

return T.describe("Community tree (G18c)", function()
	T.it("the goal grows with the players, within limits", function()
		T.expectEqual(CommunityTree.goalFor(1), 60)
		T.expectEqual(CommunityTree.goalFor(0), 60)
		T.expectTrue(CommunityTree.goalFor(6) > CommunityTree.goalFor(3))
		T.expectEqual(CommunityTree.goalFor(14), 450)
		T.expectEqual(CommunityTree.goalFor(100), 450)
	end)

	T.it("stages come in order, each once, and never go back when players join", function()
		local s = CommunityTree.new(1) -- goal 60
		T.expectEqual(#CommunityTree.add(s, 10, 1), 0)
		local r = CommunityTree.add(s, 5, 1) -- 15 = 25 %
		T.expectEqual(#r, 1)
		T.expectEqual(r[1], 2)
		-- Many players join: the goal grows, the share drops, the stage stays.
		T.expectEqual(#CommunityTree.add(s, 1, 10), 0)
		T.expectEqual(s.stage, 2)
		T.expectTrue(s.goal > 60)
		-- A big gift jumps several stages at once, in order.
		local r2 = CommunityTree.add(s, 1000, 10)
		T.expectEqual(#r2, 3)
		T.expectEqual(r2[1], 3)
		T.expectEqual(r2[3], 5)
		T.expectTrue(CommunityTree.isComplete(s))
		T.expectEqual(s.count, s.goal)
		T.expectEqual(#CommunityTree.add(s, 50, 10), 0)
	end)

	T.it("ignores bad amounts", function()
		local s = CommunityTree.new(2)
		T.expectEqual(#CommunityTree.add(s, -5, 2), 0)
		T.expectEqual(#CommunityTree.add(s, 0 / 0, 2), 0)
		T.expectEqual(s.count, 0)
	end)

	T.it("the card shows the next stage and its target", function()
		local s = CommunityTree.new(1)
		CommunityTree.add(s, 20, 1)
		local v = CommunityTree.view(s)
		T.expectEqual(v.stage, "lights")
		T.expectEqual(v.nextStage, "ornaments")
		T.expectEqual(v.have, 20)
		T.expectEqual(v.need, 30)
		CommunityTree.add(s, 100, 1)
		T.expectEqual(CommunityTree.view(s).nextStage, nil)
	end)

	T.it("stands clear of paths, zones, decor, snowmen and every sight line, within the part budget", function()
		local x, z, r = CommunityTree.footprint()
		T.expectTrue(not MapLayout.isOnPath(x, z, r + 2), "on a path")
		for i = 1, #MapLayout.Zones do
			local cx, cz = MapLayout.getZoneCenter(i)
			T.expectTrue(math.sqrt((cx - x) ^ 2 + (cz - z) ^ 2) > MapLayout.ZONE_RADIUS + r + 4, "in a zone")
		end
		for _, o in MapLayout.getObstacles() do
			local gap = math.sqrt((o.x - x) ^ 2 + (o.z - z) ^ 2) - o.radius - r
			T.expectTrue(gap >= 2, "too close to " .. o.name)
		end
		for _, s in WinterLook.snowmen() do
			T.expectTrue(math.sqrt((s.x - x) ^ 2 + (s.z - z) ^ 2) > r + WinterLook.SNOWMAN_RADIUS + 2)
		end
		-- Spawn -> cauldron, spawn -> billboard ends, cinematic camera -> billboard and cauldron.
		local sx, sz = MapLayout.PLAYER_SPAWN[1], MapLayout.PLAYER_SPAWN[2]
		local bx, bz = MapLayout.BILLBOARD[1], MapLayout.BILLBOARD[2]
		local half = MapLayout.BILLBOARD_SIZE[1] / 2
		local cam = MapLayout.CINEMATIC_CAMERA.position
		local lines = {
			{ sx, sz, 0, 0 },
			{ sx, sz, bx - half, bz },
			{ sx, sz, bx + half, bz },
			{ cam[1], cam[3], bx + half, bz },
			{ cam[1], cam[3], 0, 0 },
			{ MapLayout.COMPUTER[1], MapLayout.COMPUTER[2], 0, 0 },
		}
		for _, l in lines do
			T.expectTrue(segDist(x, z, l[1], l[2], l[3], l[4]) > r + 2, "blocks a sight line")
		end
		T.expectTrue(CommunityTree.partCount() <= CommunityTree.MAX_PARTS)
		-- Tiers touch each other, the first starts above a child's head, the star sits on the top.
		for i = 2, #CommunityTree.TIERS do
			T.expectEqual(CommunityTree.TIERS[i].y, CommunityTree.TIERS[i - 1].y + CommunityTree.TIER_HEIGHT)
		end
		T.expectTrue(CommunityTree.TIERS[1].y >= 8)
		T.expectTrue(CommunityTree.TRUNK_HEIGHT > CommunityTree.TIERS[1].y)
		local top = CommunityTree.TIERS[#CommunityTree.TIERS]
		local starBottom = CommunityTree.HEIGHT - 3.5 - 2 * math.sqrt(2)
		T.expectTrue(starBottom <= top.y + CommunityTree.TIER_HEIGHT, "the star floats")
		T.expectTrue(CommunityTree.HEIGHT >= 60 and CommunityTree.HEIGHT <= 70)
	end)
end)
