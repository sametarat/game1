--!strict
-- Makes every equipped pet easy to spot (G12d): its name above it (hidden past
-- PetVisual.NAME_DISTANCE), a thin white outline (own pet always, others up close), and for
-- your own pet a slow up-and-down bob. The bob moves the follow target on your own character;
-- your client simulates your pet's physics, so everyone sees the bob. No per-frame code.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local PetVisual = require(ReplicatedStorage.Shared.PetVisual)
local L = require(script.Parent.L)

local PetMotion = {}

local TAG_NAME = "PetNameTag"
local OUTLINE_NAME = "PetOutline"
local player = Players.LocalPlayer

local function mainPart(model: Model): BasePart?
	return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
end

local function decorate(model: Model)
	local petId = model:GetAttribute("PetId")
	local main = mainPart(model)
	if type(petId) ~= "string" or not main or main:FindFirstChild(TAG_NAME) then
		return
	end
	local _, size = model:GetBoundingBox()
	local tag = Instance.new("BillboardGui")
	tag.Name = TAG_NAME
	tag.Size = UDim2.fromOffset(150, 28)
	tag.StudsOffset = Vector3.new(0, size.Y / 2 + 0.8, 0)
	tag.MaxDistance = PetVisual.NAME_DISTANCE
	tag.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	local info = Catalog.Results[petId]
	local ring = info and PetVisual.RING_COLORS[info.rarity]
	label.TextColor3 = if ring then Color3.fromRGB(ring[1], ring[2], ring[3]) else Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = L.result(petId)
	label.Parent = tag
	tag.Parent = main
	local outline = Instance.new("Highlight")
	outline.Name = OUTLINE_NAME
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.new(1, 1, 1)
	outline.OutlineTransparency = 0.3
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Enabled = false
	outline.Parent = model
end

-- The bob: the follow target on your own root goes up and down forever (one tween).
local bobbing: Attachment? = nil
local function startBob(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local target = root and root:WaitForChild("PetTarget", 20)
	if not target or not target:IsA("Attachment") or bobbing == target then
		return
	end
	bobbing = target
	local base = target.Position
	local half = PetVisual.BOB.height / 2
	target.Position = base - Vector3.new(0, half, 0)
	TweenService:Create(
		target,
		TweenInfo.new(PetVisual.BOB.seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = base + Vector3.new(0, half, 0) }
	):Play()
end

local function update()
	local myCharacter = player.Character
	local myRoot = myCharacter and myCharacter:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, other in Players:GetPlayers() do
		local character = other.Character
		if character then
			for _, child in character:GetChildren() do
				if child:IsA("Model") and child:GetAttribute("PetId") then
					decorate(child)
					local outline = child:FindFirstChild(OUTLINE_NAME)
					local main = mainPart(child)
					if outline and outline:IsA("Highlight") and main then
						local distance = if myRoot then (main.Position - myRoot.Position).Magnitude else 0
						outline.Enabled = PetVisual.showOutline(other == player, distance)
					end
				end
			end
		end
	end
end

function PetMotion.start()
	player.CharacterAdded:Connect(function(character)
		task.spawn(startBob, character)
	end)
	if player.Character then
		task.spawn(startBob, player.Character)
	end
	task.spawn(function()
		while true do
			pcall(update)
			task.wait(1)
		end
	end)
end

return PetMotion
