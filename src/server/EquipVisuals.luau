--!strict
-- Visual for the equipped result next to the character: the Studio model if one exists, else
-- the placeholder made from the two ingredient shapes (Shared.Models). Pets float beside the
-- shoulder and follow the player; gear is welded in front. Sizes follow Models.SIZE (pet 2, gear 1.5 studs) and the
-- result's visual scale.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Models = require(ReplicatedStorage.Shared.Models)

local EquipVisuals = {}

local VISUAL_NAME = "EquippedVisual"
-- Where a pet floats relative to the character: beside the shoulder, a little behind.
local PET_OFFSET = Vector3.new(2.6, 1.6, 1.6)

-- A pet that follows: its parts are welded to one main part, which glides to a point beside
-- the character (AlignPosition / AlignOrientation), so it trails a little when the player
-- runs or turns instead of being glued on. Physics only, no script loop.
local function follow(rootPart: BasePart, resultId: string, size: number): Model?
	local start = rootPart.CFrame * CFrame.new(PET_OFFSET)
	local model = Models.spawnAt(resultId, start, size, rootPart.Parent :: Instance)
	if not model then
		return nil
	end
	model.Parent = nil
	local main = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not main then
		model:Destroy()
		return nil
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = d ~= main
			if d ~= main then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = main
				weld.Part1 = d
				weld.Parent = d
			end
		end
	end
	local target = rootPart:FindFirstChild("PetTarget") :: Attachment?
	if not target then
		local made = Instance.new("Attachment")
		made.Name = "PetTarget"
		made.Position = PET_OFFSET
		made.Parent = rootPart
		target = made
	end
	local own = Instance.new("Attachment")
	own.Name = "PetAttachment"
	own.WorldCFrame = CFrame.new(model:GetBoundingBox().Position) * start.Rotation
	own.Parent = main
	local align = Instance.new("AlignPosition")
	align.Attachment0 = own
	align.Attachment1 = target
	align.Responsiveness = 18
	align.MaxForce = 1e6
	align.Parent = main
	local turn = Instance.new("AlignOrientation")
	turn.Attachment0 = own
	turn.Attachment1 = target
	turn.Responsiveness = 12
	turn.MaxTorque = 1e6
	turn.Parent = main
	return model
end

-- The player's own client simulates their pet, so it moves as smoothly as their character.
local function setOwner(player: Player, model: Model)
	local main = model:FindFirstChildWhichIsA("BasePart", true)
	if main then
		pcall(function()
			main:SetNetworkOwner(player)
		end)
	end
end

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
	local size = Models.sizeFor(resultId) * math.clamp(info.visual.scale, 0.6, 1.6)
	if isPet then
		local model = follow(rootPart, resultId, size)
		if model then
			model.Name = VISUAL_NAME
			model.Parent = character
			setOwner(player, model)
		end
		return
	end
	local model = Models.attach(resultId, rootPart, CFrame.new(1.2, -0.3, -1.2), size, character)
	if model then
		model.Name = VISUAL_NAME
	end
end

return EquipVisuals
