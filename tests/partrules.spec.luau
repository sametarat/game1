local T = require("./TestLib")
local PartRules = require("../src/shared/PartRules")

local function rule(name: string, folder: string, maxSize: number, transparency: number, canCollide: boolean)
	return PartRules.settingsFor({
		name = name,
		folder = folder,
		maxSize = maxSize,
		transparency = transparency,
		canCollide = canCollide,
	})
end

local first = T.describe("Map part rules (7c)", function()
	T.it("every part is anchored and never touch-enabled", function()
		for _, r in { rule("TreeTop", "MixWorld", 8, 0, true), rule("Rune", "MixWorld", 2.8, 0, false) } do
			T.expectTrue(r.anchored)
			T.expectTrue(not r.canTouch)
		end
	end)

	T.it("small decor, see-through parts and the ground cast no shadow; big solid things do", function()
		T.expectTrue(not rule("LanternHead", "MixWorld", 1.6, 0, false).castShadow)
		T.expectTrue(not rule("ShopWindow", "MixWorld", 4.5, 0.3, true).castShadow)
		T.expectTrue(not rule("FenceGuard", "MixWorld", 20, 1, true).castShadow)
		T.expectTrue(not rule("IslandTop", "MixWorld", 260, 0, true).castShadow)
		T.expectTrue(not rule("OceanFloor", "MixWorld", 56, 0, true).castShadow)
		T.expectTrue(not rule("VolcanoPath", "MixWorld", 30, 0, true).castShadow)
		T.expectTrue(rule("TreeTop", "MixWorld", 8, 0, true).castShadow)
		T.expectTrue(rule("Cauldron", "MixWorld", 12, 0, true).castShadow)
		T.expectTrue(rule("CloudStep1", "CloudSteps", 6, 0, true).castShadow)
	end)

	T.it("unreachable scenery neither collides nor answers raycasts; walkable things still do", function()
		local sky = rule("RainbowArch", "SkyLandmarks", 36, 0.2, true)
		T.expectTrue(not sky.canCollide and not sky.canQuery and not sky.castShadow)
		T.expectTrue(not rule("Islet", "MixWorld", 24, 0, true).canCollide)
		T.expectTrue(not rule("Envelope", "HotAirBalloon", 18, 0, true).canCollide)
		local fence = rule("Fence", "MixWorld", 20, 0, true)
		T.expectTrue(fence.canCollide and fence.canQuery)
		local guard = rule("FenceGuard", "MixWorld", 20, 1, true)
		T.expectTrue(guard.canCollide, "the invisible fence guard must still stop players")
		T.expectTrue(rule("CloudStep3", "CloudSteps", 6, 0, true).canCollide)
		local rune = rule("Rune", "MixWorld", 2.8, 0, false)
		T.expectTrue(not rune.canCollide and not rune.canQuery)
	end)
end)

local fs = require("@lune/fs")
local process = require("@lune/process")

local function kind(name: string, folders: { string }, extra: { [string]: any }?)
	local k: any = {
		name = name,
		folders = folders,
		className = "Part",
		hasInteraction = false,
		hasAttributes = false,
	}
	for key, v in extra or {} do
		k[key] = v
	end
	return k
end

local second = T.describe("Map part rules: decor only (urgent fix)", function()
	T.it("plain decor gets the rules", function()
		T.expectTrue(PartRules.isDecor(kind("TreeTop", {})))
		T.expectTrue(PartRules.isDecor(kind("RainbowArch", { "SkyLandmarks" })))
	end)

	T.it("anything a player uses or collects is left alone", function()
		T.expectTrue(not PartRules.isDecor(kind("Shop", {})))
		T.expectTrue(not PartRules.isDecor(kind("MixComputer", {})))
		T.expectTrue(not PartRules.isDecor(kind("Cauldron", {})))
		T.expectTrue(not PartRules.isDecor(kind("PlayerSpawn", {}, { className = "SpawnLocation" })))
		T.expectTrue(not PartRules.isDecor(kind("Anything", {}, { className = "SpawnLocation" })))
		T.expectTrue(not PartRules.isDecor(kind("Spawn_3", { "IngredientSpawns" })))
		T.expectTrue(not PartRules.isDecor(kind("Part", { "IngredientModel", "Spawn_3", "IngredientSpawns" })))
		T.expectTrue(not PartRules.isDecor(kind("Secret_Pearl", { "SecretSpots" })))
		T.expectTrue(not PartRules.isDecor(kind("Leg", { "DisplayTable", "ShopDisplays" })))
		T.expectTrue(not PartRules.isDecor(kind("Lever", {}, { hasInteraction = true })))
		T.expectTrue(not PartRules.isDecor(kind("Marker", {}, { hasAttributes = true })))
	end)

	T.it("prompt parts are built touchable and queryable (collect, secret spots, display Buy)", function()
		local world = fs.readFile("src/server/World.luau")
		T.expectTrue(string.find(world, "part.CanTouch = true\n\tpart.CanQuery = true", 1, true) ~= nil, "spawn point")
		local secret = fs.readFile("src/server/SecretService.luau")
		T.expectTrue(
			string.find(secret, "anchor.CanTouch = true\n\tanchor.CanQuery = true", 1, true) ~= nil,
			"secret spot"
		)
	end)

	T.it("on the built map the interactive parts kept CanTouch and CanQuery", function()
		local result = process.exec("lune", { "run", "scripts/count_parts", "flags" })
		T.expectTrue(result.ok, result.stderr)
		local found = 0
		for name, touch, query in string.gmatch(result.stdout, "FLAG (%w+) touch=(%w+) query=(%w+)") do
			found += 1
			T.expectEqual(touch, "true", name .. " CanTouch")
			T.expectEqual(query, "true", name .. " CanQuery")
		end
		T.expectEqual(found, 5)
	end)

	T.it("the built map keeps the Neon budget (G8: small accents only, <= 20 parts)", function()
		local result = process.exec("lune", { "run", "scripts/count_parts" })
		T.expectTrue(result.ok, result.stderr)
		local neon = tonumber(string.match(result.stdout, "neon=(%d+)"))
		T.expectTrue(neon ~= nil and neon <= 20, "neon=" .. tostring(neon))
	end)
end)

-- One file, one suite: the decor-only cases join the 7c ones.
for _, case in second.cases do
	table.insert(first.cases, case)
end
return first
