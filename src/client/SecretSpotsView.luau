--!strict
-- Hidden Discovery Spots on the client (rules in Shared.SecretSpots, placement by the server).
-- Each spot gets a "Pick up" prompt; spots this player already collected are dimmed and have no
-- prompt (collection is personal). Nearby, a soft 3D sparkle sound hints at the spot.
--
-- Pet hook (pet growth, later): `SecretSpotsView.NearestChanged` fires (elementId?, position?)
-- when the nearest uncollected element within the hint range changes, and
-- `SecretSpotsView.nearest()` returns it, so a Baby-stage-or-older pet can look and hop that way.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local SecretSpots = require(ReplicatedStorage.Shared.SecretSpots)
local Progression = require(game:GetService("ReplicatedStorage").Shared.Progression)
local PromptView = require(script.Parent.PromptView)
local L = require(script.Parent.L)
local QualityView = require(script.Parent.QualityView)
local Sfx = require(script.Parent.Sfx)

local SecretSpotsView = {}

local HINT_EVERY = 4 -- seconds between sparkle sounds while near
local CHECK_EVERY = 0.5

local nearestChanged = Instance.new("BindableEvent")
SecretSpotsView.NearestChanged = nearestChanged.Event

local collected: { [string]: boolean } = {}
local anchors: { [BasePart]: ProximityPrompt } = {}
local nearestId: string? = nil
local nearestPosition: Vector3? = nil

local function spotKey(anchor: BasePart): string?
	local id = anchor:GetAttribute("SecretElement")
	local index = anchor:GetAttribute("SpotIndex")
	if type(id) ~= "string" or type(index) ~= "number" then
		return nil
	end
	return SecretSpots.spotKey(id, index)
end

local function isCollected(anchor: BasePart): boolean
	local key = spotKey(anchor)
	return key ~= nil and collected[key] == true
end

-- Collected spots stay visible but faint, so the player knows to come back after it moves.
local function refresh(anchor: BasePart)
	local prompt = anchors[anchor]
	local done = isCollected(anchor)
	if prompt then
		prompt.Enabled = not done
	end
	local glint = anchor:FindFirstChild("Glint") :: ParticleEmitter?
	if glint then
		local base = if done then 0.5 else 3
		glint:SetAttribute("QualityBaseRate", base) -- QualityView re-applies from this base
		glint.Rate = QualityView.rate(base)
	end
	local model = anchor:FindFirstChild("ElementModel")
	if model then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = if done then 0.6 else 0
			end
		end
	end
end

local function watch(anchor: Instance, onCollect: (string, Vector3) -> ())
	if not anchor:IsA("BasePart") then
		return
	end
	local id = anchor:GetAttribute("SecretElement")
	if type(id) ~= "string" or not Catalog.isElement(id) then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	PromptView.style(prompt) -- kit look (Client.PromptView)
	prompt.ActionText = L.t("prompt.pickUp")
	prompt.ObjectText = L.ingredient(id)
	prompt.MaxActivationDistance = Config.INTERACT_RANGE
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	anchors[anchor] = prompt
	prompt.Triggered:Connect(function()
		onCollect(id, anchor.Position)
	end)
	anchor:GetAttributeChangedSignal("SpotIndex"):Connect(function()
		refresh(anchor)
	end)
	anchor.ChildAdded:Connect(function()
		refresh(anchor)
	end)
	refresh(anchor)
end

-- The player's collected spots, from the state update.
-- Zones this player has opened (G16): no hints for elements behind a lock wall.
local unlockedZones: { [string]: boolean }? = nil
function SecretSpotsView.setUnlocked(unlocked: { [string]: boolean })
	unlockedZones = unlocked
end

local function isLocked(anchor: BasePart): boolean
	local element = anchor:GetAttribute("SecretElement")
	return unlockedZones ~= nil
		and type(element) == "string"
		and not Progression.isIngredientOpen(element, unlockedZones)
end

function SecretSpotsView.setCollected(spots: { [string]: boolean }?)
	collected = spots or {}
	for anchor in anchors do
		refresh(anchor)
	end
end

-- The nearest uncollected element within the hint range, or nil.
function SecretSpotsView.nearest(): (string?, Vector3?)
	return nearestId, nearestPosition
end

function SecretSpotsView.start(world: Instance, onCollect: (elementId: string, position: Vector3) -> ())
	local folder = world:WaitForChild("SecretSpots", 30)
	if not folder then
		return
	end
	for _, child in folder:GetChildren() do
		watch(child, onCollect)
	end
	folder.ChildAdded:Connect(function(child)
		watch(child, onCollect)
	end)

	-- A slow check (twice a second), not every frame.
	local player = Players.LocalPlayer
	local lastHint: { [BasePart]: number } = {}
	task.spawn(function()
		while true do
			task.wait(CHECK_EVERY)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local bestId: string?, bestPosition: Vector3?, best = nil, nil, SecretSpots.HINT_RANGE
			if root then
				local now = os.clock()
				for anchor in anchors do
					if anchor.Parent and not isCollected(anchor) and not isLocked(anchor) then
						local d = (anchor.Position - root.Position).Magnitude
						if d <= SecretSpots.HINT_RANGE then
							if now - (lastHint[anchor] or -math.huge) >= HINT_EVERY then
								lastHint[anchor] = now
								Sfx.play("secret.hint", { at = anchor })
							end
							if d < best then
								best = d
								bestId = anchor:GetAttribute("SecretElement") :: string
								bestPosition = anchor.Position
							end
						end
					end
				end
			end
			if bestId ~= nearestId then
				nearestId, nearestPosition = bestId, bestPosition
				nearestChanged:Fire(bestId, bestPosition)
			end
		end
	end)
end

return SecretSpotsView
