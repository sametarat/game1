--!strict
-- Snow piles and snowballs (G18e), while Winter Mix is on. Builds the piles (Shared.WinterLook)
-- into the event folder and keeps, in server memory only, when each player last took from each
-- pile and how many snowballs they carry. GameService owns the remotes and calls in here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventService = require(script.Parent.EventService)
local Models = require(ReplicatedStorage.Shared.Models)
local Shapes3D = require(ReplicatedStorage.Shared.Shapes3D)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)

local SnowService = {}

local piles: { [number]: { pile: WinterLook.Pile, position: Vector3 } } = {}
local lastTaken: { [Player]: { [number]: number } } = {}
-- Hidden Carrots and Coal (G18j).
local secrets: { [number]: { secret: WinterLook.Secret, position: Vector3 } } = {}
local secretTaken: { [Player]: { [number]: number } } = {}
local ammo: { [Player]: number } = {}
-- Rolling (G18j): distance rolled with the current snowball and the last measured position.
local rolled: { [Player]: number } = {}
local lastPos: { [Player]: Vector3 } = {}

local SNOW = Color3.fromRGB(WinterLook.SNOW[1], WinterLook.SNOW[2], WinterLook.SNOW[3])

local function groundY(root: Instance, x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root }
	local hit = workspace:Raycast(Vector3.new(x, 80, z), Vector3.new(0, -120, 0), params)
	return if hit then hit.Position.Y else 0
end

-- A soft snow mound with a smaller lump on top (2 parts, not solid). Its model carries PileId;
-- clients put the "Take snow" prompt on it.
function SnowService.buildPiles(root: Instance, folder: Instance)
	local holder = Instance.new("Folder")
	holder.Name = "SnowPiles"
	table.clear(piles)
	for _, pile in WinterLook.snowPiles() do
		local y = groundY(root, pile.x, pile.z)
		local model = Instance.new("Model")
		model.Name = "SnowPile"
		model:SetAttribute("PileId", pile.id)
		local function mound(name: string, size: Vector3, at: Vector3): Part
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Snow
			p.Color = SNOW
			p.Position = at
			Shapes3D.makeRound(p, size)
			p.Parent = model
			return p
		end
		model.PrimaryPart = mound("Mound", Vector3.new(4.4, 2, 4), Vector3.new(pile.x, y + 0.6, pile.z))
		mound("Lump", Vector3.new(2, 1.3, 2), Vector3.new(pile.x + 0.5, y + 1.5, pile.z - 0.3))
		model.Parent = holder
		piles[pile.id] = { pile = pile, position = Vector3.new(pile.x, y + 1, pile.z) }
	end
	holder.Parent = folder
end

-- Small hidden Carrots and Coal (G18j): the placeholder model at 60 %, anchored, not solid.
function SnowService.buildSecrets(root: Instance, folder: Instance)
	local holder = Instance.new("Folder")
	holder.Name = "WinterSecrets"
	table.clear(secrets)
	for _, secret in WinterLook.winterSecrets() do
		local y = groundY(root, secret.x, secret.z)
		local model = Models.make(secret.item)
		if model then
			model.Name = "WinterSecret"
			model:SetAttribute("SecretId", secret.id)
			model:SetAttribute("Item", secret.item)
			model:ScaleTo(0.6)
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanTouch = false
					d.CastShadow = false
				end
			end
			local _, size = model:GetBoundingBox()
			model:PivotTo(CFrame.new(secret.x, y + size.Y / 2, secret.z))
			model.Parent = holder
			secrets[secret.id] = { secret = secret, position = Vector3.new(secret.x, y + 0.5, secret.z) }
		end
	end
	holder.Parent = folder
end

function SnowService.getSecret(id: unknown): (WinterLook.Secret?, Vector3?)
	if type(id) ~= "number" then
		return nil, nil
	end
	local entry = secrets[id]
	if not entry then
		return nil, nil
	end
	return entry.secret, entry.position
end

-- Takes a hidden Carrot/Coal if this player's (long) refill there is over.
function SnowService.takeSecret(player: Player, id: number, now: number): boolean
	local mine = secretTaken[player]
	if not mine then
		mine = {}
		secretTaken[player] = mine
	end
	local last = mine[id]
	if last ~= nil and now - last < WinterLook.SECRET_COOLDOWN then
		return false
	end
	mine[id] = now
	return true
end

-- Gives back a take that could not be used (bag full).
function SnowService.untakeSecret(player: Player, id: number)
	local mine = secretTaken[player]
	if mine then
		mine[id] = nil
	end
end

-- The pile with this id while the event is on.
function SnowService.getPile(id: unknown): (WinterLook.Pile?, Vector3?)
	if type(id) ~= "number" then
		return nil, nil
	end
	local entry = piles[id]
	if not entry then
		return nil, nil
	end
	return entry.pile, entry.position
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function setRoll(player: Player, distance: number)
	rolled[player] = distance
	local size = WinterLook.rollSize(distance)
	if player:GetAttribute("RollSize") ~= size then
		player:SetAttribute("RollSize", size)
	end
	-- A giant snowball is slow to push (and nothing else changes the walk speed).
	local humanoid = humanoidOf(player)
	if humanoid then
		humanoid.WalkSpeed = if size >= #WinterLook.ROLL then WinterLook.GIANT_WALKSPEED else WinterLook.WALKSPEED
	end
end

-- Takes from a pile if this player's cooldown there is over. Refills the snowballs.
function SnowService.take(player: Player, id: number, now: number): boolean
	local mine = lastTaken[player]
	if not mine then
		mine = {}
		lastTaken[player] = mine
	end
	if not WinterLook.canCollect(mine[id], now) then
		return false
	end
	mine[id] = now
	ammo[player] = WinterLook.MAX_SNOWBALLS
	player:SetAttribute("Snowballs", WinterLook.MAX_SNOWBALLS)
	if rolled[player] == nil then
		setRoll(player, 0)
	end
	return true
end

-- Size (1 small .. 3 giant) of the snowball in front of the player's feet, 0 without one.
function SnowService.rollSize(player: Player): number
	if (ammo[player] or 0) <= 0 then
		return 0
	end
	return WinterLook.rollSize(rolled[player] or 0)
end

-- Uses one snowball; returns its size (1-3), or 0 when the player has none. The next one
-- starts small again.
function SnowService.useSnowball(player: Player): number
	local n = ammo[player] or 0
	if n <= 0 then
		return 0
	end
	local size = WinterLook.rollSize(rolled[player] or 0)
	ammo[player] = n - 1
	player:SetAttribute("Snowballs", n - 1)
	setRoll(player, 0)
	if n - 1 <= 0 then
		player:SetAttribute("RollSize", nil)
	end
	return size
end

-- Every ROLL_TICK: players carrying snowballs grow them by walking on the ground.
local function rollTick(dt: number)
	for player, n in ammo do
		local humanoid = humanoidOf(player)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if n > 0 and humanoid and root and humanoid.Health > 0 then
			local here = root.Position
			local before = lastPos[player]
			lastPos[player] = here
			if before and humanoid.FloorMaterial ~= Enum.Material.Air then
				local moved = Vector3.new(here.X - before.X, 0, here.Z - before.Z).Magnitude
				setRoll(player, WinterLook.rollStep(rolled[player] or 0, moved, dt, WinterLook.WALKSPEED))
			end
		else
			lastPos[player] = nil
		end
	end
end

function SnowService.isOn(): boolean
	return EventService.isActive(WinterLook.EVENT)
end

function SnowService.start()
	EventService.onChanged(function(id: string, on: boolean)
		if id ~= WinterLook.EVENT then
			return
		end
		if on then
			local folder = EventService.folder(id)
			local root = folder and folder.Parent and folder.Parent.Parent
			if folder and root then
				SnowService.buildPiles(root, folder)
				SnowService.buildSecrets(root, folder)
			end
		else
			table.clear(piles) -- the models went with the event folder
			table.clear(secrets)
			for player in ammo do
				player:SetAttribute("Snowballs", nil)
				setRoll(player, 0) -- walk speed back to normal
				player:SetAttribute("RollSize", nil)
			end
			table.clear(ammo)
			table.clear(rolled)
			table.clear(lastPos)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastTaken[player] = nil
		secretTaken[player] = nil
		ammo[player] = nil
		rolled[player] = nil
		lastPos[player] = nil
	end)
	task.spawn(function()
		while true do
			local dt = task.wait(WinterLook.ROLL_TICK)
			rollTick(dt)
		end
	end)
end

return SnowService
