--!strict
-- The world at runtime: builds the map (MapBuilder) and manages ingredient spawn points,
-- which spawn in their own zone. The server is the only authority on which spawn holds
-- which ingredient.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local MapLayout = require(ReplicatedStorage.Shared.MapLayout)
local Models = require(ReplicatedStorage.Shared.Models)
local Spawns = require(ReplicatedStorage.Shared.Spawns)

local MapBuilder = require(script.Parent.MapBuilder)

local World = {}

local SPAWN_HEIGHT = MapLayout.ZONE_FLOOR_TOP + 1.5

type SpawnPoint = {
	id: number,
	zoneIndex: number,
	part: Part,
	ingredient: string?, -- nil while empty
	generation: number, -- bumps on every take, so stale respawn timers do nothing
}

local rng = Random.new()
local map: MapBuilder.BuiltMap
local spawnPoints: { [number]: SpawnPoint } = {}
local spawnCount = 0

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function makeBillboard(parent: Instance, name: string, size: UDim2, offsetY: number, maxDistance: number)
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
	label.Text = ""
	label.Parent = gui
end

local function setIngredient(point: SpawnPoint, ingredient: string?)
	point.ingredient = ingredient
	local part = point.part

	-- Studio model if there is one, else the multi-part placeholder shape (Shared.Shapes).
	-- Clients make it float and spin (Client.IngredientBob).
	local oldModel = part:FindFirstChild("IngredientModel")
	if oldModel then
		oldModel:Destroy()
	end
	local shadow = part:FindFirstChild("Shadow") :: BasePart?
	if ingredient then
		local model = Models.place(
			ingredient,
			CFrame.new(part.Position.X, MapLayout.ZONE_FLOOR_TOP + 0.6, part.Position.Z),
			Models.SIZE.Ingredient,
			part,
			false
		)
		if model then
			model.Name = "IngredientModel"
		end
		if shadow then
			shadow.Color = rgb(Catalog.IngredientInfo[ingredient].color)
		end
	end
	if shadow then
		shadow.Transparency = if ingredient then 0.45 else 1
	end

	for _, guiName in { "Icon", "NameTag" } do
		local gui = part:FindFirstChild(guiName) :: BillboardGui?
		if gui then
			gui.Enabled = ingredient ~= nil
			local text = gui:FindFirstChildOfClass("TextLabel")
			if text and ingredient then
				local info = Catalog.IngredientInfo[ingredient]
				if guiName == "Icon" then
					text.Text = info.icon
				else
					-- Localized on each client (Shared.Strings key).
					text:SetAttribute("TextKey", "ingredient." .. ingredient)
				end
			end
		end
	end
	-- Replicated so the client can show prompts; the server never reads it back.
	part:SetAttribute("Ingredient", ingredient or "")
end

local function createSpawn(id: number)
	local zoneIndex, x, z = MapLayout.getSpawnPlacement(id)
	local part = Instance.new("Part")
	part.Name = "Spawn_" .. id
	-- Invisible anchor; the visible thing is the ingredient model inside it.
	part.Size = Vector3.new(1, 1, 1)
	part.Position = Vector3.new(x, SPAWN_HEIGHT, z)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	-- Carries the "Pick up" prompt: keep it queryable and touchable.
	part.CanTouch = true
	part.CanQuery = true
	part:SetAttribute("SpawnId", id)
	-- Big emoji icon, readable from far away; it scales with distance like a world object.
	makeBillboard(part, "Icon", UDim2.fromScale(3.5, 3.5), 3.2, 200)
	-- Name only up close, above the icon, so names never pile up across the map.
	makeBillboard(part, "NameTag", UDim2.fromOffset(130, 30), 6.4, 22)
	-- Small coloured ring under the ingredient.
	local shadow = Instance.new("Part")
	shadow.Name = "Shadow"
	shadow.Shape = Enum.PartType.Cylinder
	shadow.Size = Vector3.new(0.1, 2.6, 2.6)
	shadow.CFrame = CFrame.new(x, MapLayout.ZONE_FLOOR_TOP + 0.06, z) * CFrame.Angles(0, 0, math.rad(90))
	shadow.Material = Enum.Material.SmoothPlastic
	shadow.Anchored = true
	shadow.CanCollide = false
	shadow.CanQuery = false
	shadow.CanTouch = false
	shadow.CastShadow = false
	shadow.Parent = part
	part.Parent = map.spawnFolder

	local point: SpawnPoint = { id = id, zoneIndex = zoneIndex, part = part, ingredient = nil, generation = 0 }
	spawnPoints[id] = point
	setIngredient(point, MapLayout.pickIngredient(zoneIndex, rng:NextNumber()))
end

-- Grows or shrinks the spawn points to match the player count (2 per player, at least 10).
local function updateSpawnCount()
	local target = Spawns.getTargetCount(#Players:GetPlayers(), MapLayout.MAX_SPAWNS)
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

-- The map's root folder (workspace.MixWorld).
function World.getRoot(): Instance
	return map.root
end

function World.getCauldronPosition(): Vector3
	return map.cauldronPosition
end

-- Where players mix: the Mix Computer in front of the cauldron.
function World.getComputerPosition(): Vector3
	return map.computer.Position
end

function World.getShopPosition(): Vector3
	return map.shopPosition
end

-- Ingredient and position of a spawn point that currently holds an ingredient, or nil.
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
			setIngredient(point, MapLayout.pickIngredient(point.zoneIndex, rng:NextNumber()))
		end
	end)
	return ingredient
end

-- Lets clients bubble harder while at least one player is brewing (replicated attribute).
function World.setCauldronActive(active: boolean)
	map.cauldronBody:SetAttribute("Active", active)
end

-- The giant billboard screen part (its "Feed" attribute is written by the Billboard module).
function World.getBillboardScreen(): Part
	return map.billboardScreen
end

function World.start()
	map = MapBuilder.build()
	updateSpawnCount()
	Players.PlayerAdded:Connect(updateSpawnCount)
	Players.PlayerRemoving:Connect(function()
		-- The leaving player is still listed during PlayerRemoving.
		task.defer(updateSpawnCount)
	end)
end

return World
