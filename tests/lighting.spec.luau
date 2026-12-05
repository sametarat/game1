-- 7e: the lighting set-up in default.project.json (Rojo) and the plaza sky agree and stay soft.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local T = require("./TestLib")
local ZoneSky = require("../src/shared/ZoneSky")

return T.describe("Lighting and materials (7e)", function()
	local project = serde.decode("json", fs.readFile("default.project.json"))
	local lighting = project.tree.Lighting

	T.it("Future lighting, light fog, soft bloom and colour correction", function()
		T.expectEqual(lighting["$properties"].Technology, "Future")
		local atmosphere = lighting.Atmosphere["$properties"]
		T.expectTrue(math.abs(atmosphere.Density - 0.25) < 1e-9)
		local bloom = lighting.Bloom["$properties"]
		T.expectTrue(bloom.Intensity <= 0.5 and bloom.Threshold >= 1.5, "bloom is not soft")
		local cc = lighting.ColorCorrection["$properties"]
		T.expectTrue(math.abs(cc.Saturation - 0.15) < 1e-9)
		T.expectTrue(math.abs(cc.Contrast - 0.08) < 1e-9)
	end)

	T.it("the plaza sky theme matches the project's start values (no jump on the first tween)", function()
		local atmosphere = lighting.Atmosphere["$properties"]
		T.expectEqual(ZoneSky.Themes.Plaza.density, atmosphere.Density)
		T.expectEqual(ZoneSky.Themes.Plaza.saturation, lighting.ColorCorrection["$properties"].Saturation)
	end)

	T.it("ground parts use fitting materials", function()
		local builder = fs.readFile("src/server/MapBuilder.luau")
		T.expectTrue(string.find(builder, '"IslandTop".-Enum%.Material%.Grass') ~= nil, "island is not grass")
		T.expectTrue(string.find(builder, '"Plaza".-Enum%.Material%.Slate') ~= nil, "plaza is not stone")
		T.expectTrue(string.find(builder, 'Path",.-Enum%.Material%.Cobblestone') ~= nil, "paths are not cobblestone")
		local layout = fs.readFile("src/shared/MapLayout.luau")
		T.expectTrue(string.find(layout, 'floorMaterial = "Sand"', 1, true) ~= nil, "the ocean zone is not sand")
	end)
end)
