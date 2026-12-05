local T = require("./TestLib")
local WinterLook = require("../src/shared/WinterLook")
local MapLayout = require("../src/shared/MapLayout")
local ZoneSky = require("../src/shared/ZoneSky")

return T.describe("Winter look (G18b)", function()
	T.it("snowmen stand on the plaza, off the paths, clear of everything else, facing outwards", function()
		local list = WinterLook.snowmen()
		T.expectEqual(#list, 3)
		local r = WinterLook.SNOWMAN_RADIUS
		for _, s in list do
			local d = math.sqrt(s.x * s.x + s.z * s.z)
			T.expectTrue(d + r < MapLayout.PLAZA_RADIUS, "inside the plaza")
			T.expectTrue(not MapLayout.isOnPath(s.x, s.z, r + 1), "off the paths")
			for _, o in MapLayout.getObstacles() do
				local gap = math.sqrt((o.x - s.x) ^ 2 + (o.z - s.z) ^ 2) - o.radius - r
				T.expectTrue(gap >= 2, "room to walk past " .. o.name)
			end
			-- Front (-Z rotated by facing) points away from the cauldron.
			local fx, fz = -math.sin(s.facing), -math.cos(s.facing)
			T.expectTrue(fx * s.x + fz * s.z > 0.99 * d, "faces outwards")
		end
	end)

	T.it("less snow on phones and with Reduce effects", function()
		local desktop = WinterLook.snowRate(false, false)
		local touch = WinterLook.snowRate(true, false)
		T.expectTrue(touch < desktop)
		T.expectTrue(WinterLook.snowRate(true, true) < touch)
		T.expectEqual(WinterLook.snowRate(false, true), WinterLook.snowRate(true, true))
	end)

	T.it("stays within the part budget and the light strings fit one beam", function()
		local roofs = 3 -- two shop roof slopes and the boutique roof
		T.expectTrue(WinterLook.partCount(#WinterLook.trees(), roofs) <= WinterLook.MAX_PARTS)
		T.expectTrue(#WinterLook.trees() > 0)
		T.expectTrue(WinterLook.LIGHT_SEGMENTS * 2 <= 20, "ColorSequence holds at most 20 keypoints")
	end)

	T.it("the winter sky replaces only the plaza share and stays readable", function()
		local w = ZoneSky.withWinter({ Plaza = 0.7, Ocean = 0.3 }, true)
		T.expectEqual(w.Plaza, nil)
		T.expectEqual(w[ZoneSky.WINTER], 0.7)
		T.expectEqual(w.Ocean, 0.3)
		T.expectEqual(ZoneSky.withWinter({ Plaza = 1 }, false).Plaza, 1)
		local theme = ZoneSky.blend(ZoneSky.withWinter({ Plaza = 1 }, true))
		T.expectEqual(theme.clockTime, ZoneSky.Themes.WinterPlaza.clockTime)
		local keys = 0
		for key in ZoneSky.Themes.Plaza :: any do
			keys += 1
			T.expectTrue((ZoneSky.Themes.WinterPlaza :: any)[key] ~= nil, key)
		end
		T.expectTrue(keys > 0)
	end)

	T.it("Kar Dede stands next to the tree, clear of paths, decor, snowmen, the tree and the sight lines", function()
		local CommunityTree = require("../src/shared/CommunityTree")
		local x, z = WinterLook.KAR_DEDE[1], WinterLook.KAR_DEDE[2]
		local r = WinterLook.KAR_DEDE_RADIUS
		T.expectTrue(not MapLayout.isOnPath(x, z, r + 1.5), "on a path")
		local others = MapLayout.getObstacles()
		local tx, tz, tr = CommunityTree.footprint()
		table.insert(others, { name = "Tree", x = tx, z = tz, radius = tr })
		for _, s in WinterLook.snowmen() do
			table.insert(others, { name = "Snowman", x = s.x, z = s.z, radius = WinterLook.SNOWMAN_RADIUS })
		end
		for _, o in others do
			local gap = math.sqrt((o.x - x) ^ 2 + (o.z - z) ^ 2) - o.radius - r
			T.expectTrue(gap >= 2, "too close to " .. o.name)
		end
		T.expectTrue(math.sqrt((tx - x) ^ 2 + (tz - z) ^ 2) < 20, "next to the tree")
		local function segDist(px, pz, ax, az, bx, bz)
			local dx, dz = bx - ax, bz - az
			local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
			return math.sqrt((px - ax - t * dx) ^ 2 + (pz - az - t * dz) ^ 2)
		end
		local cam = MapLayout.CINEMATIC_CAMERA.position
		local half = MapLayout.BILLBOARD_SIZE[1] / 2
		local by = MapLayout.BILLBOARD[2]
		for _, l in
			{
				{ 0, 55, 0, 0 },
				{ 0, 55, -half, by },
				{ 0, 55, half, by },
				{ cam[1], cam[3], half, by },
				{ cam[1], cam[3], 0, 0 },
				{ 0, 12, 0, 0 },
			}
		do
			T.expectTrue(segDist(x, z, l[1], l[2], l[3], l[4]) > r + 2, "blocks a sight line")
		end
		-- The plaza gift box sits on the snowmen's free diagonal.
		for _, s in WinterLook.snowmen() do
			local d = math.sqrt((s.x - MapLayout.GIFT_BOX[1]) ^ 2 + (s.z - MapLayout.GIFT_BOX[2]) ^ 2)
			T.expectTrue(d > 6, "gift box next to a snowman")
		end
	end)
end)
