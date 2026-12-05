--!strict
-- Short cinematic camera for the result reveal (G10f): the camera glides to a fixed angle from
-- Shared.MapLayout where the cauldron (with the result popping out) is in the front and the giant
-- billboard behind it, holds, then gives control back. Local to this player only; any tap, click
-- or key skips it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local MapLayout = require(ReplicatedStorage.Shared.MapLayout)

local Cinematic = {}

Cinematic.FULL_SECONDS = 3
Cinematic.SHORT_SECONDS = 1.5
Cinematic.FULL_FOR_FIRST_MIXES = 3 -- after this many mixes the short version plays

local playing = 0 -- increases per play; older plays stop themselves
local active = false
local stopCurrent: (() -> ())? = nil
-- The player's normal field of view, read once (a skipped cinematic must never leave it at 60).
local normalFov = if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView else 70

function Cinematic.isPlaying(): boolean
	return active
end

-- How long the cinematic lasts for a player who has mixed `mixesBefore` times already.
function Cinematic.durationFor(mixesBefore: number): number
	return if mixesBefore < Cinematic.FULL_FOR_FIRST_MIXES then Cinematic.FULL_SECONDS else Cinematic.SHORT_SECONDS
end

-- Stops a running cinematic now and gives the camera back (no-op when none is playing).
function Cinematic.stop()
	if stopCurrent then
		stopCurrent()
	end
end

function Cinematic.play(seconds: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	-- A new cinematic replaces a running one: stop it cleanly first.
	if stopCurrent then
		stopCurrent()
	end
	playing += 1
	local myPlay = playing
	active = true
	local spec = MapLayout.CINEMATIC_CAMERA
	local p, l = spec.position, spec.lookAt
	local target = CFrame.lookAt(Vector3.new(p[1], p[2], p[3]), Vector3.new(l[1], l[2], l[3]))
	local oldFov = normalFov
	camera.CameraType = Enum.CameraType.Scriptable
	local glide = math.min(0.5, seconds / 3)
	local move = TweenService:Create(
		camera,
		TweenInfo.new(glide, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ CFrame = target, FieldOfView = spec.fov }
	)
	move:Play()

	local skipConn: RBXScriptConnection? = nil
	local function finish()
		-- Always drop this play's input connection and tween, even if a newer play took over.
		if skipConn then
			skipConn:Disconnect()
			skipConn = nil
		end
		move:Cancel()
		if playing ~= myPlay or not active then
			return
		end
		active = false
		stopCurrent = nil
		camera.FieldOfView = oldFov
		camera.CameraType = Enum.CameraType.Custom
	end
	stopCurrent = finish
	skipConn = UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if
			kind == Enum.UserInputType.Touch
			or kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.Keyboard
			or kind == Enum.UserInputType.Gamepad1
		then
			finish()
		end
	end)
	task.delay(seconds, finish)
end

return Cinematic
