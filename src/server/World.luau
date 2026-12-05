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
local Strings = require(ReplicatedStorage.Shared.Strings)

local MapBuilder = require(script.Parent.MapBuilder)

local World = {}

local SPAWN_HEIGHT = MapLayout.ZONE_FLOOR_TOP + 1.5
local INGREDIENT_MODEL_SIZE = 3
local MAX_BOARD_LINES = 6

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
local recentDiscoveries: { string } = {}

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

	-- Studio model if there is one, else the coloured ball.
	local oldModel = part:FindFirstChild("IngredientModel")
	if oldModel then
		oldModel:Destroy()
	end
	local hasModel = false
	if ingredient then
		local model = Models.place(
			ingredient,
			CFrame.new(part.Position.X, MapLayout.ZONE_FLOOR_TOP + 0.3, part.Position.Z),
			INGREDIENT_MODEL_SIZE,
			part,
			false
		)
		if model then
			model.Name = "IngredientModel"
			hasModel = true
		end
		part.Color = rgb(Catalog.IngredientInfo[ingredient].color)
	end
	part.Transparency = if ingredient and not hasModel then 0 else 1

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
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(2.5, 2.5, 2.5)
	part.Position = Vector3.new(x, SPAWN_HEIGHT, z)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part:SetAttribute("SpawnId", id)
	-- Big emoji icon, readable from far away; it scales with distance like a world object.
	makeBillboard(part, "Icon", UDim2.fromScale(3.5, 3.5), 3.2, 200)
	-- Name only up close, above the icon, so names never pile up across the map.
	makeBillboard(part, "NameTag", UDim2.fromOffset(130, 30), 6.4, 22)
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

function World.getCauldronPosition(): Vector3
	return map.cauldronPosition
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

-- Adds a line to the discovery board on the plaza (this server's latest discoveries).
function World.addDiscovery(playerName: string, resultId: string)
	local info = Catalog.Results[resultId]
	if not info then
		return
	end
	table.insert(
		recentDiscoveries,
		1,
		string.format("⭐ %s: %s", playerName, Strings.get("en", "result." .. resultId))
	)
	while #recentDiscoveries > MAX_BOARD_LINES do
		table.remove(recentDiscoveries)
	end
	map.setRecentDiscoveries(recentDiscoveries)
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
