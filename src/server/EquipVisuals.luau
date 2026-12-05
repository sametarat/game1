--!strict
-- Visual for the equipped result next to the character: the Studio model if one exists, else
-- the placeholder made from the two ingredient shapes (Shared.Models). Pets float beside the
-- shoulder and follow the player; gear is welded in front. Sizes follow Models.SIZE (pet 2, gear 1.5 studs) and the
-- result's visual scale.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Models = require(ReplicatedStorage.Shared.Models)
local PetVisual = require(ReplicatedStorage.Shared.PetVisual)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)

local EquipVisuals = {}

local VISUAL_NAME = "EquippedVisual"
-- Where a pet floats relative to the character: beside the shoulder, a little behind.
local PET_OFFSET = Vector3.new(PetVisual.OFFSET[1], PetVisual.OFFSET[2], PetVisual.OFFSET[3])

-- [PetEquip] log: what was built, where, from what (Studio model or placeholder) and which
-- mesh/texture ids it needs; then, a few seconds later, whether it actually follows.
local function meshIds(model: Model): { string }
	local values = {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			table.insert(values, d.MeshId)
			table.insert(values, d.TextureID)
		elseif d:IsA("SpecialMesh") then
			table.insert(values, d.MeshId)
			table.insert(values, d.TextureId)
		end
	end
	return PetVisual.contentIds(values)
end

local function partCount(model: Model): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

local function followCheck(player: Player, model: Model, rootPart: BasePart, resultId: string)
	task.delay(PetVisual.CHECK_AFTER_SECONDS, function()
		if not model.Parent then
			print(
				string.format(
					"[PetEquip] %s %s follow check: model gone (unequipped or respawned)",
					"user " .. player.UserId,
					resultId
				)
			)
			return
		end
		local main = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
		if not main then
			return
		end
		local states = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(states, {
					anchored = d.Anchored,
					canCollide = d.CanCollide,
					massless = d.Massless,
					isMain = d == main,
				})
			end
		end
		local problems = PetVisual.physicsProblems(states)
		local distance = (main.Position - rootPart.Position).Magnitude
		local owner = "?"
		pcall(function()
			local o = main:GetNetworkOwner()
			owner = if o then "user " .. o.UserId else "server"
		end)
		print(
			string.format(
				"[PetEquip] %s %s follow check: distance %.1f studs -> %s; owner %s; physics %s",
				"user " .. player.UserId,
				resultId,
				distance,
				PetVisual.followVerdict(distance),
				owner,
				if #problems == 0 then "ok (no collide, massless, unanchored)" else table.concat(problems, "; ")
			)
		)
	end)
end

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
		-- Turned towards the player, so a standing pet looks at its owner.
		made.CFrame = CFrame.new(PET_OFFSET) * CFrame.Angles(0, math.rad(PetVisual.TURN_DEGREES), 0)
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
	align.Responsiveness = PetVisual.FOLLOW_RESPONSIVENESS
	align.MaxForce = 1e6
	align.Parent = main
	local turn = Instance.new("AlignOrientation")
	turn.Attachment0 = own
	turn.Attachment1 = target
	turn.Responsiveness = PetVisual.TURN_RESPONSIVENESS
	turn.MaxTorque = 1e6
	turn.Parent = main
	-- Rare/Epic: a soft rarity-coloured ring under the pet (everyone sees it; G8: no Neon).
	local info = Catalog.Results[resultId]
	local ring = info and PetVisual.RING_COLORS[info.rarity]
	if ring then
		local r = Instance.new("Part")
		r.Name = "RarityRing"
		r.Shape = Enum.PartType.Cylinder
		r.Size = Vector3.new(0.12, size * 0.8, size * 0.8)
		r.CFrame = CFrame.new(main.Position - Vector3.new(0, size / 2 + 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
		r.Color = Color3.fromRGB(ring[1], ring[2], ring[3])
		r.Material = Enum.Material.SmoothPlastic
		r.Transparency = 0.35
		r.Anchored = false
		r.CanCollide = false
		r.CanQuery = false
		r.CanTouch = false
		r.Massless = true
		r.CastShadow = false
		local w = Instance.new("WeldConstraint")
		w.Part0 = main
		w.Part1 = r
		w.Parent = r
		r.Parent = model
	end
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

-- Visual names per slot (the Follower one keeps its old name: PetFallback and tests use it).
EquipVisuals.NAMES = { Follower = VISUAL_NAME, Hand = "HandVisual" }

-- Builds (or removes, with "") the visual for one mix slot: "Follower" (pet) or "Hand" (gear).
function EquipVisuals.applySlot(player: Player, slot: string, resultId: string)
	local character = player.Character
	if not character then
		if resultId ~= "" then
			print(
				string.format(
					"[PetEquip] %s equip %s: no character yet (applied on spawn)",
					"user " .. player.UserId,
					resultId
				)
			)
		end
		return
	end
	local name = EquipVisuals.NAMES[slot]
	if not name then
		return
	end
	local old = character:FindFirstChild(name)
	if old then
		old:Destroy()
	end

	local info = Catalog.Results[resultId]
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if resultId == "" or not info or not rootPart then
		if resultId ~= "" then
			warn(
				string.format(
					"[PetEquip] %s equip %s skipped: %s",
					"user " .. player.UserId,
					resultId,
					if not info then "unknown result" else "no HumanoidRootPart"
				)
			)
		end
		return
	end

	local isPet = info.kind == "Pet"
	if (slot == "Follower") ~= isPet then
		return -- a result in the wrong slot (PlayerData.wear refuses this; never build it)
	end
	local size = if isPet
		then PetVisual.sizeFor(info.rarity, info.visual.scale)
		else Models.sizeFor(resultId) * math.clamp(info.visual.scale, 0.6, 1.6)
	if isPet then
		local model = follow(rootPart, resultId, size)
		local source = if Models.get(resultId) then "Studio model" else "placeholder"
		if model then
			model.Name = VISUAL_NAME
			model:SetAttribute("PetId", resultId)
			model:SetAttribute("PetSource", source)
			model.Parent = character
			setOwner(player, model)
			local ids = meshIds(model)
			print(
				string.format(
					"[PetEquip] %s equipped %s: model created (%s), parent %s, at %s, %d parts, meshes: %s",
					"user " .. player.UserId,
					resultId,
					source,
					model.Parent and model.Parent:GetFullName() or "nil",
					tostring(model:GetPivot().Position),
					partCount(model),
					if #ids == 0 then "none" else table.concat(ids, ", ")
				)
			)
			followCheck(player, model, rootPart, resultId)
		else
			warn(
				string.format(
					"[PetEquip] %s equipped %s: NO model could be made (%s)",
					"user " .. player.UserId,
					resultId,
					source
				)
			)
		end
		return
	end
	local model = Models.attach(resultId, rootPart, CFrame.new(1.2, -0.3, -1.2), size, character)
	if model then
		model.Name = EquipVisuals.NAMES.Hand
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
