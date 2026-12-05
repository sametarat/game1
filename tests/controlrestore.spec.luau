-- ControlRestore: after the tour or the loading screen the player always gets their character,
-- controls, camera and HUD back, on every exit path (normal end, Skip, error, timeout).
local fs = require("@lune/fs")
local T = require("./TestLib")
local ControlRestore = require("../src/client/ControlRestore")

local function fakePart(class: string)
	return {
		LocalTransparencyModifier = 1,
		IsA = function(self, c)
			return c == class
		end,
	}
end

local function fakeWorld()
	local humanoid = { ClassName = "Humanoid" }
	local parts = { fakePart("BasePart"), fakePart("BasePart"), fakePart("Decal") }
	local character = {
		GetDescendants = function()
			return parts
		end,
		FindFirstChildOfClass = function(_, class)
			return if class == "Humanoid" then humanoid else nil
		end,
	}
	local controls = { enabled = false }
	function controls.Enable(self)
		self.enabled = true
	end
	local camera = { CameraType = "Scriptable", CameraSubject = nil, CFrame = "tourShot" }
	local gui = { Parent = "PlayerGui", destroyed = false }
	function gui.Destroy(self)
		self.destroyed = true
		self.Parent = nil
	end
	local hud = { visible = false }
	return {
		humanoid = humanoid,
		parts = parts,
		character = character,
		controls = controls,
		camera = camera,
		gui = gui,
		hud = hud,
		deps = {
			camera = camera,
			character = character,
			controls = controls,
			guis = { gui },
			behind = "behindPlayer",
			customCameraType = "Custom",
			setHudVisible = function(v)
				hud.visible = v
			end,
		},
	}
end

return T.describe("Control restore after the tour and loading screen", function()
	T.it("gives back visibility, controls, the normal camera on the humanoid, and the HUD", function()
		local w = fakeWorld()
		local failed = ControlRestore.restore(w.deps)
		T.expectEqual(#failed, 0)
		for _, p in w.parts do
			T.expectEqual(p.LocalTransparencyModifier, 0)
		end
		T.expectTrue(w.controls.enabled)
		T.expectEqual(w.camera.CameraType, "Custom")
		T.expectEqual(w.camera.CameraSubject, w.humanoid)
		T.expectEqual(w.camera.CFrame, "behindPlayer") -- not left looking at the floor
		T.expectTrue(w.gui.destroyed)
		T.expectTrue(w.hud.visible)
	end)

	T.it("one failing step does not stop the others", function()
		local w = fakeWorld()
		w.deps.controls = {
			Enable = function()
				error("PlayerModule not ready")
			end,
		}
		w.deps.guis = {
			{
				Parent = "x",
				Destroy = function()
					error("locked")
				end,
			},
		}
		local failed = ControlRestore.restore(w.deps)
		T.expectEqual(table.concat(failed, ","), "guis,controls")
		T.expectEqual(w.camera.CameraType, "Custom")
		T.expectEqual(w.camera.CameraSubject, w.humanoid)
		T.expectTrue(w.hud.visible)
		T.expectEqual(w.parts[1].LocalTransparencyModifier, 0)
	end)

	T.it("works with no character and no controls (tour ended before it started)", function()
		local w = fakeWorld()
		w.deps.character = nil
		w.deps.controls = nil
		w.deps.behind = nil
		T.expectEqual(#ControlRestore.restore(w.deps), 0)
		T.expectEqual(w.camera.CameraType, "Custom")
	end)

	T.it("the tour has one exit that restores, reached by every path", function()
		local view = fs.readFile("src/client/IntroTourView.luau")
		T.expectTrue(string.find(view, "ControlRestore.restore", 1, true) ~= nil)
		T.expectTrue(string.find(view, "xpcall(run :: any", 1, true) ~= nil, "errors must still restore")
		T.expectTrue(string.find(view, "task.delay(total", 1, true) ~= nil, "timeout must restore")
		T.expectTrue(string.find(view, "skipButton.Activated:Connect(finish)", 1, true) ~= nil)
		T.expectTrue(string.find(view, "CharacterAdded:Connect(finish)", 1, true) ~= nil)
		-- Nothing outside ControlRestore switches the camera back by hand.
		local _, customs = string.gsub(view, "CameraType%.Custom", "")
		T.expectEqual(customs, 0)
	end)

	T.it("the loading screen always closes and marks LoadingDone, also after an error", function()
		local screen = fs.readFile("src/first/LoadingScreen.client.luau")
		T.expectTrue(string.find(screen, "pcall(load :: any)", 1, true) ~= nil)
		T.expectTrue(string.find(screen, "task.delay(LoadingRules.MAX_SECONDS + 1, close)", 1, true) ~= nil)
		local _, marks = string.gsub(screen, "SetAttribute%(LoadingRules%.DONE_ATTRIBUTE", "")
		T.expectEqual(marks, 1)
	end)
end)
