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

return T.describe("Map part rules (7c)", function()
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
