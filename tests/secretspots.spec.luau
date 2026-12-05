local T = require("./TestLib")
local Progression = require("../src/shared/Progression")
local SecretSpots = require("../src/shared/SecretSpots")
local MapLayout = require("../src/shared/MapLayout")
local Catalog = require("../src/shared/Catalog")
local PlayerData = require("../src/server/PlayerData")

local function dist(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

local function zoneIndexOf(id: string): number
	for i, zone in MapLayout.Zones do
		if zone.id == id then
			return i
		end
	end
	error("no zone " .. id)
end

-- Every zone open (zone locks are tested in progression.spec).
local function openAll(d: any): any
	for zone in Progression.ZONE_UNLOCKS do
		d.progress.unlockedZones[zone] = true
	end
	return d
end

return T.describe("Hidden Discovery Spots", function()
	T.it("every zone has its own element(s), 6-8 candidates each, only from these spots", function()
		local wanted = {
			Pearl = "Ocean",
			RainbowDust = "Ocean",
			LavaCrystal = "Volcano",
			SlimeCore = "SlimeLab",
			CloudPuff = "ToyMarket",
		}
		T.expectEqual(#SecretSpots.Elements, 5)
		for _, element in SecretSpots.Elements do
			T.expectEqual(element.zone, wanted[element.id], element.id)
			T.expectTrue(
				#element.candidates >= 6 and #element.candidates <= 8,
				element.id .. " " .. #element.candidates
			)
			T.expectTrue(Catalog.isElement(element.id), element.id .. " not a catalogue element")
			T.expectEqual(element.catalyst, Catalog.IngredientInfo[element.id].catalyst)
			-- Never spawned at an ingredient spawn point, never in a zone's spawn list.
			for _, zone in MapLayout.Zones do
				T.expectTrue(table.find(zone.ingredients, element.id) == nil, element.id .. " spawns in " .. zone.id)
			end
		end
		T.expectEqual(table.concat(SecretSpots.zones(), ","), "Volcano,Ocean,ToyMarket,SlimeLab")
	end)

	T.it("ground candidates are safe: inside the zone, off the path, clear of objects, eggs and spawns", function()
		local obstacles = MapLayout.getObstacles()
		for _, element in SecretSpots.Elements do
			if element.id ~= "CloudPuff" then
				local cx, cz = MapLayout.getZoneCenter(zoneIndexOf(element.zone))
				for i, c in element.candidates do
					local name = element.id .. " " .. i
					T.expectTrue(dist(c[1], c[3], cx, cz) <= MapLayout.ZONE_RADIUS - 3, name .. " leaves the zone")
					T.expectTrue(not MapLayout.isOnPath(c[1], c[3], 1), name .. " on a path")
					for _, o in obstacles do
						T.expectTrue(dist(c[1], c[3], o.x, o.z) >= o.radius + 2, name .. " inside " .. o.name)
					end
					for s = 1, MapLayout.MAX_SPAWNS do
						local _, x, z = MapLayout.getSpawnPlacement(s)
						T.expectTrue(dist(c[1], c[3], x, z) >= 4, name .. " on spawn " .. s)
					end
					for zi = 1, #MapLayout.Zones do
						for e = 1, MapLayout.EGG_SPOT_COUNT do
							local x, z = MapLayout.getEggSpot(zi, e)
							T.expectTrue(dist(c[1], c[3], x, z) >= 4, name .. " on an egg spot")
						end
					end
					-- Lava Crystal: well away from the lava pool in the Volcano centre.
					if element.id == "LavaCrystal" then
						T.expectTrue(dist(c[1], c[3], cx, cz) >= 8, name .. " near the lava")
					end
				end
			end
		end
	end)

	T.it("candidates of one zone are at least 6 studs apart", function()
		local byZone = {}
		for _, element in SecretSpots.Elements do
			byZone[element.zone] = byZone[element.zone] or {}
			for _, c in element.candidates do
				for _, other in byZone[element.zone] do
					T.expectTrue(dist(c[1], c[3], other[1], other[3]) >= 6 or math.abs(c[2] - other[2]) >= 2)
				end
				table.insert(byZone[element.zone], c)
			end
		end
	end)

	T.it("Cloud Steps are jumpable, inside the fence, clear of the shop; Cloud Puffs sit on them", function()
		local steps = MapLayout.CLOUD_STEPS
		T.expectTrue(#steps >= 6)
		local shopX, shopZ = MapLayout.getShop()
		local w, d = MapLayout.SHOP_SIZE[1], MapLayout.SHOP_SIZE[2]
		for i, s in steps do
			local half = s[4] / 2
			T.expectTrue(dist(s[1], s[3], 0, 0) + half * 1.5 <= MapLayout.FENCE_RADIUS - 1, "step " .. i .. " fence")
			-- Not inside the shop box (with a 1 stud margin).
			local clearX = math.abs(s[1] - shopX) >= w / 2 + half + 1
			local clearZ = math.abs(s[3] - shopZ) >= d / 2 + half + 1
			T.expectTrue(clearX or clearZ, "step " .. i .. " in the shop")
			T.expectTrue(s[2] <= 12, "step " .. i .. " too high for a safe fall")
			if i > 1 then
				local p = steps[i - 1]
				local rise = math.abs(s[2] - p[2])
				local gap = dist(s[1], s[3], p[1], p[3]) - s[4] / 2 - p[4] / 2
				T.expectTrue(rise <= 3, "step " .. i .. " rise " .. rise)
				T.expectTrue(gap <= 4.5, "step " .. i .. " gap " .. gap)
			end
		end
		-- The first and last step can be reached from the grass.
		T.expectTrue(steps[1][2] <= 3 and steps[#steps][2] <= 3)
		local cloud = SecretSpots.get("CloudPuff") :: any
		for i, c in cloud.candidates do
			local onStep = false
			for _, s in steps do
				if dist(c[1], c[3], s[1], s[3]) < 0.01 and math.abs(c[2] - (s[2] + SecretSpots.HOVER)) < 0.01 then
					onStep = true
				end
			end
			T.expectTrue(onStep, "cloud puff " .. i .. " not on a step")
		end
	end)

	T.it("picking the next candidate never repeats the current one (fixed seed)", function()
		local random = SecretSpots.newRandom(12345)
		for _, count in { 2, 6, 7, 8 } do
			local current = SecretSpots.pickNext(count, nil, random())
			local seen = { [current] = true }
			for _ = 1, 400 do
				local nextIndex = SecretSpots.pickNext(count, current, random())
				T.expectTrue(nextIndex ~= current, "repeat at count " .. count)
				T.expectTrue(nextIndex >= 1 and nextIndex <= count)
				seen[nextIndex] = true
				current = nextIndex
			end
			for k = 1, count do
				T.expectTrue(seen[k], "candidate " .. k .. " of " .. count .. " never picked")
			end
		end
		-- Edge rolls stay in range.
		T.expectEqual(SecretSpots.pickNext(7, 7, 0.9999999), 6)
		T.expectEqual(SecretSpots.pickNext(7, 1, 0), 2)
		T.expectEqual(SecretSpots.pickNext(1, 1, 0.5), 1)
	end)

	T.it("the same seed gives the same spots; another seed gives others", function()
		local a = SecretSpots.newRotation(42, 0)
		local b = SecretSpots.newRotation(42, 0)
		local c = SecretSpots.newRotation(7, 0)
		local same, differs = true, false
		for _, element in SecretSpots.Elements do
			same = same and a.current[element.id] == b.current[element.id]
			differs = differs or a.current[element.id] ~= c.current[element.id]
		end
		T.expectTrue(same)
		T.expectTrue(differs)
		local r1, r2 = SecretSpots.newRandom(99), SecretSpots.newRandom(99)
		for _ = 1, 20 do
			local x = r1()
			T.expectEqual(x, r2())
			T.expectTrue(x >= 0 and x < 1)
		end
	end)

	T.it("rotates every 15 minutes, to a different candidate each time", function()
		T.expectEqual(SecretSpots.ROTATION_SECONDS, 900)
		local rotation = SecretSpots.newRotation(2024, 1000)
		local before = table.clone(rotation.current)
		T.expectEqual(#SecretSpots.advance(rotation, 1000 + 899), 0)
		T.expectEqual(rotation.current.Pearl, before.Pearl)
		for step = 1, 10 do
			local now = 1000 + step * 900
			local previous = table.clone(rotation.current)
			local moved = SecretSpots.advance(rotation, now)
			T.expectEqual(#moved, #SecretSpots.Elements)
			for _, element in SecretSpots.Elements do
				T.expectTrue(rotation.current[element.id] ~= previous[element.id], element.id .. " stayed")
			end
			T.expectEqual(rotation.nextAt, now + 900)
			T.expectEqual(#SecretSpots.advance(rotation, now + 1), 0)
		end
		-- A long stall moves once and restarts the clock.
		local moved = SecretSpots.advance(rotation, 1000 + 11 * 900 + 5000)
		T.expectEqual(#moved, #SecretSpots.Elements)
		T.expectEqual(rotation.nextAt, 1000 + 11 * 900 + 5000 + 900)
	end)

	T.it("collection is personal and once per spot, with no daily limit", function()
		local alice, bob = openAll(PlayerData.newTemplate()), openAll(PlayerData.newTemplate())
		local r1 = PlayerData.collectSecret(alice, "Pearl", 3) :: any
		T.expectTrue(r1 ~= nil)
		T.expectTrue(r1.firstOfType)
		T.expectEqual(alice.inventory[1], "Pearl")
		-- Alice taking it does not take it from Bob.
		local r2 = PlayerData.collectSecret(bob, "Pearl", 3) :: any
		T.expectTrue(r2 ~= nil and r2.firstOfType)
		-- The same spot only once per player.
		local again, err = PlayerData.collectSecret(alice, "Pearl", 3)
		T.expectEqual(again, nil)
		T.expectEqual(err, "AlreadyCollected")
		T.expectEqual(#alice.inventory, 1)
		-- After the element moves, the new spot can be collected; no longer the first of its type.
		local r3 = PlayerData.collectSecret(alice, "Pearl", 5) :: any
		T.expectTrue(r3 ~= nil and not r3.firstOfType)
		-- Every spot of every element, one after another: no daily cap (bag emptied in between).
		local total = 0
		for _, element in SecretSpots.Elements do
			for index = 1, #element.candidates do
				table.clear(bob.inventory)
				if PlayerData.collectSecret(bob, element.id, index) then
					total += 1
				end
			end
		end
		local all = 0
		for _, element in SecretSpots.Elements do
			all += #element.candidates
		end
		T.expectEqual(total, all - 1) -- all but the Pearl spot Bob already had
	end)

	T.it("rejects bad input and a full bag, and keeps the spot for later", function()
		local d = openAll(PlayerData.newTemplate())
		for _, bad in { { "Kitten", 1 }, { "Pearl", 0 }, { "Pearl", 99 }, { "Pearl", 1.5 }, { "Nope", 1 }, { 5, 1 } } do
			T.expectEqual((PlayerData.collectSecret(d, bad[1], bad[2])), nil)
		end
		T.expectEqual((PlayerData.collectSecret(d, "Pearl", "1" :: any)), nil)
		for _ = 1, 10 do
			table.insert(d.inventory, "Kitten")
		end
		local r, err = PlayerData.collectSecret(d, "Pearl", 1)
		T.expectEqual(r, nil)
		T.expectEqual(err, "InventoryFull")
		T.expectEqual(d.secretSpots["Pearl:1"], nil)
	end)

	T.it("save data is sanitised and the client state carries it as a copy", function()
		local d: any = PlayerData.newTemplate()
		d.secretSpots = { ["Pearl:1"] = true, ["Pearl:99"] = true, ["Kitten:1"] = true, x = true, ["SlimeCore:2"] = 1 }
		PlayerData.sanitize(d)
		T.expectTrue(d.secretSpots["Pearl:1"])
		T.expectEqual(d.secretSpots["Pearl:99"], nil)
		T.expectEqual(d.secretSpots["Kitten:1"], nil)
		T.expectEqual(d.secretSpots["SlimeCore:2"], nil)
		local old: any = PlayerData.newTemplate()
		old.secretSpots = nil
		PlayerData.sanitize(old)
		T.expectEqual(next(old.secretSpots), nil)
		local state = PlayerData.toClientState(d, 0)
		T.expectTrue(state.secretSpots["Pearl:1"])
		state.secretSpots["CloudPuff:1"] = true
		T.expectEqual(d.secretSpots["CloudPuff:1"], nil)
	end)

	T.it("the shop never sells a special element", function()
		local d = PlayerData.newTemplate()
		d.coins = 1000
		local ok, err = PlayerData.buyIngredient(d, "Pearl")
		T.expectTrue(not ok)
		T.expectEqual(err, "InvalidIngredient")
		T.expectTrue((PlayerData.buyIngredient(d, "Kitten")))
	end)

	T.it("Map page counts element types per zone (not spots) and shows the rest as unknown", function()
		local spots = {}
		local summary = SecretSpots.mapSummary(spots)
		T.expectEqual(#summary, 4)
		local total = 0
		for _, z in summary do
			T.expectEqual(z.found, 0)
			T.expectTrue(not z.complete)
			total += z.total
		end
		T.expectEqual(total, 5)
		SecretSpots.collect(spots, "Pearl", 1)
		SecretSpots.collect(spots, "Pearl", 2) -- a second Pearl spot is still one type
		summary = SecretSpots.mapSummary(spots)
		local ocean = summary[2]
		T.expectEqual(ocean.zone, "Ocean")
		T.expectEqual(ocean.found, 1)
		T.expectEqual(ocean.total, 2)
		T.expectEqual(ocean.elements[1].id, "Pearl")
		T.expectTrue(ocean.elements[1].found)
		T.expectTrue(not ocean.elements[2].found)
		T.expectTrue(not ocean.complete)
	end)

	T.it("finding every type of a zone reports zoneSecretsComplete once", function()
		local spots = {}
		local r1 = SecretSpots.collect(spots, "Pearl", 1) :: any
		T.expectEqual(r1.zoneCompleted, nil)
		local r2 = SecretSpots.collect(spots, "RainbowDust", 4) :: any
		T.expectEqual(r2.zoneCompleted, "Ocean")
		local r3 = SecretSpots.collect(spots, "RainbowDust", 5) :: any
		T.expectEqual(r3.zoneCompleted, nil)
		local r4 = SecretSpots.collect(spots, "CloudPuff", 1) :: any
		T.expectEqual(r4.zoneCompleted, "ToyMarket")
		T.expectTrue(SecretSpots.isZoneComplete(spots, "Ocean"))
		T.expectTrue(not SecretSpots.isZoneComplete(spots, "Volcano"))
		T.expectTrue(not SecretSpots.isZoneComplete(spots, "Plaza"))
	end)

	T.it("pet hook: the nearest placed element", function()
		local id, d = SecretSpots.nearest({ 0, 0, 0 }, { Pearl = { 10, 0, 0 }, SlimeCore = { 0, 0, -4 } })
		T.expectEqual(id, "SlimeCore")
		T.expectEqual(d, 4)
		T.expectEqual((SecretSpots.nearest({ 0, 0, 0 }, {})), nil)
	end)
end)
