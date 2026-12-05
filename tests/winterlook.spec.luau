local T = require("./TestLib")
local WinterLook = require("../src/shared/WinterLook")
local MapLayout = require("../src/shared/MapLayout")
local ZoneSky = require("../src/shared/ZoneSky")

return T.describe("Winter look (G18b)", function()
	T.it("snowmen stand on the plaza, off the paths, clear of everything else, facing the cauldron", function()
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
			-- Front (-Z rotated by facing) points to the cauldron.
			local fx, fz = -math.sin(s.facing), -math.cos(s.facing)
			T.expectTrue(fx * -s.x + fz * -s.z > 0.99 * d, "faces the cauldron")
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
end)
