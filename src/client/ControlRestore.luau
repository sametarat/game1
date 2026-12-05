--!strict
-- Gives the player back their character, controls, camera and HUD after anything that took them
-- away (the first-visit tour, the loading screen). One function for every exit path (normal end,
-- Skip, an error, a timeout): each step runs on its own in pcall, so one failing step never
-- stops the others. No requires and no Roblox globals: every object is passed in, so the Lune
-- tests can run it with stand-ins.

local ControlRestore = {}

export type Deps = {
	camera: any, -- workspace.CurrentCamera
	character: any?, -- the player's current character model
	controls: any?, -- PlayerModule controls (Enable / Disable)
	setHudVisible: ((boolean) -> ())?,
	guis: { any }?, -- overlays to remove (tour captions, loading screen)
	behind: any?, -- CFrame behind the character to start the normal camera from (not the floor)
	customCameraType: any?, -- Enum.CameraType.Custom (tests pass a stand-in)
}

-- The step names, in the order they run (also what a failure report lists).
ControlRestore.STEPS = { "guis", "character", "controls", "camera", "hud" }

-- Runs every step; returns the names of steps that failed (empty when all went well).
function ControlRestore.restore(deps: Deps): { string }
	local failed = {}
	local function step(name: string, fn: () -> ())
		local ok = pcall(fn)
		if not ok then
			table.insert(failed, name)
		end
	end
	step("guis", function()
		local guis: { any } = deps.guis or {}
		for _, gui in guis do
			if gui and gui.Parent then
				gui:Destroy()
			end
		end
	end)
	step("character", function()
		local character = deps.character
		if not character then
			return
		end
		-- Visible again: the local fade a camera or effect may have left (HumanoidRootPart keeps
		-- its own Transparency 1; only the local modifier is reset).
		for _, d in character:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = 0
			end
		end
	end)
	step("controls", function()
		if deps.controls then
			deps.controls:Enable()
		end
	end)
	step("camera", function()
		local camera = deps.camera
		local humanoid = deps.character and deps.character:FindFirstChildOfClass("Humanoid")
		if deps.behind then
			camera.CFrame = deps.behind
		end
		camera.CameraType = deps.customCameraType or Enum.CameraType.Custom
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end)
	step("hud", function()
		if deps.setHudVisible then
			deps.setHudVisible(true)
		end
	end)
	return failed
end

return ControlRestore
