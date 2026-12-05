--!strict
-- Hidden Discovery Spots at runtime (rules in Shared.SecretSpots). The server places each special
-- element on one of its candidates, from a seed of its own (so servers differ), and moves it to a
-- different candidate every 15 minutes. Everyone sees the same spot; collecting is personal
-- (GameService checks distance and records it in the player's save data).
--
-- Events for later features:
--   ServerStorage.SecretEvents.ZoneSecretsComplete (BindableEvent): (player, zoneId) once all
--   element types of a zone are found (for the portal rune, design section 8).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Models = require(ReplicatedStorage.Shared.Models)
local SecretSpots = require(ReplicatedStorage.Shared.SecretSpots)

local SecretService = {}

local rotation: SecretSpots.Rotation
local parts: { [string]: Part } = {}
local zoneComplete: BindableEvent

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- A small anchor part holding the element model, a faint sparkle and a soft light, so it is
-- never fully invisible but does not shout either.
local function makeSpot(folder: Folder, elementId: string): Part
	local info = Catalog.IngredientInfo[elementId]
	local anchor = Instance.new("Part")
	anchor.Name = "Secret_" .. elementId
	anchor.Size = Vector3.new(2, 2, 2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	-- Carries the "Collect" prompt: keep it queryable and touchable.
	anchor.CanTouch = true
	anchor.CanQuery = true
	anchor:SetAttribute("SecretElement", elementId)

	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Name = "Glint"
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(rgb(info.color))
	sparkle.LightEmission = 0.5 -- G8 limit
	sparkle.Rate = 3
	sparkle.Lifetime = NumberRange.new(0.8, 1.4)
	sparkle.Speed = NumberRange.new(0.5, 1.2)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Transparency = NumberSequence.new(0.2)
	sparkle.Parent = anchor

	local light = Instance.new("PointLight")
	light.Name = "Glow"
	light.Color = rgb(info.color)
	light.Range = 6
	light.Brightness = 0.6
	light.Shadows = false
	light.Parent = anchor

	anchor.Parent = folder
	return anchor
end

local function place(elementId: string)
	local anchor = parts[elementId]
	local index = rotation.current[elementId]
	local p = SecretSpots.position(elementId, index)
	if not anchor or not p then
		return
	end
	anchor.Position = Vector3.new(p[1], p[2], p[3])
	local old = anchor:FindFirstChild("ElementModel")
	if old then
		old:Destroy()
	end
	local model = Models.place(elementId, CFrame.new(p[1], p[2] - 1, p[3]), Models.SIZE.Ingredient, anchor, false)
	if model then
		model.Name = "ElementModel"
	end
	-- Replicated: clients show the prompt and dim the spot if this player already has it.
	anchor:SetAttribute("SpotIndex", index)
end

-- The element's current candidate index and world position, or nil for an unknown id.
function SecretService.getCurrent(elementId: unknown): (number?, Vector3?)
	if type(elementId) ~= "string" or not parts[elementId] then
		return nil, nil
	end
	return rotation.current[elementId], parts[elementId].Position
end

function SecretService.fireZoneComplete(player: Player, zoneId: string)
	zoneComplete:Fire(player, zoneId)
end

function SecretService.start(world: Instance)
	local events = Instance.new("Folder")
	events.Name = "SecretEvents"
	zoneComplete = Instance.new("BindableEvent")
	zoneComplete.Name = "ZoneSecretsComplete"
	zoneComplete.Parent = events
	events.Parent = ServerStorage

	-- A seed of this server's own: servers place the elements differently.
	local seed = 0
	for _, byte in { string.byte(HttpService:GenerateGUID(false), 1, -1) } do
		seed = (seed * 31 + byte) % 2147483647
	end
	rotation = SecretSpots.newRotation(seed, os.clock())

	local folder = Instance.new("Folder")
	folder.Name = "SecretSpots"
	for _, element in SecretSpots.Elements do
		parts[element.id] = makeSpot(folder, element.id)
		place(element.id)
	end
	folder.Parent = world

	task.spawn(function()
		while true do
			task.wait(math.max(1, rotation.nextAt - os.clock()))
			for _, id in SecretSpots.advance(rotation, os.clock()) do
				place(id)
			end
		end
	end)
end

return SecretService
