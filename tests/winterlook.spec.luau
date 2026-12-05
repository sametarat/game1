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

	T.it(
		"Kar Dede (every height): Ocean gate open for billboard watchers, lower tree open from the cauldron, near the plaza",
		function()
			local Sight = require("./KarDedeSight")
			local x, z = WinterLook.KAR_DEDE[1], WinterLook.KAR_DEDE[2]
			T.expectEqual(table.concat(Sight.problems(x, z), "; "), "")
			-- The check itself sees the trouble at the old spot and the far one (option A).
			T.expectTrue(#Sight.problems(21, -11) >= 2, "old spot hides the gate and the tree")
			T.expectEqual(table.concat(Sight.problems(34, -38), "; "), "too far from the plaza")
			-- The reindeer stay clear of him.
			local Sleigh = require("../src/shared/Sleigh")
			for _, deer in Sleigh.REINDEER do
				local gap = math.sqrt((deer.x - x) ^ 2 + (deer.z - z) ^ 2) - WinterLook.KAR_DEDE_RADIUS
				T.expectTrue(gap > 3, "a reindeer inside Kar Dede")
			end
		end
	)

	T.it("snow piles: three per zone, off paths, clear of spawns, egg and secret spots and decor", function()
		local SecretSpots = require("../src/shared/SecretSpots")
		local Catalog = require("../src/shared/Catalog")
		local piles = WinterLook.snowPiles()
		T.expectEqual(#piles, 3 * #MapLayout.Zones)
		local others = {}
		for i = 1, MapLayout.MAX_SPAWNS do
			local _, x, z = MapLayout.getSpawnPlacement(i)
			table.insert(others, { "spawn", x, z, 0 })
		end
		for zi = 1, #MapLayout.Zones do
			for k = 1, MapLayout.EGG_SPOT_COUNT do
				local x, z = MapLayout.getEggSpot(zi, k)
				table.insert(others, { "egg", x, z, 0 })
			end
		end
		for _, id in Catalog.Elements do
			local element = SecretSpots.get(id)
			for _, c in (element :: any).candidates do
				table.insert(others, { "secret", c[1], c[3], 0 })
			end
		end
		for _, o in MapLayout.getObstacles() do
			table.insert(others, { o.name, o.x, o.z, o.radius })
		end
		for i, p in piles do
			T.expectEqual(p.id, i)
			T.expectTrue(not MapLayout.isOnPath(p.x, p.z, 3), "pile on a path")
			local cx, cz = MapLayout.getZoneCenter(p.zoneIndex)
			T.expectTrue(
				math.sqrt((p.x - cx) ^ 2 + (p.z - cz) ^ 2) < MapLayout.ZONE_RADIUS - 4,
				"pile outside its zone"
			)
			for _, o in others do
				local gap = math.sqrt((o[2] - p.x) ^ 2 + (o[3] - p.z) ^ 2) - o[4]
				T.expectTrue(gap >= 5, "pile " .. i .. " next to " .. o[1])
			end
		end
		T.expectTrue(#piles * WinterLook.PILE_PARTS <= 30)
	end)

	T.it("pile cooldown, and only sane throw directions", function()
		T.expectTrue(WinterLook.canCollect(nil, 10))
		T.expectTrue(not WinterLook.canCollect(100, 100 + WinterLook.PILE_COOLDOWN - 1))
		T.expectTrue(WinterLook.canCollect(100, 100 + WinterLook.PILE_COOLDOWN))
		local x, y, z = WinterLook.throwDirection(3, 0, 4)
		T.expectEqual(x, 0.6)
		T.expectEqual(z, 0.8)
		T.expectEqual(y, 0)
		T.expectEqual(WinterLook.throwDirection(0, 0, 0), nil)
		T.expectEqual(WinterLook.throwDirection(0 / 0, 1, 1), nil)
		T.expectEqual(WinterLook.throwDirection(math.huge, 1, 1), nil)
		T.expectEqual(WinterLook.throwDirection("x", 1, 1), nil)
	end)

	T.it("snowflakes go to the bag, then the stash (capped), and always count", function()
		local PlayerData = require("../src/server/PlayerData")
		local d = PlayerData.newTemplate()
		T.expectTrue(PlayerData.collectSnowflake(d))
		T.expectEqual(d.inventory[#d.inventory], "Snowflake")
		while #d.inventory < PlayerData.bagSize(d) do
			table.insert(d.inventory, "Kitten")
		end
		for _ = 1, 30 do
			T.expectTrue(PlayerData.collectSnowflake(d))
		end
		T.expectEqual(#d.stash, 30)
		T.expectEqual(PlayerData.collectSnowflake(d), false)
		T.expectEqual(d.snowflakes, 32)
		PlayerData.sanitize(d)
		T.expectEqual(#d.stash, 30, "stashed snowflakes survive a reload")
		local old: any = PlayerData.newTemplate()
		old.snowflakes = -4
		old.noSnowballs = "yes"
		PlayerData.sanitize(old)
		T.expectEqual(old.snowflakes, 0)
		T.expectEqual(old.noSnowballs, false)
	end)

	T.it("rolling: walking grows the snowball, capped by walking speed (G18j)", function()
		T.expectEqual(WinterLook.rollSize(0), 1)
		T.expectEqual(WinterLook.rollSize(39.9), 1)
		T.expectEqual(WinterLook.rollSize(40), 2)
		T.expectEqual(WinterLook.rollSize(500), 3)
		T.expectEqual(WinterLook.rollStep(10, 4, 0.5, 16), 14)
		T.expectEqual(WinterLook.rollStep(10, 500, 0.5, 16), 20, "a teleport counts as one fast step")
		T.expectEqual(WinterLook.rollStep(10, 0 / 0, 0.5, 16), 10)
		T.expectEqual(WinterLook.rollStep(10, -3, 0.5, 16), 10)
		-- A giant ball needs at least ~10 s of walking even at full speed.
		local d, ticks = 0, 0
		while WinterLook.rollSize(d) < 3 do
			d = WinterLook.rollStep(d, 1000, WinterLook.ROLL_TICK, WinterLook.WALKSPEED)
			ticks += 1
		end
		T.expectTrue(ticks * WinterLook.ROLL_TICK >= 5, "giant after " .. ticks * WinterLook.ROLL_TICK .. " s")
		T.expectTrue(WinterLook.GIANT_WALKSPEED < WinterLook.WALKSPEED)
		for i = 2, #WinterLook.ROLL do
			T.expectTrue(WinterLook.ROLL[i].points > WinterLook.ROLL[i - 1].points)
		end
	end)

	T.it("hidden Carrots and Coal: a pair in every zone, near its edge, clear of everything (G18j)", function()
		local SecretSpots = require("../src/shared/SecretSpots")
		local Catalog = require("../src/shared/Catalog")
		local secrets = WinterLook.winterSecrets()
		T.expectEqual(#secrets, 2 * #MapLayout.Zones)
		local perZone: { [number]: { [string]: boolean } } = {}
		local others = {}
		for i = 1, MapLayout.MAX_SPAWNS do
			local _, x, z = MapLayout.getSpawnPlacement(i)
			table.insert(others, { "spawn", x, z, 0 })
		end
		for zi = 1, #MapLayout.Zones do
			for k = 1, MapLayout.EGG_SPOT_COUNT do
				local x, z = MapLayout.getEggSpot(zi, k)
				table.insert(others, { "egg", x, z, 0 })
			end
		end
		for _, id in Catalog.Elements do
			for _, c in (SecretSpots.get(id) :: any).candidates do
				table.insert(others, { "secret", c[1], c[3], 0 })
			end
		end
		for _, o in MapLayout.getObstacles() do
			table.insert(others, { o.name, o.x, o.z, o.radius })
		end
		for _, p in WinterLook.snowPiles() do
			table.insert(others, { "snow pile", p.x, p.z, 3 })
		end
		for _, s in secrets do
			T.expectTrue(s.item == "Carrot" or s.item == "Coal")
			T.expectTrue(Catalog.isEventIngredient(s.item))
			perZone[s.zoneIndex] = perZone[s.zoneIndex] or {}
			perZone[s.zoneIndex][s.item] = true
			T.expectTrue(not MapLayout.isOnPath(s.x, s.z, 3), "secret on a path")
			local cx, cz = MapLayout.getZoneCenter(s.zoneIndex)
			local r = math.sqrt((s.x - cx) ^ 2 + (s.z - cz) ^ 2)
			T.expectTrue(r >= 12 and r < MapLayout.ZONE_RADIUS - 2, "secret " .. s.id .. " not near the edge")
			for _, o in others do
				T.expectTrue(
					math.sqrt((o[2] - s.x) ^ 2 + (o[3] - s.z) ^ 2) - o[4] >= 4,
					"secret " .. s.id .. " next to " .. o[1]
				)
			end
		end
		for zi = 1, #MapLayout.Zones do
			T.expectTrue(perZone[zi].Carrot and perZone[zi].Coal, MapLayout.Zones[zi].id)
		end
		T.expectTrue(WinterLook.SECRET_COOLDOWN >= 300, "a long refill")
		T.expectTrue(WinterLook.SECRET_GLOW < WinterLook.SECRET_HINT)
	end)
end)
