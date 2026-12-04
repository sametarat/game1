--!strict
-- Placeholder visual for the equipped result: one small part welded next to the character.
-- Pets float beside the shoulder, gear is held in front. One part per player keeps part count low.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Models = require(ReplicatedStorage.Shared.Models)

local EquipVisuals = {}

local VISUAL_NAME = "EquippedVisual"
local EFFECTS: { [string]: string } = { Sparkles = "Sparkles", Smoke = "Smoke", Fire = "Fire" }

function EquipVisuals.apply(player: Player, resultId: string)
	local character = player.Character
	if not character then
		return
	end
	local old = character:FindFirstChild(VISUAL_NAME)
	if old then
		old:Destroy()
	end

	local info = Catalog.Results[resultId]
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if resultId == "" or not info or not rootPart then
		return
	end

	local visual = info.visual
	local isPet = info.kind == "Pet"
	local size = 1.2 * visual.scale
	local offset = if isPet then CFrame.new(2.5, 1.5, 0.5) else CFrame.new(1.2, -0.3, -1.2)

	-- Studio model if there is one (ReplicatedStorage.Assets.Models[resultId]).
	local model = Models.attach(resultId, rootPart, offset, size * 1.6, character)
	if model then
		model.Name = VISUAL_NAME
		return
	end

	local part = Instance.new("Part")
	part.Name = VISUAL_NAME
	part.Shape = if isPet then Enum.PartType.Ball else Enum.PartType.Block
	part.Size = if isPet then Vector3.new(size, size, size) else Vector3.new(size * 0.5, size * 0.5, size * 1.6)
	part.Color = Color3.fromRGB(visual.color[1], visual.color[2], visual.color[3])
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CFrame = rootPart.CFrame * offset

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = rootPart
	weld.Part1 = part
	weld.Parent = part

	local effectClass = visual.effect and EFFECTS[visual.effect]
	if effectClass then
		local effect = Instance.new(effectClass)
		if effect:IsA("Fire") then
			effect.Size = 2
		elseif effect:IsA("Smoke") then
			effect.Size = 0.5
			effect.RiseVelocity = 1
		end
		effect.Parent = part
	end

	part.Parent = character
end

return EquipVisuals
