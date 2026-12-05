local fs = require("@lune/fs")
local serde = require("@lune/serde")
local T = require("./TestLib")
local LoadingRules = require("../src/first/LoadingRules")
local IntroTour = require("../src/shared/IntroTour")

return T.describe("Loading screen and tour start (7a, 7b)", function()
	T.it("the bar fills in two stages, map then character, to exactly 1", function()
		T.expectEqual(LoadingRules.progress("map", 0), 0)
		T.expectTrue(math.abs(LoadingRules.progress("character", 0) - 0.5) < 1e-9)
		T.expectTrue(math.abs(LoadingRules.progress("character", 1) - 1) < 1e-9)
		T.expectEqual(LoadingRules.progress("character", 7), 1)
		local sum = 0
		for _, s in LoadingRules.STAGES do
			sum += s.share
		end
		T.expectTrue(math.abs(sum - 1) < 1e-9)
	end)

	T.it("waits only for the map flag and the character; preloading runs after it closes", function()
		local screen = fs.readFile("src/first/LoadingScreen.client.luau")
		local loadBody = string.match(screen, "local function load%(%)(.-)\nend\n") or ""
		T.expectTrue(string.find(loadBody, "READY_ATTRIBUTE", 1, true) ~= nil, "map flag")
		T.expectTrue(string.find(loadBody, "CharacterAdded", 1, true) ~= nil, "character")
		T.expectTrue(string.find(loadBody, "HumanoidRootPart", 1, true) ~= nil, "root part")
		for _, banned in { "PreloadAsync", "IsLoaded", "Sound", "Animation" } do
			T.expectEqual(string.find(loadBody, banned, 1, true), nil, banned .. " must not hold the screen")
		end
		-- PreloadAsync only in the background function, started after LoadingDone is set.
		local done = string.find(screen, "SetAttribute(LoadingRules.DONE_ATTRIBUTE, true)", 1, true)
		local bg = string.find(screen, "task.spawn(preloadInBackground)", 1, true)
		T.expectTrue(done ~= nil and bg ~= nil and bg > done)
		T.expectTrue(LoadingRules.FADE_SECONDS <= 0.5)
		T.expectEqual(LoadingRules.TARGET_SECONDS, 3)
	end)

	T.it("LoadTiming marks: map, character, screen closed, first state, first tour frame", function()
		local screen = fs.readFile("src/first/LoadingScreen.client.luau")
		for _, stage in { "mapReady", "characterReady", "screenClosed", "preloadDone" } do
			T.expectTrue(string.find(screen, 'mark("' .. stage .. '")', 1, true) ~= nil, stage)
		end
		T.expectTrue(string.find(fs.readFile("src/client/IntroTourView.luau"), "tourFirstFrame", 1, true) ~= nil)
		T.expectTrue(string.find(fs.readFile("src/client/init.client.luau"), "firstState", 1, true) ~= nil)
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
	T.it("nothing blocks the tour's first frame after the screen closes", function()
		local view = fs.readFile("src/client/IntroTourView.luau")
		local playStart = string.find(view, "function IntroTourView.play", 1, true) :: number
		local runStart = string.find(view, "local function wait(seconds", 1, true) :: number
		local head = string.sub(view, playStart, runStart)
		-- No polling loops and no waiting for the PlayerModule or streaming before the first frame.
		T.expectEqual(string.find(head, "task.wait(", 1, true), nil, "task.wait before the first frame")
		T.expectEqual(string.find(head, "local playerControls = controls()", 1, true), nil, "controls block")
		T.expectTrue(string.find(head, "local found = controls()", 1, true) ~= nil, "controls in background")
		T.expectEqual(string.find(head, "streamed[1]", 1, true), nil, "waiting for streaming")
		T.expectTrue(string.find(head, 'GetAttributeChangedSignal("LoadingDone")', 1, true) ~= nil)
		-- The only yields left: the LoadingDone signal and the character, which the screen already had.
		local _, waits = string.gsub(head, ":Wait%(%)", "")
		T.expectEqual(waits, 2)
	end)
end)
