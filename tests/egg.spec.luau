local T = require("./TestLib")
local EggHunt = require("../src/server/EggHunt")
local PlayerData = require("../src/server/PlayerData")
local RecipeBook = require("../src/server/RecipeBook")
local MapLayout = require("../src/shared/MapLayout")
local Catalog = require("../src/shared/Catalog")

local function dist(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- A player who has mixed before, holding the two ingredients of `key`.
local function readyToMix(key: string)
	local d = PlayerData.newTemplate()
	d.progress.unlockedZones.SlimeLab = true -- past the first-lock help (G16)
	d.stats.totalMixes = 5
	local a, b = Catalog.parseKey(key)
	d.inventory = { a :: string, b :: string }
	return d
end

local function rareOrEpicKeys(): { string }
	local list = {}
	for _, key in RecipeBook.getRecipeKeys() do
		local info = Catalog.Results[RecipeBook.getResultForKey(key) :: string]
		if info.rarity == "Rare" or info.rarity == "Epic" then
			table.insert(list, key)
		end
	end
	return list
end

return T.describe("EggHunt", function()
	T.it("every Rare/Epic recipe lands in a zone of one of its ingredients", function()
		local keys = rareOrEpicKeys()
		T.expectTrue(#keys >= 10)
		for _, key in keys do
			local a, b = Catalog.parseKey(key)
			local zones = EggHunt.zonesFor(key)
			T.expectTrue(#zones >= 1, key .. " has no zone")
			for roll = 0, 9 do
				local zone, spot = EggHunt.pickSpot(key, roll / 10, roll / 10)
				-- Only event ingredients (G18j Carrot + Coal): any zone is fine.
				local found = Catalog.isEventIngredient(a) and Catalog.isEventIngredient(b)
				for _, id in MapLayout.Zones[zone].ingredients do
					found = found or id == a or id == b
				end
				T.expectTrue(found, key .. " landed in " .. MapLayout.Zones[zone].id)
				T.expectTrue(spot >= 1 and spot <= MapLayout.EGG_SPOT_COUNT)
			end
		end
	end)

	T.it("two eggs never share a hide spot while another is free", function()
		local key = "Kitten+Rocket" -- Kitten (Toy Market) and Rocket (Volcano)
		local occupied = {}
		local seen = {}
		local total = #EggHunt.zonesFor(key) * MapLayout.EGG_SPOT_COUNT
		for i = 1, total do
			local zone, spot = EggHunt.pickSpot(key, 0.3, 0.3, occupied)
			local k = EggHunt.spotKey(zone, spot)
			T.expectTrue(not seen[k], "spot reused while others were free: " .. k)
			seen[k] = true
			occupied[k] = true
		end
		-- All taken: still returns a valid spot instead of failing.
		local zone, spot = EggHunt.pickSpot(key, 0.3, 0.3, occupied)
		T.expectTrue(zone >= 1 and spot >= 1)
		-- Relocating on rejoin moves off a taken spot within the same zone.
		local egg = { resultId = "AstroKitty", recipeKey = key, zone = 1, spot = 2, createdAt = 0 }
		T.expectEqual(EggHunt.relocate(egg, {}), 2)
		local moved = EggHunt.relocate(egg, { [EggHunt.spotKey(1, 2)] = true })
		T.expectTrue(moved ~= 2)
	end)

	T.it("an egg opens by itself after the expiry time, also during the session", function()
		local egg = { resultId = "AstroKitty", recipeKey = "Kitten+Rocket", zone = 1, spot = 1, createdAt = 100 }
		T.expectEqual(EggHunt.secondsLeft(egg, 100), EggHunt.EXPIRE_SECONDS)
		T.expectEqual(EggHunt.secondsLeft(egg, 100 + EggHunt.EXPIRE_SECONDS + 50), 0)
	end)

	T.it("only first-time Rare/Epic discoveries after the first mix become eggs", function()
		T.expectTrue(EggHunt.isEligible("AstroKitty", true, 3)) -- Rare
		T.expectTrue(EggHunt.isEligible("JetShark", true, 3)) -- Epic
		T.expectTrue(not EggHunt.isEligible("PlushKitty", true, 3)) -- Common
		T.expectTrue(not EggHunt.isEligible("AstroKitty", false, 3))
		T.expectTrue(not EggHunt.isEligible("AstroKitty", true, 0))
		T.expectTrue(not EggHunt.isEligible(Catalog.GLOOP, true, 3))
	end)

	T.it("hide spots are on the zone floor, clear of objects and spawns, 10+ apart", function()
		for zone = 1, #MapLayout.Zones do
			local cx, cz = MapLayout.getZoneCenter(zone)
			local spots = {}
			for spot = 1, MapLayout.EGG_SPOT_COUNT do
				local x, z = MapLayout.getEggSpot(zone, spot)
				local label = MapLayout.Zones[zone].id .. " spot " .. spot
				-- On the zone floor (walkable, reachable over the path) and inside the fence.
				T.expectTrue(dist(x, z, cx, cz) <= MapLayout.ZONE_RADIUS - 2.5, label .. " off the floor")
				T.expectTrue(dist(x, z, 0, 0) < MapLayout.FENCE_RADIUS - 5, label .. " near the fence")
				for _, o in MapLayout.getObstacles() do
					T.expectTrue(dist(x, z, o.x, o.z) >= o.radius + 2.5, label .. " inside " .. o.name)
				end
				for _, d in MapLayout.getDecor() do
					T.expectTrue(dist(x, z, d.x, d.z) >= d.radius + 2.5, label .. " inside decor " .. d.name)
				end
				for _, other in spots do
					T.expectTrue(dist(x, z, other[1], other[2]) >= 10, label .. " too close to another spot")
				end
				table.insert(spots, { x, z })
			end
		end
		for i = 1, MapLayout.MAX_SPAWNS do
			local _, x, z = MapLayout.getSpawnPlacement(i)
			for zone = 1, #MapLayout.Zones do
				for spot = 1, MapLayout.EGG_SPOT_COUNT do
					local ex, ez = MapLayout.getEggSpot(zone, spot)
					T.expectTrue(dist(x, z, ex, ez) >= 6, "spawn " .. i .. " on an egg spot")
				end
			end
		end
	end)

	T.it("a new Rare discovery becomes a pending egg and grants nothing yet", function()
		local d = readyToMix("Kitten+Rocket") -- AstroKitty, Rare
		local coins = d.coins
		PlayerData.startBrew(d, 1, 2)
		local o = PlayerData.finishBrew(d, 1000, { 0.1, 0.9 }) :: any
		T.expectTrue(o.egg ~= nil)
		T.expectEqual(o.reward, 0)
		T.expectEqual(d.coins, coins)
		T.expectEqual(d.collection.AstroKitty, nil)
		T.expectEqual(d.discovered["Kitten+Rocket"], nil)
		T.expectEqual(d.pendingEgg.resultId, "AstroKitty")
		T.expectEqual(d.pendingEgg.createdAt, 1000)
		T.expectEqual(d.stats.totalMixes, 6)
		-- The client state only says an egg exists.
		local s = PlayerData.toClientState(d, 0) :: any
		T.expectTrue(s.hasEgg)
	end)

	T.it("no new mix while an egg waits", function()
		local d = readyToMix("Kitten+Rocket")
		PlayerData.startBrew(d, 1, 2)
		PlayerData.finishBrew(d, 0)
		d.inventory = { "Kitten", "Plushie" }
		local p, err = PlayerData.startBrew(d, 1, 2)
		T.expectEqual(p, nil)
		T.expectEqual(err, "EggPending")
		T.expectEqual(#d.inventory, 2)
	end)

	T.it("breaking grants the result and reward exactly once", function()
		local d = readyToMix("DinoEgg+Rocket") -- RocketRex, Epic
		PlayerData.startBrew(d, 1, 2)
		PlayerData.finishBrew(d, 0)
		local coins = d.coins
		local o = PlayerData.breakEgg(d) :: any
		T.expectEqual(o.resultId, "RocketRex")
		T.expectTrue(o.isNewDiscovery)
		T.expectEqual(o.reward, Catalog.DISCOVERY_REWARD.Epic)
		T.expectEqual(d.coins, coins + o.reward)
		T.expectEqual(d.collection.RocketRex, 1)
		T.expectTrue(d.discovered["DinoEgg+Rocket"])
		T.expectEqual(d.stats.discoveries, 1)
		T.expectEqual(d.pendingEgg, nil)
		T.expectEqual(PlayerData.breakEgg(d), nil)
		T.expectEqual(d.coins, coins + o.reward)
		T.expectEqual(d.collection.RocketRex, 1)
		-- The same recipe again is a normal (non-new) mix, no second egg.
		d.inventory = { "DinoEgg", "Rocket" }
		PlayerData.startBrew(d, 1, 2)
		local again = PlayerData.finishBrew(d, 0) :: any
		T.expectEqual(again.egg, nil)
		T.expectTrue(not again.isNewDiscovery)
		T.expectEqual(d.collection.RocketRex, 2)
	end)

	T.it("commons and the very first mix open right away", function()
		local d = readyToMix("Kitten+Plushie") -- PlushKitty, Common
		PlayerData.startBrew(d, 1, 2)
		T.expectEqual((PlayerData.finishBrew(d, 0) :: any).egg, nil)
		local first = PlayerData.newTemplate()
		first.inventory = { "Kitten", "Rocket" }
		PlayerData.startBrew(first, 1, 2)
		T.expectEqual((PlayerData.finishBrew(first, 0) :: any).egg, nil)
		T.expectEqual(first.collection.AstroKitty, 1)
	end)

	T.it("pending eggs survive save/load, bad ones are dropped, old ones expire", function()
		local d = readyToMix("Kitten+Rocket")
		PlayerData.startBrew(d, 1, 2)
		PlayerData.finishBrew(d, 100)
		local loaded = table.clone(d)
		PlayerData.sanitize(loaded)
		T.expectEqual(loaded.pendingEgg.resultId, "AstroKitty")
		T.expectTrue(not EggHunt.isExpired(loaded.pendingEgg, 100 + EggHunt.EXPIRE_SECONDS))
		T.expectTrue(EggHunt.isExpired(loaded.pendingEgg, 101 + EggHunt.EXPIRE_SECONDS))

		for _, bad in
			{
				{ resultId = "JetShark", recipeKey = "Kitten+Rocket", zone = 1, spot = 1, createdAt = 0 }, -- wrong result
				{ resultId = "AstroKitty", recipeKey = "Kitten+Rocket", zone = 9, spot = 1, createdAt = 0 },
				{ resultId = "AstroKitty", recipeKey = "Kitten+Rocket", zone = 1, spot = 0, createdAt = 0 },
				"egg",
			} :: { any }
		do
			local copy: any = table.clone(d)
			copy.pendingEgg = bad
			PlayerData.sanitize(copy)
			T.expectEqual(copy.pendingEgg, nil)
		end
		-- Already discovered (e.g. granted on another server): drop it, no double reward.
		local copy: any = table.clone(d)
		copy.discovered = { ["Kitten+Rocket"] = true }
		PlayerData.sanitize(copy)
		T.expectEqual(copy.pendingEgg, nil)
	end)
end)
