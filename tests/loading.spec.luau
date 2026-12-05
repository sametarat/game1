local fs = require("@lune/fs")
local serde = require("@lune/serde")
local T = require("./TestLib")
local LoadingRules = require("../src/first/LoadingRules")
local IntroTour = require("../src/shared/IntroTour")

return T.describe("Loading screen and tour start (7a, 7b)", function()
	T.it("the bar fills stage by stage to exactly 1", function()
		T.expectEqual(LoadingRules.progress("game", 0), 0)
		T.expectTrue(math.abs(LoadingRules.progress("map", 0) - 0.2) < 1e-9)
		T.expectTrue(math.abs(LoadingRules.progress("assets", 0.5) - 0.75) < 1e-9)
		T.expectTrue(math.abs(LoadingRules.progress("assets", 1) - 1) < 1e-9)
		T.expectEqual(LoadingRules.progress("assets", 7), 1)
		local sum = 0
		for _, s in LoadingRules.STAGES do
			sum += s.share
		end
		T.expectTrue(math.abs(sum - 1) < 1e-9)
	end)

	T.it("closes when everything is loaded, or after 12 s at the latest", function()
		T.expectTrue(not LoadingRules.shouldClose(3, false))
		T.expectTrue(LoadingRules.shouldClose(3, true))
		T.expectTrue(LoadingRules.shouldClose(12, false))
		T.expectEqual(LoadingRules.MAX_SECONDS, 12)
	end)

	T.it("says Mixing... in English and Karıştırılıyor... in Turkish", function()
		T.expectEqual(LoadingRules.text("tr-tr"), "Karıştırılıyor...")
		T.expectEqual(LoadingRules.text("en-us"), "Mixing...")
		T.expectEqual(LoadingRules.text(nil), "Mixing...")
	end)

	T.it("runs from ReplicatedFirst, and the server marks the map Ready after it is built", function()
		local project = serde.decode("json", fs.readFile("default.project.json"))
		T.expectEqual(project.tree.ReplicatedFirst.Loading["$path"], "src/first")
		T.expectTrue(fs.isFile("src/first/LoadingScreen.client.luau"))
		local init = fs.readFile("src/server/init.server.luau")
		local built = string.find(init, "SecretService.start", 1, true)
		local ready = string.find(init, 'SetAttribute("Ready", true)', 1, true)
		T.expectTrue(built ~= nil and ready ~= nil and ready > built)
		local screen = fs.readFile("src/first/LoadingScreen.client.luau")
		T.expectTrue(string.find(screen, "PreloadAsync", 1, true) ~= nil)
		T.expectTrue(string.find(screen, "RemoveDefaultLoadingScreen", 1, true) ~= nil)
	end)

	T.it("the tour waits for the loading screen and streams its stops in", function()
		local view = fs.readFile("src/client/IntroTourView.luau")
		T.expectTrue(string.find(view, LoadingRules.DONE_ATTRIBUTE, 1, true) ~= nil)
		T.expectTrue(string.find(view, "RequestStreamAroundAsync", 1, true) ~= nil)
		local points = IntroTour.streamPoints()
		-- Every fixed stop contributes its look-at point and its camera position.
		local fixed = 0
		for _, stop in IntroTour.STOPS do
			if stop.position then
				fixed += 1
			end
		end
		T.expectEqual(#points, fixed * 2)
		T.expectEqual(points[1], IntroTour.STOPS[1].lookAt)
		-- The map is one Persistent model, so landmarks never stream out during the tour.
		local builder = fs.readFile("src/server/MapBuilder.luau")
		T.expectTrue(string.find(builder, "ModelStreamingMode.Persistent", 1, true) ~= nil)
	end)
end)
