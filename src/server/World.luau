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
local CAULDRON_HEIGHT = 6
local CAULDRON_DIAMETER = 12
local CAULDRON_POSITION = Vector3.new(0, GROUND_Y + CAULDRON_HEIGHT / 2, 0)
local SHOP_POSITION = Vector3.new(20, GROUND_Y + 3, 0)
local SPAWN_LOCATION_POSITION = Vector3.new(-16, GROUND_Y + 0.5, 0)

type SpawnPoint = {
	id: number,
	part: Part,
	ingredient: string?, -- nil while empty
	generation: number, -- bumps on every take, so stale respawn timers do nothing
}

local rng = Random.new()
local root: Folder
local spawnFolder: Folder
local cauldronBody: Part
local spawnPoints: { [number]: SpawnPoint } = {}
local spawnCount = 0

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

-- Billboard text. sizeInStuds = true makes it scale with distance like a sign in the world.
local function makeBillboard(
	parent: Instance,
	name: string,
	text: string,
	size: UDim2,
	offsetY: number,
	maxDistance: number
): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = size
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = maxDistance
	gui.LightInfluence = 0
	gui.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
	return label
end

local function buildStatic()
	root = Instance.new("Folder")
	root.Name = "MixWorld"
	root.Parent = workspace

	-- Big cauldron in the middle of the map. Cylinders lie along X, so rotate them upright.
	-- Bubbles, steam and light are added by the client (visual effects are client-side).
	local upright = CFrame.Angles(0, 0, math.rad(90))
	cauldronBody = Instance.new("Part")
	cauldronBody.Name = "Cauldron"
	cauldronBody.Shape = Enum.PartType.Cylinder
	cauldronBody.Size = Vector3.new(CAULDRON_HEIGHT, CAULDRON_DIAMETER, CAULDRON_DIAMETER)
	cauldronBody.CFrame = CFrame.new(CAULDRON_POSITION) * upright
	cauldronBody.Color = Color3.fromRGB(40, 40, 52)
	cauldronBody.Material = Enum.Material.Metal
	cauldronBody.Anchored = true
	cauldronBody:SetAttribute("Active", false)
	cauldronBody.Parent = root

	local liquid = Instance.new("Part")
	liquid.Name = "CauldronLiquid"
	liquid.Shape = Enum.PartType.Cylinder
	liquid.Size = Vector3.new(0.4, CAULDRON_DIAMETER - 1.5, CAULDRON_DIAMETER - 1.5)
	liquid.CFrame = CFrame.new(CAULDRON_POSITION + Vector3.new(0, CAULDRON_HEIGHT / 2, 0)) * upright
	liquid.Color = Color3.fromRGB(90, 255, 110)
	liquid.Material = Enum.Material.Neon
	liquid.Anchored = true
	liquid.CanCollide = false
	liquid.Parent = root

	local sign = makeBillboard(cauldronBody, "Sign", "🧪 CAULDRON", UDim2.fromScale(16, 4), 7.5, 1000)
	sign.TextColor3 = Color3.fromRGB(150, 255, 150)
	local signGui = sign.Parent :: BillboardGui
	signGui.AlwaysOnTop = true -- visible from anywhere on the map

	local shop = Instance.new("Part")
	shop.Name = "Shop"
	shop.Size = Vector3.new(6, 6, 4)
	shop.Position = SHOP_POSITION
	shop.Color = Color3.fromRGB(255, 200, 80)
	shop.Anchored = true
	shop.Parent = root
	makeBillboard(shop, "Sign", "🛒 SHOP", UDim2.fromScale(8, 2.5), 5, 300)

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
	local icon = part:FindFirstChild("Icon") :: BillboardGui?
	local name = part:FindFirstChild("NameTag") :: BillboardGui?
	if ingredient then
		local info = Recipes.IngredientInfo[ingredient]
		part.Color = rgb(info.color)
		part.Transparency = 0
	else
		part.Transparency = 1
	end
	for _, gui in { icon, name } do
		if gui then
			gui.Enabled = ingredient ~= nil
			local text = gui:FindFirstChildOfClass("TextLabel")
			if text and ingredient then
				local info = Recipes.IngredientInfo[ingredient]
				text.Text = if gui == icon then info.icon else info.displayName
			end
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
	-- Big emoji icon, readable from far away; it scales with distance like a world object.
	makeBillboard(part, "Icon", "", UDim2.fromScale(3.5, 3.5), 3.2, 200)
	-- Name only up close, above the icon, so names never pile up across the map.
	makeBillboard(part, "NameTag", "", UDim2.fromOffset(130, 30), 5.6, 22)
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

-- Lets clients bubble harder while at least one player is brewing (replicated attribute).
function World.setCauldronActive(active: boolean)
	cauldronBody:SetAttribute("Active", active)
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
