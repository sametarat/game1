--!strict
-- Builds the placeholder map (cauldron, shop, spawn location) and manages ingredient spawn points.
-- The server is the only authority on which spawn holds which ingredient.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Recipes = require(ReplicatedStorage.Shared.Recipes)
local Spawns = require(ReplicatedStorage.Shared.Spawns)

local World = {}

local GROUND_Y = 0 -- top of the Baseplate
local CAULDRON_POSITION = Vector3.new(0, GROUND_Y + 2, 0)
local SHOP_POSITION = Vector3.new(18, GROUND_Y + 3, 0)
local SPAWN_LOCATION_POSITION = Vector3.new(-14, GROUND_Y + 0.5, 0)

type SpawnPoint = {
	id: number,
	part: Part,
	ingredient: string?, -- nil while empty
	generation: number, -- bumps on every take, so stale respawn timers do nothing
}

local rng = Random.new()
local root: Folder
local spawnFolder: Folder
local cauldronFire: Fire
local spawnPoints: { [number]: SpawnPoint } = {}
local spawnCount = 0

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function makeLabel(parent: Instance, text: string, offsetY: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(140, 36)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 80
	gui.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
	return label
end

local function buildStatic()
	root = Instance.new("Folder")
	root.Name = "MixWorld"
	root.Parent = workspace

	local cauldron = Instance.new("Part")
	cauldron.Name = "Cauldron"
	cauldron.Shape = Enum.PartType.Cylinder
	cauldron.Size = Vector3.new(4, 7, 7) -- cylinder axis is X
	cauldron.CFrame = CFrame.new(CAULDRON_POSITION) * CFrame.Angles(0, 0, math.rad(90))
	cauldron.Color = Color3.fromRGB(45, 45, 55)
	cauldron.Material = Enum.Material.Metal
	cauldron.Anchored = true
	cauldron.Parent = root
	makeLabel(cauldron, "Cauldron", 4)

	cauldronFire = Instance.new("Fire")
	cauldronFire.Color = Color3.fromRGB(140, 255, 120)
	cauldronFire.SecondaryColor = Color3.fromRGB(60, 160, 255)
	cauldronFire.Size = 6
	cauldronFire.Enabled = false
	cauldronFire.Parent = cauldron

	local shop = Instance.new("Part")
	shop.Name = "Shop"
	shop.Size = Vector3.new(6, 6, 4)
	shop.Position = SHOP_POSITION
	shop.Color = Color3.fromRGB(255, 200, 80)
	shop.Anchored = true
	shop.Parent = root
	makeLabel(shop, "Shop", 4.5)

	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "PlayerSpawn"
	spawnLocation.Size = Vector3.new(6, 1, 6)
	spawnLocation.Position = SPAWN_LOCATION_POSITION
	spawnLocation.Anchored = true
	spawnLocation.Neutral = true
	spawnLocation.Duration = 0 -- no force field
	spawnLocation.Parent = root

	spawnFolder = Instance.new("Folder")
	spawnFolder.Name = "IngredientSpawns"
	spawnFolder.Parent = root
end

local function setIngredient(point: SpawnPoint, ingredient: string?)
	point.ingredient = ingredient
	local part = point.part
	local label = part:FindFirstChild("Label") :: BillboardGui?
	if ingredient then
		local info = Recipes.IngredientInfo[ingredient]
		part.Color = rgb(info.color)
		part.Transparency = 0
		if label then
			label.Enabled = true
			local text = label:FindFirstChildOfClass("TextLabel")
			if text then
				text.Text = info.displayName
			end
		end
	else
		part.Transparency = 1
		if label then
			label.Enabled = false
		end
	end
	-- Replicated so the client can show prompts; the server never reads it back.
	part:SetAttribute("Ingredient", ingredient or "")
end

local function createSpawn(id: number)
	local x, z = Spawns.getOffset(id)
	local part = Instance.new("Part")
	part.Name = "Spawn_" .. id
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(2.5, 2.5, 2.5)
	part.Position = Vector3.new(x, GROUND_Y + 1.5, z)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part:SetAttribute("SpawnId", id)
	makeLabel(part, "", 2.5)
	part.Parent = spawnFolder

	local point: SpawnPoint = { id = id, part = part, ingredient = nil, generation = 0 }
	spawnPoints[id] = point
	setIngredient(point, Spawns.pickIngredient(rng:NextNumber()))
end

-- Grows or shrinks the spawn points to match the player count (2 per player, at least 10).
local function updateSpawnCount()
	local target = Spawns.getTargetCount(#Players:GetPlayers())
	while spawnCount < target do
		spawnCount += 1
		createSpawn(spawnCount)
	end
	while spawnCount > target do
		local point = spawnPoints[spawnCount]
		spawnPoints[spawnCount] = nil
		if point then
			point.part:Destroy()
		end
		spawnCount -= 1
	end
end

function World.getCauldronPosition(): Vector3
	return CAULDRON_POSITION
end

function World.getShopPosition(): Vector3
	return SHOP_POSITION
end

-- Position of a spawn point that currently holds an ingredient, or nil.
function World.getAvailableSpawn(spawnId: unknown): (string?, Vector3?)
	if type(spawnId) ~= "number" then
		return nil, nil
	end
	local point = spawnPoints[spawnId]
	if not point or not point.ingredient then
		return nil, nil
	end
	return point.ingredient, point.part.Position
end

-- Empties a spawn point and schedules its refill. Call only after validating the player.
function World.takeIngredient(spawnId: number): string?
	local point = spawnPoints[spawnId]
	if not point or not point.ingredient then
		return nil
	end
	local ingredient = point.ingredient
	point.generation += 1
	local generation = point.generation
	setIngredient(point, nil)

	task.delay(Config.SPAWN_RESPAWN_SECONDS, function()
		-- Skip if the point was removed (fewer players) or taken again meanwhile.
		if spawnPoints[spawnId] == point and point.generation == generation then
			setIngredient(point, Spawns.pickIngredient(rng:NextNumber()))
		end
	end)
	return ingredient
end

-- Shows bubbling while at least one player is brewing.
function World.setCauldronActive(active: boolean)
	cauldronFire.Enabled = active
end

function World.start()
	buildStatic()
	updateSpawnCount()
	Players.PlayerAdded:Connect(updateSpawnCount)
	Players.PlayerRemoving:Connect(function()
		-- The leaving player is still listed during PlayerRemoving.
		task.defer(updateSpawnCount)
	end)
end

return World
