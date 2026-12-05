--!strict
-- Winter Mix on this client (G18b): light snow falling around the camera (fewer flakes on
-- phones and with "Reduce effects") and faint aurora ribbons high above the plaza. Built when
-- the event starts and removed when it ends (Client.EventsClient). The winter sky itself is
-- Client.SkyController (ZoneSky.withWinter); the world decor is Server.WinterDecor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local EventsClient = require(script.Parent.EventsClient)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)

local WinterView = {}

local SNOW_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds" -- built into the client
local SNOW_BOX = Vector3.new(70, 1, 70)
local SNOW_ABOVE = 24 -- studs over the camera

local reduceEffects = false
local emitter: ParticleEmitter? = nil

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function updateRate()
	if emitter then
		emitter.Rate = WinterLook.snowRate(UserInputService.TouchEnabled, reduceEffects)
	end
end

local function build(): Folder
	local folder = Instance.new("Folder")
	folder.Name = "WinterView"
	-- Snow: an invisible box above the camera that follows it.
	local box = Instance.new("Part")
	box.Name = "SnowBox"
	box.Anchored = true
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	box.Transparency = 1
	box.Size = SNOW_BOX
	box.Parent = folder
	local snow = Instance.new("ParticleEmitter")
	snow.Texture = SNOW_TEXTURE
	snow.Color = ColorSequence.new(Color3.new(1, 1, 1))
	snow.LightEmission = 0.3
	snow.Size = NumberSequence.new(0.32)
	snow.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.1, 0.15),
		NumberSequenceKeypoint.new(0.85, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	snow.Lifetime = NumberRange.new(5, 7)
	snow.Speed = NumberRange.new(4, 6)
	snow.EmissionDirection = Enum.NormalId.Bottom
	snow.SpreadAngle = Vector2.new(15, 15)
	snow.RotSpeed = NumberRange.new(-40, 40)
	snow.Acceleration = Vector3.new(0.6, 0, 0.3) -- a soft drift
	snow.Shape = Enum.ParticleEmitterShape.Box
	snow.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	snow.Parent = box
	emitter = snow
	updateRate()
	-- Follows the camera a few times a second (flakes fall in world space; the box is wide
	-- enough that a step is never seen). Not per frame (tests/quality.spec budget).
	local alive = true
	task.spawn(function()
		while alive do
			local camera = workspace.CurrentCamera
			if camera then
				box.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, SNOW_ABOVE, 0))
			end
			task.wait(0.3)
		end
	end)
	folder.Destroying:Connect(function()
		alive = false
		emitter = nil
	end)

	-- Aurora: a few faint, wavy ribbons high over the plaza (Beams, no lights).
	local a = WinterLook.AURORA
	local sky = Instance.new("Part")
	sky.Name = "Aurora"
	sky.Anchored = true
	sky.CanCollide = false
	sky.CanQuery = false
	sky.CanTouch = false
	sky.Transparency = 1
	sky.Size = Vector3.new(1, 1, 1)
	sky.CFrame = CFrame.new(0, a.height, 0)
	sky.Parent = folder
	for i = 1, a.bands do
		local z = -60 + (i - 1) * 40
		-- The attachments' X axis points up, so the curve makes the ribbon wave up and down.
		local UP = CFrame.Angles(0, 0, math.rad(90))
		local a0 = Instance.new("Attachment")
		a0.CFrame = CFrame.new(-a.length / 2, (i - 1) * 8, z) * UP
		a0.Parent = sky
		local a1 = Instance.new("Attachment")
		a1.CFrame = CFrame.new(a.length / 2, (i - 1) * 8 + 10, z + 20) * UP
		a1.Parent = sky
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Color = ColorSequence.new(rgb(a.colors[1]), rgb(a.colors[2]))
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, a.transparency),
			NumberSequenceKeypoint.new(0.7, a.transparency),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.LightEmission = 0.5 -- G8 limit
		beam.LightInfluence = 0
		beam.Width0 = 26
		beam.Width1 = 18
		beam.Segments = 24
		beam.CurveSize0 = 50
		beam.CurveSize1 = -40
		beam.Parent = sky
	end
	folder.Parent = workspace
	return folder
end

function WinterView.start()
	local current: Folder? = nil
	EventsClient.watch(WinterLook.EVENT, function(on: boolean)
		if on and not current then
			current = build()
		elseif not on and current then
			current:Destroy()
			current = nil
		end
	end)
end

function WinterView.isWinter(): boolean
	return EventsClient.isActive(WinterLook.EVENT)
end

function WinterView.setReduceEffects(on: boolean)
	reduceEffects = on
	updateRate()
end

return WinterView
