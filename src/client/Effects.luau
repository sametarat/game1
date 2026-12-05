--!strict
-- Client-only visual effects: the bubbling cauldron, ingredients flying in, shaking and colour
-- shifts, the explosion, the spinning result reveal and the short camera zoom.
-- Nothing here changes game state; the server already decided the result.

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local CosmeticLooks = require(ReplicatedStorage.Shared.CosmeticLooks)
local Models = require(ReplicatedStorage.Shared.Models)
local Shapes3D = require(ReplicatedStorage.Shared.Shapes3D)
local QualityView = require(script.Parent.QualityView)
local Ui = require(script.Parent.Ui)

local RARITY_COLORS = Ui.RarityColors

local Effects = {}

local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local LIQUID_GREEN = Color3.fromRGB(80, 210, 100)
-- Brightness rules (docs/GORSEL.md, G8): PointLight <= 2, particle LightEmission <= 0.5.
local MAX_LIGHT = 2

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

-- Easing with a little overshoot at the end (like Enum.EasingStyle.Back).
local function backOut(x: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

local function setIntensity(active: boolean)
	-- Rates go through the quality budget (Shared.Quality: capped, fewer on low graphics).
	bubbles.Rate = QualityView.rate(if active then 40 else 8)
	steam.Rate = QualityView.rate(if active then 12 else 3)
	light.Brightness = QualityView.light(if active then MAX_LIGHT else 1.2)
end

-- Adds light and particles to the server-built cauldron.
function Effects.setupCauldron(cauldronBody: BasePart, cauldronLiquid: BasePart)
	body = cauldronBody
	liquid = cauldronLiquid
	bodyCFrame = body.CFrame
	liquidCFrame = liquid.CFrame

	light = Instance.new("PointLight")
	light.Color = LIQUID_GREEN
	light.Range = 22
	light.Brightness = 1.2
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
	bubbles.LightEmission = 0.3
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
	confetti.Size = NumberSequence.new(0.7, 0.2)
	confetti.Lifetime = NumberRange.new(0.8, 1.4)
	confetti.Speed = NumberRange.new(20, 35)
	confetti.SpreadAngle = Vector2.new(70, 70)
	confetti.Acceleration = Vector3.new(0, -30, 0)
	confetti.RotSpeed = NumberRange.new(-200, 200)
	confetti.LightEmission = 0.2
	confetti.EmissionDirection = Enum.NormalId.Top
	confetti.Rate = 0
	confetti.Parent = top

	flash = Instance.new("ParticleEmitter")
	flash.Texture = SPARKLE_TEXTURE
	flash.Color = ColorSequence.new(Color3.fromRGB(255, 225, 150))
	flash.Transparency = NumberSequence.new(0.3, 1)
	flash.Size = NumberSequence.new(4, 0)
	flash.Lifetime = NumberRange.new(0.4, 0.6)
	flash.Speed = NumberRange.new(0, 2)
	flash.LightEmission = 0.4
	flash.Rate = 0
	flash.Parent = top
	-- These rates and the cauldron light are set here on the fly; QualityView leaves them alone.
	local managedList: { Instance } = { bubbles, steam, confetti, flash, light }
	for _, managed in managedList do
		managed:SetAttribute("QualityManaged", true)
	end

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
	local info = Catalog.IngredientInfo[ingredientId]
	if not rootPart or not info or not liquid then
		return
	end
	task.delay(delaySeconds, function()
		-- The ingredient's own model (Studio model or placeholder shape), small.
		local orb = Models.spawnAt(ingredientId, rootPart.CFrame + Vector3.new(0, 2, 0), 1.6, workspace)
		if not orb then
			return
		end

		-- Arc: up first, then down into the liquid.
		local start = orb:GetPivot().Position
		local finish = liquid.Position + Vector3.new(0, 0.5, 0)
		local peak = (start + finish) / 2 + Vector3.new(0, 8, 0)
		local duration = 0.7
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = math.clamp((os.clock() - t0) / duration, 0, 1)
			local a = start:Lerp(peak, t)
			local b = peak:Lerp(finish, t)
			orb:PivotTo(CFrame.new(a:Lerp(b, t)) * CFrame.Angles(t * 6, t * 9, 0))
			if t >= 1 then
				conn:Disconnect()
				orb:Destroy()
				flash:Emit(QualityView.burst(2))
			end
		end)
	end)
end

-- A Mystery Egg shoots out of the cauldron and arcs to its hide spot with a coloured trail.
function Effects.eggFlight(to: Vector3, color: Color3, seconds: number)
	if not liquid then
		return
	end
	local from = liquid.Position + Vector3.new(0, 2, 0)
	local egg = Instance.new("Part")
	egg.Name = "FlyingEgg"
	Shapes3D.makeRound(egg, Vector3.new(2.4, 3, 2.4))
	egg.Color = color
	egg.Anchored = true
	egg.CanCollide = false
	egg.CanQuery = false
	egg.CanTouch = false
	egg.CFrame = CFrame.new(from)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.8, 0)
	a0.Parent = egg
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.8, 0)
	a1.Parent = egg
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(color)
	trail.LightEmission = 0.4 -- G8: <= 0.5
	trail.Lifetime = 0.6
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Parent = egg
	egg.Parent = workspace
	local height = math.max(40, (to - from).Magnitude * 0.4)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - t0) / seconds, 0, 1)
		local position = from:Lerp(to, t) + Vector3.new(0, math.sin(t * math.pi) * height, 0)
		egg.CFrame = CFrame.new(position) * CFrame.Angles(t * 12, 0, t * 6)
		if t >= 1 then
			conn:Disconnect()
			egg:Destroy()
		end
	end)
end

-- The Mix Computer's screen blinks, then the ingredient travels through a pipe from the computer
-- into the cauldron. `pipeIndex` is 1 or 2 (one pipe per ingredient).
function Effects.pipeFlow(computerRoot: Instance, ingredientId: string, pipeIndex: number, delaySeconds: number)
	local pipe = computerRoot:FindFirstChild("MixPipe" .. pipeIndex)
	local from = pipe and pipe:GetAttribute("From")
	local to = pipe and pipe:GetAttribute("To")
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" or not liquid then
		return
	end
	local screen = computerRoot:FindFirstChild("MixScreen") :: BasePart?
	if screen and pipeIndex == 1 then
		local original = screen.Color
		for i = 0, 3 do
			task.delay(i * 0.15, function()
				screen.Color = if i % 2 == 0 then Color3.fromRGB(120, 255, 150) else original
			end)
		end
	end
	task.delay(delaySeconds, function()
		local orb = Models.spawnAt(ingredientId, CFrame.new(from), 0.9, workspace)
		if not orb then
			return
		end
		local finish = liquid.Position + Vector3.new(0, 0.5, 0)
		local duration = 0.8
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = math.clamp((os.clock() - t0) / duration, 0, 1)
			local position
			if t < 0.6 then
				position = from:Lerp(to, t / 0.6) -- along the pipe
			else
				local a = (t - 0.6) / 0.4 -- hop over the rim into the liquid
				position = to:Lerp(finish, a) + Vector3.new(0, math.sin(a * math.pi) * 3, 0)
			end
			orb:PivotTo(CFrame.new(position) * CFrame.Angles(0, t * 8, 0))
			if t >= 1 then
				conn:Disconnect()
				orb:Destroy()
				flash:Emit(QualityView.burst(1))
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
	local colorA = rgb(Catalog.IngredientInfo[a].color)
	local colorB = rgb(Catalog.IngredientInfo[b].color)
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

-- Short, soft screen flash for the explosion: a local ColorCorrection bump of at most +0.08
-- brightness for 0.2 s (G8/G10e limits; nothing else in the scene gets brighter).
local function softFlash()
	local cc = Lighting:FindFirstChild("RevealFlash") :: ColorCorrectionEffect?
	if not cc then
		local made = Instance.new("ColorCorrectionEffect")
		made.Name = "RevealFlash"
		made.Brightness = 0
		made.Parent = Lighting
		cc = made
	end
	local effect = cc :: ColorCorrectionEffect
	effect.Brightness = Effects.FLASH_BRIGHTNESS
	tween(effect, 0.2, { Brightness = 0 })
end

Effects.FLASH_BRIGHTNESS = 0.08
Effects.SILHOUETTE_SECONDS = 0.6
Effects.SHOWCASE_SECONDS = 3
Effects.QUICK_SHOWCASE_SECONDS = 0.8

-- Turns every part black (keeps the originals so they can be restored).
type Saved = { color: Color3, material: Enum.Material, transparency: number }

local function silhouette(model: Model): { [BasePart]: Saved }
	local saved = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			saved[d] = { color = d.Color, material = d.Material, transparency = d.Transparency }
			d.Color = Color3.fromRGB(12, 10, 18)
			d.Material = Enum.Material.SmoothPlastic
			if d.Transparency < 1 then
				d.Transparency = 0
			end
		elseif d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Smoke") then
			(d :: any).Enabled = false
		end
	end
	return saved
end

local function restore(model: Model, saved: { [BasePart]: Saved })
	for part, values in saved do
		part.Color = values.color
		part.Material = values.material
		part.Transparency = values.transparency
	end
	for _, d in model:GetDescendants() do
		if d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Smoke") then
			(d :: any).Enabled = true
		end
	end
end

-- Small lit plinth above the cauldron where the result is shown.
local function makePlinth(at: Vector3): Part
	local plinth = Instance.new("Part")
	plinth.Name = "RevealPlinth"
	plinth.Shape = Enum.PartType.Cylinder
	plinth.Size = Vector3.new(0.6, 4, 4)
	plinth.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90))
	plinth.Color = Color3.fromRGB(70, 50, 105)
	plinth.Material = Enum.Material.SmoothPlastic
	plinth.Anchored = true
	plinth.CanCollide = false
	plinth.CanQuery = false
	plinth.CanTouch = false
	local glow = Instance.new("PointLight")
	glow.Range = 10
	glow.Brightness = 1
	glow.Parent = plinth
	plinth.Parent = workspace
	return plinth
end

-- Explosion, then the result appears on a plinth above the cauldron: first a black silhouette
-- with a big "?" and a faint rarity halo, then it "opens" into colour with a scale pop, spins
-- for a few seconds and flies to the player. `onOpen` fires at the moment of the colour reveal.
-- `at` shows it somewhere else (a broken Mystery Egg) instead of above the cauldron.
-- `quick` (a known recipe, Reveal.intro): no silhouette, opens at once and leaves sooner.
-- "Reduce effects" (settings): Mix Effect bursts get smaller too.
local reduced = false
function Effects.setReduced(on: boolean)
	reduced = on
end

-- A Mix Effect (boutique) colours the cauldron burst: the mixer's own and other players' mixes.
-- Within the G8 limits (LightEmission <= 0.5, no white flash); fewer particles when far away,
-- on low quality or with "Reduce effects".
-- `at` places it elsewhere (the boutique "Try on" plays it in front of the player).
function Effects.mixBurst(mixEffectId: unknown, far: boolean?, at: Vector3?)
	local look = CosmeticLooks.mixEffect(mixEffectId)
	if not look or not liquid then
		return
	end
	local spot = Instance.new("Attachment")
	spot.WorldPosition = at or (liquid.Position + Vector3.new(0, 1, 0))
	spot.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = look.texture
	local keys = {}
	for i, c in look.colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / math.max(#look.colors - 1, 1), rgb(c)))
	end
	if #keys == 1 then
		table.insert(keys, ColorSequenceKeypoint.new(1, keys[1].Value))
	end
	e.Color = ColorSequence.new(keys)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Speed = NumberRange.new(8, 14)
	e.SpreadAngle = Vector2.new(60, 60)
	e.Acceleration = Vector3.new(0, -12, 0)
	e.LightEmission = CosmeticLooks.MAX_EMISSION
	e.Rate = 0
	e:SetAttribute("QualityManaged", true)
	e.Parent = spot
	local count = 40
	if far or reduced then
		count = math.floor(count * CosmeticLooks.FAR_FACTOR)
	end
	e:Emit(QualityView.burst(count))
	Debris:AddItem(spot, 3)
end

-- `shiny` (G16 end game): the result opens in a bright golden tint with a small sparkle.
function Effects.reveal(resultId: string, onOpen: (() -> ())?, at: Vector3?, quick: boolean?, shiny: boolean?): () -> ()
	localBrewing = false
	local function noop() end
	if not body then
		return noop
	end
	body.CFrame = bodyCFrame
	liquid.CFrame = liquidCFrame
	tween(liquid, 1, { Color = LIQUID_GREEN })
	light.Color = LIQUID_GREEN
	setIntensity(body:GetAttribute("Active") == true)

	-- Colourful confetti, few particles, no white burst (at the egg when one broke).
	if at then
		local spot = Instance.new("Attachment")
		spot.WorldPosition = at
		spot.Parent = workspace.Terrain
		local burst = confetti:Clone()
		burst.Parent = spot
		burst:Emit(QualityView.burst(30))
		Debris:AddItem(spot, 3)
	else
		confetti:Emit(QualityView.burst(30))
		flash:Emit(QualityView.burst(1))
	end
	softFlash()

	local info = Catalog.Results[resultId]
	if not info then
		if onOpen then
			onOpen()
		end
		return noop
	end
	local rarityColor = RARITY_COLORS[info.rarity] or Color3.new(1, 1, 1)
	local isGloop = resultId == Catalog.GLOOP

	local plinthAt = if at then at + Vector3.new(0, 1.5, 0) else liquid.Position + Vector3.new(0, 6, 0)
	local plinth = makePlinth(plinthAt)
	local showAt = plinthAt + Vector3.new(0, 2.6, 0)
	local size = Models.sizeFor(resultId) * 1.6
	local model = Models.spawnAt(resultId, CFrame.new(showAt), size, workspace)
	if not model then
		plinth:Destroy()
		if onOpen then
			onOpen()
		end
		return noop
	end
	local saved = silhouette(model)
	if shiny then
		-- The restored colours are the Shiny ones: brighter, a little golden, with a sparkle.
		local gold = Color3.fromRGB(255, 215, 90)
		for _, values in saved do
			values.color = values.color:Lerp(gold, 0.35):Lerp(Color3.new(1, 1, 1), 0.1)
		end
		local sparkle = Instance.new("Sparkles")
		sparkle.SparkleColor = gold
		sparkle.Enabled = false -- turned on by restore() when the result opens
		sparkle.Parent = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	end
	-- Rarity hint: a soft coloured outline around the black silhouette.
	local halo = Instance.new("Highlight")
	halo.FillTransparency = 1
	halo.OutlineColor = rarityColor
	halo.OutlineTransparency = if isGloop then 1 else 0.35
	halo.DepthMode = Enum.HighlightDepthMode.Occluded
	halo.Parent = model
	local mark = Instance.new("BillboardGui")
	mark.Size = UDim2.fromScale(3, 3)
	mark.StudsOffset = Vector3.new(0, size * 0.9, 0)
	mark.LightInfluence = 0
	mark.AlwaysOnTop = true
	mark.Parent = model
	local markLabel = Instance.new("TextLabel")
	markLabel.Size = UDim2.fromScale(1, 1)
	markLabel.BackgroundTransparency = 1
	markLabel.Font = Enum.Font.FredokaOne
	markLabel.TextScaled = true
	markLabel.TextColor3 = Color3.new(1, 1, 1)
	markLabel.TextStrokeTransparency = 0
	markLabel.Text = "?"
	markLabel.Parent = mark

	local baseScale = model:GetScale()
	local opened = false
	local t0 = os.clock()
	local openAt = if quick then 0 else Effects.SILHOUETTE_SECONDS
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local open = openAt
		local done = open + (if quick then Effects.QUICK_SHOWCASE_SECONDS else Effects.SHOWCASE_SECONDS)
		local position, scale = showAt, 1
		if t < open then
			-- Silhouette: wobble a little, waiting to be opened.
			scale = 0.9 + 0.05 * math.sin(t * 20)
		else
			if not opened then
				opened = true
				restore(model, saved)
				mark:Destroy()
				tween(halo, 1.2, { OutlineTransparency = 1 })
				if onOpen then
					onOpen()
				end
			end
			if t < open + 0.45 then
				scale = 0.6 + 0.4 * backOut((t - open) / 0.45) + 0.15 * math.sin((t - open) / 0.45 * math.pi)
			elseif t < done then
				position = showAt + Vector3.new(0, math.sin(t * 2) * 0.25, 0)
			elseif t < done + 0.5 then
				local a = (t - done) / 0.5
				local character = Players.LocalPlayer.Character
				local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				-- Pets fly to the shoulder, gear to the hand.
				local target = if rootPart
					then (rootPart.CFrame * (if info.kind == "Pet"
						then CFrame.new(2.5, 1.5, 0.5)
						else CFrame.new(1.2, -0.3, -1.2))).Position
					else showAt
				position = showAt:Lerp(target, a)
				scale = 1 - 0.6 * a
			else
				conn:Disconnect()
				model:Destroy()
				plinth:Destroy()
				return
			end
		end
		model:ScaleTo(baseScale * math.max(scale, 0.05))
		model:PivotTo(CFrame.new(position) * CFrame.Angles(0, t * 1.2, 0))
	end)
	-- A tap during the silhouette opens it at once (the caller then skips the card too).
	return function()
		t0 = math.min(t0, os.clock() - openAt)
	end
end

return Effects
