--!strict
-- What a player wears, made visible. Pets (the Follower slot) are only data here: the player's
-- "PetId" attribute ("" = none); every client draws and moves all pets itself (Client.Pets,
-- G14), so there is no server pet model, physics or network ownership. Gear (the Hand slot)
-- is welded to the character; boutique items come from Shared.Cosmetics.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Models = require(ReplicatedStorage.Shared.Models)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)

local EquipVisuals = {}

local OLD_PET_NAME = "EquippedVisual" -- server pet model before G14 (removed if still there)

-- The pet a player wears, for every client: "" = none. Also works before the character exists.
function EquipVisuals.setPet(player: Player, resultId: string)
	local info = Catalog.Results[resultId]
	local id = if info and info.kind == "Pet" then resultId else ""
	if player:GetAttribute("PetId") ~= id then
		player:SetAttribute("PetId", id)
		print(
			string.format(
				"[PetEquip] %s pet %s (drawn by each client)",
				"user " .. player.UserId,
				if id == "" then "none" else id
			)
		)
	end
	local character = player.Character
	local old = character and character:FindFirstChild(OLD_PET_NAME)
	if old then
		old:Destroy()
	end
end

EquipVisuals.HAND_NAME = "HandVisual"

-- Builds (or removes, with "") the visual for one mix slot: "Follower" (pet) or "Hand" (gear).
function EquipVisuals.applySlot(player: Player, slot: string, resultId: string)
	if slot == "Follower" then
		EquipVisuals.setPet(player, resultId)
		return
	end
	if slot ~= "Hand" then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	local old = character:FindFirstChild(EquipVisuals.HAND_NAME)
	if old then
		old:Destroy()
	end
	local info = Catalog.Results[resultId]
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if resultId == "" or not info or info.kind == "Pet" or not rootPart then
		return -- nothing worn, or a result in the wrong slot (PlayerData.wear refuses this)
	end
	local size = Models.sizeFor(resultId) * math.clamp(info.visual.scale, 0.6, 1.6)
	local model = Models.attach(resultId, rootPart, CFrame.new(1.2, -0.3, -1.2), size, character)
	if model then
		model.Name = EquipVisuals.HAND_NAME
	end
end

-- One result in its own slot (pets follow, gear is held). Used by the engine test.
function EquipVisuals.apply(player: Player, resultId: string)
	local info = Catalog.Results[resultId]
	EquipVisuals.applySlot(player, if info and info.kind == "Pet" then "Follower" else "Hand", resultId)
end

-- Everything the player wears: the pet, the gear and the boutique items (Shared.Cosmetics).
function EquipVisuals.applyWearing(player: Player, wearing: { [string]: string })
	EquipVisuals.applySlot(player, "Follower", wearing.Follower or "")
	EquipVisuals.applySlot(player, "Hand", wearing.Hand or "")
	local character = player.Character
	if character then
		Cosmetics.apply(character, wearing)
	end
end

return EquipVisuals
