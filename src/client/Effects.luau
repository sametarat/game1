--!strict
-- Client-only visual effects: the bubbling cauldron, ingredients flying in, shaking and colour
-- shifts, the explosion, the spinning result reveal and the short camera zoom.
-- Nothing here changes game state; the server already decided the result.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Recipes = require(ReplicatedStorage.Shared.Recipes)

local Effects = {}

local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local LIQUID_GREEN = Color3.fromRGB(90, 255, 110)

local body: BasePart
local liquid: BasePart
local liquidCFrame: CFrame
local bodyCFrame: CFrame
local light: PointLight
local bubbles: ParticleEmitter
local steam: ParticleEmitter
local confetti: ParticleEmitter
local flash: ParticleEmitter
local localBrewing = false

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function tween(inst: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?): Tween
	local t = TweenService:Create(
		inst,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

local function setIntensity(active: boolean)
	bubbles.Rate = if active then 40 else 8
	steam.Rate = if active then 12 else 3
	light.Brightness = if active then 4 else 2
end

-- Adds light and particles to the server-built cauldron.
function Effects.setupCauldron(cauldronBody: BasePart, cauldronLiquid: BasePart)
	body = cauldronBody
	liquid = cauldronLiquid
	bodyCFrame = body.CFrame
	liquidCFrame = liquid.CFrame

	light = Instance.new("PointLight")
	light.Color = LIQUID_GREEN
	light.Range = 30
	light.Brightness = 2
	light.Shadows = false
	light.Parent = liquid

	local top = Instance.new("Attachment")
	top.Name = "FxTop"
	top.Parent = liquid
	top.WorldPosition = liquid.Position + Vector3.new(0, 0.3, 0)

	bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = SPARKLE_TEXTURE
	bubbles.Color = ColorSequence.new(Color3.fromRGB(170, 255, 170), LIQUID_GREEN)
	bubbles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(0.7, 0.9),
		NumberSequenceKeypoint.new(1, 0),
	})
	bubbles.Lifetime = NumberRange.new(0.6, 1.2)
	bubbles.Speed = NumberRange.new(2, 5)
	bubbles.SpreadAngle = Vector2.new(25, 25)
	bubbles.Shape = Enum.ParticleEmitterShape.Disc
	bubbles.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	bubbles.LightEmission = 0.7
	bubbles.EmissionDirection = Enum.NormalId.Top
	bubbles.Parent = top

	steam = Instance.new("ParticleEmitter")
	steam.Texture = SMOKE_TEXTURE
	steam.Color = ColorSequence.new(Color3.fromRGB(220, 255, 220))
	steam.Transparency = NumberSequence.new(0.6, 1)
	steam.Size = NumberSequence.new(2, 6)
	steam.Lifetime = NumberRange.new(2, 3)
	steam.Speed = NumberRange.new(3, 5)
	steam.SpreadAngle = Vector2.new(15, 15)
	steam.EmissionDirection = Enum.NormalId.Top
	steam.Parent = top

	confetti = Instance.new("ParticleEmitter")
	confetti.Texture = SPARKLE_TEXTURE
	confetti.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
		ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 220, 120)),
		ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 160, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 110, 255)),
	})
	confetti.Size = NumberSequence.new(0.8, 0.2)
	confetti.Lifetime = NumberRange.new(1, 2)
	confetti.Speed = NumberRange.new(20, 35)
	confetti.SpreadAngle = Vector2.new(70, 70)
	confetti.Acceleration = Vector3.new(0, -30, 0)
	confetti.RotSpeed = NumberRange.new(-200, 200)
	confetti.LightEmission = 0.5
	confetti.EmissionDirection = Enum.NormalId.Top
	confetti.Rate = 0
	confetti.Parent = top

	flash = Instance.new("ParticleEmitter")
	flash.Texture = SPARKLE_TEXTURE
	flash.Color = ColorSequence.new(Color3.new(1, 1, 0.85))
	flash.Size = NumberSequence.new(6, 0)
	flash.Lifetime = NumberRange.new(0.4, 0.6)
	flash.Speed = NumberRange.new(0, 2)
	flash.LightEmission = 1
	flash.Rate = 0
	flash.Parent = top

	setIntensity(body:GetAttribute("Active") == true)
	body:GetAttributeChangedSignal("Active"):Connect(function()
		if not localBrewing then
			setIntensity(body:GetAttribute("Active") == true)
		end
	end)
end

-- Ingredient emoji flies from the player into the cauldron.
function Effects.flyIngredient(ingredientId: string, delaySeconds: number)
	local character = Players.LocalPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local info = Recipes.IngredientInfo[ingredientId]
	if not rootPart or not info or not liquid then
		return
	end
	task.delay(delaySeconds, function()
		local orb = Instance.new("Part")
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(1.4, 1.4, 1.4)
		orb.Color = rgb(info.color)
		orb.Material = Enum.Material.Neon
		orb.Anchored = true
		orb.CanCollide = false
		orb.CanQuery = false
		orb.CanTouch = false
		orb.CFrame = rootPart.CFrame + Vector3.new(0, 2, 0)

		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(3, 3)
		gui.LightInfluence = 0
		gui.Parent = orb
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Text = info.icon
		label.Parent = gui
		orb.Parent = workspace

		-- Arc: up first, then down into the liquid.
		local start = orb.Position
		local finish = liquid.Position + Vector3.new(0, 0.5, 0)
		local peak = (start + finish) / 2 + Vector3.new(0, 8, 0)
		local duration = 0.7
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = math.clamp((os.clock() - t0) / duration, 0, 1)
			local a = start:Lerp(peak, t)
			local b = peak:Lerp(finish, t)
			orb.Position = a:Lerp(b, t)
			if t >= 1 then
				conn:Disconnect()
				orb:Destroy()
				flash:Emit(2)
			end
		end)
	end)
end

-- Shakes the cauldron and shifts the liquid between the two ingredient colours for `seconds`.
function Effects.brew(a: string, b: string, seconds: number)
	if not body then
		return
	end
	localBrewing = true
	setIntensity(true)
	local colorA = rgb(Recipes.IngredientInfo[a].color)
	local colorB = rgb(Recipes.IngredientInfo[b].color)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t >= seconds or not localBrewing then
			conn:Disconnect()
			body.CFrame = bodyCFrame
			liquid.CFrame = liquidCFrame
			return
		end
		-- Shake grows towards the end.
		local strength = 0.05 + 0.25 * (t / seconds)
		local offset = Vector3.new(math.sin(t * 40) * strength, 0, math.cos(t * 33) * strength)
		body.CFrame = bodyCFrame + offset
		liquid.CFrame = liquidCFrame + offset + Vector3.new(0, math.sin(t * 12) * 0.15, 0)
		local mix = (math.sin(t * 4) + 1) / 2
		liquid.Color = colorA:Lerp(colorB, mix)
		light.Color = liquid.Color
	end)
end

-- Explosion, then the result pops out of the cauldron, grows and spins, and flies to the player.
function Effects.reveal(resultId: string)
	localBrewing = false
	if not body then
		return
	end
	body.CFrame = bodyCFrame
	liquid.CFrame = liquidCFrame
	tween(liquid, 1, { Color = LIQUID_GREEN })
	light.Color = LIQUID_GREEN
	setIntensity(body:GetAttribute("Active") == true)

	confetti:Emit(80)
	flash:Emit(4)
	light.Brightness = 10
	tween(light, 1, { Brightness = 2 })

	local info = Recipes.Results[resultId]
	if not info then
		return
	end
	local visual = info.visual
	local isPet = info.kind == "Pet"
	local model = Instance.new("Part")
	model.Shape = if isPet then Enum.PartType.Ball else Enum.PartType.Block
	local size = 1.5 * visual.scale
	model.Size = if isPet then Vector3.new(size, size, size) else Vector3.new(size * 0.5, size * 0.5, size * 1.6)
	model.Color = rgb(visual.color)
	model.Material = Enum.Material.SmoothPlastic
	model.Anchored = true
	model.CanCollide = false
	model.CanQuery = false
	model.CanTouch = false
	model.CFrame = CFrame.new(liquid.Position)
	if visual.effect == "Fire" or visual.effect == "Smoke" or visual.effect == "Sparkles" then
		Instance.new(visual.effect :: any).Parent = model
	end
	local baseIcon = Recipes.IngredientInfo[visual.base]
	if baseIcon then
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(4, 4)
		gui.StudsOffset = Vector3.new(0, size + 1.5, 0)
		gui.LightInfluence = 0
		gui.Parent = model
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Text = baseIcon.icon
		label.Parent = gui
	end
	model.Parent = workspace

	local top = liquid.Position + Vector3.new(0, 9, 0)
	local scaleUp = 2.2
	local spinStart = os.clock()
	local spinConn = RunService.RenderStepped:Connect(function()
		local angle = (os.clock() - spinStart) * 3
		model.CFrame = CFrame.new(model.Position) * CFrame.Angles(0, angle, 0)
	end)
	-- Pop out with a little overshoot.
	tween(model, 0.6, { Position = top, Size = model.Size * scaleUp }, Enum.EasingStyle.Back)

	task.delay(2.6, function()
		local character = Players.LocalPlayer.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local target = if rootPart then rootPart.Position else top
		tween(model, 0.5, { Position = target, Size = model.Size / (scaleUp * 2) }, Enum.EasingStyle.Quad)
		task.wait(0.5)
		spinConn:Disconnect()
		model:Destroy()
	end)
end

-- Short zoom towards the cauldron (FOV only; the player keeps control of the camera).
function Effects.zoom(holdSeconds: number)
	local camera = workspace.CurrentCamera
	local baseFov = 70
	tween(camera, 0.3, { FieldOfView = 50 })
	task.delay(0.3 + holdSeconds, function()
		tween(camera, 0.5, { FieldOfView = baseFov })
	end)
end

return Effects
