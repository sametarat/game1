--!strict
-- Zone lock fences, drawn on THIS client for the zones this player has not opened (G16).
-- Geometry from Shared.ZoneGates (tested; the engine test builds the same walls on the server).
-- The wall is only the friendly part: the server refuses pickups, shop buys and eggs in a locked
-- zone even if a client deletes its fence. Opening plays a short moment: the camera turns to the
-- gate, the doors swing open, the wall sinks away in a wave, confetti and a rising chord.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local MapLayout = require(ReplicatedStorage.Shared.MapLayout)
local Progression = require(ReplicatedStorage.Shared.Progression)
local ZoneGates = require(ReplicatedStorage.Shared.ZoneGates)
local L = require(script.Parent.L)
local QualityView = require(script.Parent.QualityView)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local ZoneGatesView = {}

local WOOD = Color3.fromRGB(176, 120, 74)
local WALL = Color3.fromRGB(170, 140, 240)
local SIGN = Color3.fromRGB(255, 236, 190)

type Built = {
	folder: Folder,
	doors: { BasePart },
	walls: { BasePart },
	fences: { BasePart },
	gateWall: BasePart,
	lockLabel: TextLabel,
	countLabel: TextLabel,
	hintLabel: TextLabel,
}

local folder: Folder? = nil
local built: { [string]: Built } = {}
local reduced = false
local playing = false
local pending: { [string]: boolean } = {} -- opened, but the moment has not played yet
local lastDiscoveries = 0
local lastLevel = 1
local lastHint: string? = nil
local guestZones: { [string]: boolean } = {} -- from the server (attribute "GuestZones", G16b)
local playMoment: (gate: Built, index: number, camera: Camera) -> ()
local onNear: ((zoneId: string, need: number, have: number, level: number) -> ())? = nil
local nearTold: { [string]: number } = {}
local NEAR_COOLDOWN = 12
local watching = false

local function zoneIndexOf(id: string): number?
	for index, zone in MapLayout.Zones do
		if zone.id == id then
			return index
		end
	end
	return nil
end

-- Ground height under (x, z), ignoring characters and the fences themselves.
local function groundAt(x: number, z: number): number
	local params = RaycastParams.new()
	local ignore: { Instance } = {}
	if folder then
		table.insert(ignore, folder)
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(Vector3.new(x, 80, z), Vector3.new(0, -160, 0), params)
	return if hit then hit.Position.Y else 0
end

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

-- The gate sign (G16b): "🔒 Ocean: 2/4 🔍 · or Level 4", the player's level, and a hint
-- (an open ingredient with something still to find) or, for a guest, that they are one.
local function signTexts(zoneId: string): (string, string, string)
	local need = Progression.ZONE_UNLOCKS[zoneId] or 0
	local level = Progression.ZONE_LEVELS[zoneId] or 0
	local lock = L.t("gate.lock", { zone = L.t("zone." .. zoneId), have = lastDiscoveries, need = need, level = level })
	local count = L.t("gate.progress", { mine = lastLevel, level = level })
	local hint = if guestZones[zoneId]
		then L.t("gate.guest")
		elseif lastHint then L.t("gate.hint", { ingredient = L.ingredient(lastHint) })
		else ""
	return lock, count, hint
end

local function build(zoneId: string, index: number): Built
	local zoneFolder = Instance.new("Folder")
	zoneFolder.Name = zoneId
	local lockText, countText, hintText = signTexts(zoneId)
	local result: Built = {
		folder = zoneFolder,
		doors = {},
		walls = {},
		fences = {},
		gateWall = nil :: any,
		lockLabel = nil :: any,
		countLabel = nil :: any,
		hintLabel = nil :: any,
	}
	for _, piece in ZoneGates.pieces(index) do
		local y = groundAt(piece.x, piece.z)
		local base = CFrame.new(piece.x, y, piece.z) * CFrame.Angles(0, piece.yaw, 0)
		-- The tall shimmering wall (it is what really stops a jump).
		local wall = part({
			Name = "Wall",
			Size = Vector3.new(piece.length, ZoneGates.WALL_HEIGHT, ZoneGates.WALL_THICKNESS),
			CFrame = base * CFrame.new(0, ZoneGates.WALL_HEIGHT / 2, 0),
			Material = Enum.Material.ForceField,
			Color = WALL,
			CanQuery = true, -- the engine test proves with raycasts that it cannot be passed
			Parent = zoneFolder,
		})
		table.insert(result.walls, wall)
		if piece.isGate then
			result.gateWall = wall
			local half = ZoneGates.GATE_WIDTH / 2
			for _, side in { -1, 1 } do
				part({
					Name = "Post",
					Size = Vector3.new(1.4, ZoneGates.POST_HEIGHT, 1.4),
					CFrame = base * CFrame.new(side * (half + 0.7), ZoneGates.POST_HEIGHT / 2, 0),
					Material = Enum.Material.Wood,
					Color = WOOD,
					Parent = zoneFolder,
				})
				local door = part({
					Name = "Door",
					Size = Vector3.new(half, ZoneGates.FENCE_HEIGHT + 1, 0.5),
					CFrame = base * CFrame.new(side * half / 2, (ZoneGates.FENCE_HEIGHT + 1) / 2, -0.4),
					-- See-through (G16b): lights and ingredients behind the gate stay visible.
					Material = Enum.Material.Glass,
					Transparency = 0.55,
					Color = WOOD:Lerp(Color3.new(1, 1, 1), 0.5),
					Parent = zoneFolder,
				})
				door:SetAttribute("Side", side)
				table.insert(result.doors, door)
			end
			local sign = part({
				Name = "Sign",
				Size = Vector3.new(ZoneGates.SIGN_SIZE[1], ZoneGates.SIGN_SIZE[2], 0.5),
				CFrame = base * CFrame.new(0, ZoneGates.POST_HEIGHT + ZoneGates.SIGN_SIZE[2] / 2 - 0.5, -0.4),
				Material = Enum.Material.SmoothPlastic,
				Color = SIGN,
				Parent = zoneFolder,
			})
			local surface = Ui.make("SurfaceGui", {
				Face = Enum.NormalId.Front,
				SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
				PixelsPerStud = ZoneGates.SIGN_PIXELS_PER_STUD,
				LightInfluence = 0,
				Parent = sign,
			})
			result.lockLabel = Ui.label({
				Size = UDim2.fromScale(1, 0.42),
				Text = lockText,
				TextColor3 = Color3.fromRGB(90, 50, 30),
				MaxTextSize = 200, -- big letters (~1.7 studs): readable from the plaza edge
				Parent = surface,
			})
			result.countLabel = Ui.label({
				Size = UDim2.fromScale(1, 0.28),
				Position = UDim2.fromScale(0, 0.42),
				Text = countText,
				TextColor3 = Color3.fromRGB(150, 80, 40),
				MaxTextSize = 200,
				Parent = surface,
			})
			result.hintLabel = Ui.label({
				Size = UDim2.fromScale(0.96, 0.28),
				Position = UDim2.fromScale(0.02, 0.7),
				Text = hintText,
				TextColor3 = Color3.fromRGB(120, 70, 40),
				MaxTextSize = 120,
				Parent = surface,
			})
		else
			local fence = part({
				Name = "Fence",
				Size = Vector3.new(piece.length, ZoneGates.FENCE_HEIGHT, 0.6),
				CFrame = base * CFrame.new(0, ZoneGates.FENCE_HEIGHT / 2, -0.6),
				Material = Enum.Material.Wood,
				Color = WOOD,
				Parent = zoneFolder,
			})
			table.insert(result.fences, fence)
		end
	end
	zoneFolder.Parent = folder
	return result
end

local function confetti(at: Vector3)
	local holder = part({
		Name = "Confetti",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		Position = at,
		Parent = folder,
	})
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 180)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 220, 90)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 200, 255)),
	})
	emitter.Size = NumberSequence.new(0.6, 0.2)
	emitter.Lifetime = NumberRange.new(1, 1.6)
	emitter.Speed = NumberRange.new(14, 22)
	emitter.SpreadAngle = Vector2.new(50, 50)
	emitter.Acceleration = Vector3.new(0, -20, 0)
	emitter.Rate = 0
	emitter.Parent = holder
	emitter:SetAttribute("QualityManaged", true)
	emitter:Emit(QualityView.burst(if reduced then 12 else 40))
	task.delay(2.5, function()
		holder:Destroy()
	end)
end

-- A player standing inside a locked ring (should not happen: everyone spawns on the plaza) is
-- never shut in: the gate lets them out until they are outside.
local function freeIfInside(zoneId: string, gate: Built)
	local index = zoneIndexOf(zoneId)
	local localPlayer = Players.LocalPlayer
	local character = localPlayer and localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local inside = index ~= nil and root ~= nil and ZoneGates.isInside(index, root.Position.X, root.Position.Z)
	-- A guest (near a friend who has it open, G16b) walks through the gate too.
	local open = inside or guestZones[zoneId] == true
	gate.gateWall.CanCollide = not open
	for _, door in gate.doors do
		door.CanCollide = not open
	end
end

-- Twice a second (not every frame): tells a player who walks up to a wall why it is closed,
-- and closes a gate again once a player who was inside a ring has walked out.
local function watch()
	if watching then
		return
	end
	watching = true
	task.spawn(function()
		while next(built) ~= nil do
			task.wait(0.5)
			local localPlayer = Players.LocalPlayer
			local character = localPlayer and localPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			for zoneId, gate in built do
				if not playing then
					freeIfInside(zoneId, gate)
				end
				local index = zoneIndexOf(zoneId)
				if root and index and onNear then
					local cx, cz = MapLayout.getZoneCenter(index)
					local d = Vector2.new(root.Position.X - cx, root.Position.Z - cz).Magnitude
					local now = os.clock()
					if
						d >= ZoneGates.RADIUS
						and d <= ZoneGates.RADIUS + ZoneGates.NEAR
						and now - (nearTold[zoneId] or -math.huge) >= NEAR_COOLDOWN
					then
						nearTold[zoneId] = now
						onNear(
							zoneId,
							Progression.ZONE_UNLOCKS[zoneId] or 0,
							lastDiscoveries,
							Progression.ZONE_LEVELS[zoneId] or 0
						)
					end
				end
			end
		end
		watching = false
	end)
end

-- Called when the player walks up to a locked zone's wall (the HUD shows a notice).
function ZoneGatesView.onNear(callback: (zoneId: string, need: number, have: number, level: number) -> ())
	onNear = callback
end

-- Builds the fences for every zone the player has not opened, updates the signs and removes
-- fences of zones that opened (quietly; the moment is played by ZoneGatesView.playUnlock).
function ZoneGatesView.setState(unlocked: { [string]: boolean }, discoveries: number, level: number, hint: string?)
	lastDiscoveries = discoveries
	lastLevel = level
	lastHint = hint
	if not folder then
		local f = Instance.new("Folder")
		f.Name = "ClientZoneGates"
		f.Parent = workspace
		folder = f
	end
	for zoneId, need in Progression.ZONE_UNLOCKS do
		local open = unlocked[zoneId] == true or need <= 0
		local existing = built[zoneId]
		if open then
			if existing and not playing and not pending[zoneId] then
				existing.folder:Destroy()
				built[zoneId] = nil
			end
		else
			local index = zoneIndexOf(zoneId)
			if index and not existing then
				built[zoneId] = build(zoneId, index)
			elseif existing then
				existing.lockLabel.Text, existing.countLabel.Text, existing.hintLabel.Text = signTexts(zoneId)
			end
			if built[zoneId] then
				freeIfInside(zoneId, built[zoneId])
			end
		end
	end
	if next(built) ~= nil then
		watch()
	end
end

-- The zones this player may enter as a guest (server attribute "GuestZones", Shared.GuestEntry).
function ZoneGatesView.setGuests(set: { [string]: boolean })
	guestZones = set
	for zoneId, gate in built do
		gate.lockLabel.Text, gate.countLabel.Text, gate.hintLabel.Text = signTexts(zoneId)
		if not playing then
			freeIfInside(zoneId, gate)
		end
	end
end

-- A zone just opened: keep its fence until ZoneGatesView.playUnlock shows the moment.
function ZoneGatesView.markOpening(zoneId: string)
	pending[zoneId] = true
end

function ZoneGatesView.setReduced(on: boolean)
	reduced = on
end

-- The opening moment for `zoneId`; calls `done` when the camera is back.
function ZoneGatesView.playUnlock(zoneId: string, done: () -> ())
	pending[zoneId] = nil
	local gate = built[zoneId]
	local index = zoneIndexOf(zoneId)
	if not gate or not index then
		done()
		return
	end
	playing = true
	local camera = workspace.CurrentCamera
	local oldType = camera.CameraType
	-- Whatever happens inside, the camera comes back, the fence goes and the queue goes on.
	local ok, err = pcall(function()
		playMoment(gate, index, camera)
	end)
	if not ok then
		warn("ZoneGatesView.playUnlock: " .. tostring(err))
	end
	camera.CameraType = if oldType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else oldType
	gate.folder:Destroy()
	built[zoneId] = nil
	playing = false
	done()
end

function playMoment(gate: Built, index: number, camera: Camera)
	local gx, gz, fx, fz = ZoneGates.gate(index)
	local ground = gate.gateWall.Position.Y - ZoneGates.WALL_HEIGHT / 2
	local target = Vector3.new(gx, ground + 4, gz)
	local eye = target + Vector3.new(fx, 0, fz) * 24 + Vector3.new(0, 9, 0)
	camera.CameraType = Enum.CameraType.Scriptable
	TweenService:Create(
		camera,
		TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{ CFrame = CFrame.lookAt(eye, target) }
	):Play()
	task.wait(1)
	-- Doors swing outwards (towards the plaza) around their posts.
	for _, door in gate.doors do
		local side = door:GetAttribute("Side") :: number
		local hinge = door.CFrame * CFrame.new(side * door.Size.X / 2, 0, 0)
		local open = hinge * CFrame.Angles(0, side * math.rad(100), 0) * CFrame.new(-side * door.Size.X / 2, 0, 0)
		TweenService:Create(door, TweenInfo.new(0.7, Enum.EasingStyle.Back), { CFrame = open }):Play()
	end
	Sfx.play("unlock") -- the lock clicks open (G16c)
	Sfx.play("rarity.Rare")
	confetti(target + Vector3.new(0, 6, 0))
	-- The wall and fence sink away in a wave going round from the gate.
	local pieces = #gate.walls
	for i, wall in gate.walls do
		local delay = (i - 1) / pieces * 0.8
		local sunk = wall.CFrame * CFrame.new(0, -ZoneGates.WALL_HEIGHT, 0)
		TweenService
			:Create(wall, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, delay), {
				CFrame = sunk,
				Transparency = 1,
			})
			:Play()
		wall.CanCollide = false
	end
	for i, fence in gate.fences do
		local delay = i / pieces * 0.8
		TweenService
			:Create(fence, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, delay), {
				CFrame = fence.CFrame * CFrame.new(0, -ZoneGates.FENCE_HEIGHT - 1, 0),
			})
			:Play()
	end
	task.wait(1.6)
end

return ZoneGatesView
