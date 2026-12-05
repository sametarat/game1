--!strict
-- Visual for the equipped result, welded next to the character: the Studio model if one exists,
-- else the placeholder made from the two ingredient shapes (Shared.Models). Pets float beside the
-- shoulder, gear is held in front. Sizes follow Models.SIZE (pet 2, gear 1.5 studs) and the
-- result's visual scale.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Models = require(ReplicatedStorage.Shared.Models)

local EquipVisuals = {}

local VISUAL_NAME = "EquippedVisual"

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

	local isPet = info.kind == "Pet"
	local offset = if isPet then CFrame.new(2.5, 1.5, 0.5) else CFrame.new(1.2, -0.3, -1.2)
	local size = Models.sizeFor(resultId) * math.clamp(info.visual.scale, 0.6, 1.6)
	local model = Models.attach(resultId, rootPart, offset, size, character)
	if model then
		model.Name = VISUAL_NAME
	end
end

return EquipVisuals
