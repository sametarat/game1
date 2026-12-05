--!strict
-- Photo studio (G17b), Studio only: store images made from the game's own models and light.
-- init.client requires this module only under RunService:IsStudio(), so live servers never load
-- it. The scene exists only on the tester's client, far under the island (PhotoShots.ORIGIN).
--
-- F9: next shot (after the last one, back to the game). F10: hide every UI, the corner label
-- too, then take the picture with Studio's screenshot tool. Shots: Shared.PhotoShots.
-- Files go to assets/magaza/ham/<shot id>.png (docs/ILERLEME.md).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Models = require(ReplicatedStorage.Shared.Models)
local PhotoShots = require(ReplicatedStorage.Shared.PhotoShots)
local UiKit = require(script.Parent.UiKit)

local PhotoStudio = {}

-- Roblox default emotes (R15): a frame from the middle of each is held still.
local POSES = {
	cheer = "rbxassetid://507770677",
	wave = "rbxassetid://507770239",
	point = "rbxassetid://507770453",
}
local POSE_HOLD = 0.45 -- seconds into the animation where it is frozen

local BACKDROP = Color3.fromRGB(110, 60, 200)
local BACKDROP_LOW = Color3.fromRGB(255, 143, 199)

local player = Players.LocalPlayer
local origin = Vector3.new(table.unpack(PhotoShots.ORIGIN))

local function v3(t: { number }): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- The fixed set: curved backdrop, reflective floor, 3-point light, a glow disc behind the subject.
local function buildSet(root: Folder): Part
	-- Floor: light lilac with a little reflectance (the "floor reflection").
	part({
		Name = "Floor",
		Size = Vector3.new(80, 1, 80),
		CFrame = CFrame.new(origin - Vector3.new(0, 0.5, 0)),
		Color = Color3.fromRGB(235, 220, 255),
		Reflectance = 0.25,
		Material = Enum.Material.Glass,
	}, root)
	-- Curve: a few tilted strips from the floor up into the back wall (no hard corner on camera).
	for i = 0, 5 do
		local angle = math.rad(i * 15)
		local radius = 14
		local pos = origin + Vector3.new(0, radius - math.cos(angle) * radius, 18 + math.sin(angle) * radius)
		part({
			Name = "Curve",
			Size = Vector3.new(80, 0.5, 4),
			CFrame = CFrame.new(pos) * CFrame.Angles(-angle, 0, 0),
			Color = BACKDROP_LOW:Lerp(BACKDROP, i / 6),
		}, root)
	end
	part({
		Name = "Wall",
		Size = Vector3.new(80, 50, 1),
		CFrame = CFrame.new(origin + Vector3.new(0, 38, 32)),
		Color = BACKDROP,
	}, root)
	-- The glow behind the subject takes the product's colour.
	local glow = part({
		Name = "Glow",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 12, 12),
		CFrame = CFrame.new(origin + Vector3.new(0, 4, 8)) * CFrame.Angles(0, math.rad(90), 0),
		Material = Enum.Material.Neon,
		Transparency = 0.35,
		Color = BACKDROP_LOW,
	}, root)
	-- Key (warm, front left), fill (cool, front right), rim (behind, top).
	type Light = { name: string, at: Vector3, color: Color3, brightness: number, angle: number }
	local lights: { Light } = {
		{
			name = "Key",
			at = Vector3.new(-9, 12, -10),
			color = Color3.fromRGB(255, 240, 225),
			brightness = 4,
			angle = 50,
		},
		{
			name = "Fill",
			at = Vector3.new(10, 7, -8),
			color = Color3.fromRGB(205, 215, 255),
			brightness = 1.6,
			angle = 45,
		},
		{ name = "Rim", at = Vector3.new(0, 14, 9), color = Color3.fromRGB(255, 190, 240), brightness = 5, angle = 40 },
	}
	for _, l in lights do
		local holder = part({
			Name = l.name,
			Size = Vector3.new(1, 1, 1),
			Transparency = 1,
			CFrame = CFrame.lookAt(origin + l.at, origin + Vector3.new(0, 3, 0)),
		}, root)
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Color = l.color
		spot.Brightness = l.brightness
		spot.Angle = l.angle
		spot.Range = 40
		spot.Shadows = true
		spot.Parent = holder
	end
	return glow
end

-- Post effects while the studio is open; removed again on leaving.
local function addEffects(): { Instance }
	local list: { Instance } = {}
	local function add(className: string, props: { [string]: any })
		local e = Instance.new(className)
		e.Name = "PhotoStudio" .. className
		for k, v in props do
			(e :: any)[k] = v
		end
		e.Parent = Lighting
		table.insert(list, e)
	end
	add("Atmosphere", { Density = 0.25, Haze = 1.5, Color = Color3.fromRGB(230, 200, 255) })
	add("BloomEffect", { Intensity = 0.6, Size = 30, Threshold = 1.6 })
	add("DepthOfFieldEffect", { FocusDistance = 10, InFocusRadius = 8, NearIntensity = 0, FarIntensity = 0.35 })
	add("ColorCorrectionEffect", { Saturation = 0.15, Contrast = 0.08, Brightness = 0.02 })
	return list
end

-- A copy of the player's own avatar wearing `wearing`, frozen in a pose, standing at `at`.
local function avatar(root: Instance, wearing: { [string]: string }, pose: string?, at: CFrame): Model?
	local character = player.Character
	if not character then
		return nil
	end
	local was = character.Archivable
	character.Archivable = true
	local ok, clone = pcall(function()
		return character:Clone()
	end)
	character.Archivable = was
	if not ok or not clone then
		return nil
	end
	for _, d in clone:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.LocalTransparencyModifier = 0
		end
	end
	Cosmetics.apply(clone, wearing)
	clone:PivotTo(at)
	local rootPart = clone:FindFirstChild("HumanoidRootPart") :: BasePart?
	if rootPart then
		rootPart.Anchored = true
	end
	clone.Parent = root
	local humanoid = clone:FindFirstChildOfClass("Humanoid")
	local animationId = pose and POSES[pose]
	if humanoid and animationId then
		local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
		local animation = Instance.new("Animation")
		animation.AnimationId = animationId
		local track = (animator :: Animator):LoadAnimation(animation)
		track:Play(0)
		task.delay(POSE_HOLD, function()
			track:AdjustSpeed(0)
		end)
	end
	return clone
end

-- Props: the ingredient pack, a bubbling cauldron, results bursting out (game icon).
local function addProp(root: Instance, kind: string)
	if kind == "pack" then
		for i, id in Catalog.Ingredients do
			local angle = math.rad((i - 1) * 360 / #Catalog.Ingredients)
			local at = origin + Vector3.new(math.cos(angle) * 3.2, 0, math.sin(angle) * 3.2)
			Models.place(id, CFrame.new(at) * CFrame.Angles(0, -angle, 0), 1.8, root)
		end
	elseif kind == "cauldron" or kind == "burst" then
		local x = if kind == "burst" then 0 else 3.5
		part({
			Name = "Cauldron",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2.4, 4, 4),
			CFrame = CFrame.new(origin + Vector3.new(x, 1.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = UiKit.C.ink,
		}, root)
		part({
			Name = "Brew",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.3, 3.4, 3.4),
			CFrame = CFrame.new(origin + Vector3.new(x, 2.45, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = if kind == "burst" then UiKit.C.purple else UiKit.C.green,
			Material = Enum.Material.Neon,
		}, root)
		if kind == "burst" then
			-- Three results flying out of the cauldron.
			local ids = { "JetShark", "GalaxySlime", "RainbowKitty" }
			for i, id in ids do
				local offset = Vector3.new((i - 2) * 2.6, 5.5 + (if i == 2 then 1.5 else 0), 0)
				Models.spawnAt(id, CFrame.new(origin + offset) * CFrame.Angles(0, math.rad(200), 0), 2.2, root)
			end
		end
	end
end

function PhotoStudio.start()
	local shots = PhotoShots.list()
	local index = 0 -- 0 = playing normally
	local root: Folder? = nil
	local glow: Part? = nil
	local effects: { Instance } = {}
	local stage: Folder? = nil
	local uiHidden = false
	local hiddenGuis: { ScreenGui } = {}

	local labelGui = UiKit.make("ScreenGui", {
		Name = "PhotoStudioLabel",
		ResetOnSpawn = false,
		DisplayOrder = 100,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local label = UiKit.make("TextLabel", {
		Size = UDim2.fromOffset(360, 28),
		Position = UDim2.fromOffset(8, 8),
		BackgroundColor3 = UiKit.C.ink,
		BackgroundTransparency = 0.2,
		TextColor3 = UiKit.C.white,
		Font = UiKit.Font,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Visible = false,
		Parent = labelGui,
	})

	local function setUiHidden(hidden: boolean)
		uiHidden = hidden
		if hidden then
			for _, g in player.PlayerGui:GetChildren() do
				if g:IsA("ScreenGui") and g.Enabled then
					g.Enabled = false
					table.insert(hiddenGuis, g)
				end
			end
		else
			for _, g in hiddenGuis do
				g.Enabled = true
			end
			table.clear(hiddenGuis)
		end
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, not hidden)
	end

	local function leave()
		index = 0
		if root then
			root:Destroy()
			root = nil
		end
		for _, e in effects do
			e:Destroy()
		end
		effects = {}
		if uiHidden then
			setUiHidden(false)
		end
		label.Visible = false
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
	end

	local function show(i: number)
		local shot = shots[i]
		if not root then
			local folder = Instance.new("Folder")
			folder.Name = "PhotoStudio"
			folder.Parent = workspace
			root = folder
			glow = buildSet(folder)
			effects = addEffects()
			-- Future lighting cannot be set by a script; the label reminds the tester.
			pcall(function()
				(Lighting :: any).Technology = Enum.Technology.Future
			end)
		end
		if stage then
			stage:Destroy()
		end
		local newStage = Instance.new("Folder")
		newStage.Name = "Stage"
		newStage.Parent = root
		stage = newStage
		if glow and shot.glow then
			glow.Color = Color3.fromRGB(shot.glow[1], shot.glow[2], shot.glow[3])
		end
		local base = if shot.world then Vector3.zero else origin
		if not shot.world then
			if shot.prop then
				addProp(newStage, shot.prop)
			end
			if shot.kind == "icon" then
				-- Two happy, surprised avatars either side of the cauldron.
				avatar(
					newStage,
					{},
					"cheer",
					CFrame.new(origin + Vector3.new(-4, 3, -0.5)) * CFrame.Angles(0, math.rad(200), 0)
				)
				avatar(
					newStage,
					{},
					"point",
					CFrame.new(origin + Vector3.new(4, 3, -0.5)) * CFrame.Angles(0, math.rad(160), 0)
				)
			elseif shot.wearing or shot.pose then
				local x = if shot.prop == "cauldron" then -1.5 else 0
				avatar(
					newStage,
					shot.wearing or {},
					shot.pose,
					CFrame.new(origin + Vector3.new(x, 3, 0)) * CFrame.Angles(0, math.rad(200), 0)
				)
			end
		end
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = if shot.kind == "cover" then 55 else 35
		camera.CFrame = CFrame.lookAt(base + v3(shot.camera), base + v3(shot.lookAt))
		local note = if Lighting.Technology == Enum.Technology.Future then "" else "  (Lighting: Future!)"
		label.Text = " " .. PhotoShots.label(i, #shots, shot) .. note
		label.Visible = not uiHidden
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F9 then
			index += 1
			if index > #shots then
				leave()
			else
				show(index)
			end
		elseif input.KeyCode == Enum.KeyCode.F10 and index > 0 then
			setUiHidden(not uiHidden)
			label.Visible = not uiHidden
		end
	end)
end

return PhotoStudio
