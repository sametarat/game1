--!strict
-- What an equipped pet looks like and where it sits (pure, tested with Lune). Client.Pets draws
-- every pet locally and moves it with Shared.PetMotion; Server.EquipVisuals only sets the
-- player's PetId attribute.

local PetVisual = {}

-- Where the pet floats relative to the character root (studs; x right, y up, -z forward):
-- at the character's front right, so the camera behind the player never hides it (G12d).
-- Its height comes from the floor below (PetMotion.HOVER), y only when there is no floor.
PetVisual.OFFSET = { 3.2, 1.0, -1.0 }
-- Size (largest side, studs): big enough to notice at a glance; Epic pets a bit bigger.
PetVisual.SIZE = 3.2
PetVisual.EPIC_MAX_SIZE = 4
PetVisual.FALLBACK_SIZE = 1.6 -- smallest backup look
-- Readability: a white outline on your own pet, a rarity ring, a name up to this far.
PetVisual.NAME_DISTANCE = 40
PetVisual.RING_COLORS = { Rare = { 70, 150, 255 }, Epic = { 180, 90, 255 } } :: { [string]: { number } }

-- The equipped pet's size from its rarity and the result's visual scale.
function PetVisual.sizeFor(rarity: string?, scale: number?): number
	if rarity == "Epic" then
		return math.clamp(PetVisual.SIZE * (scale or 1), PetVisual.SIZE, PetVisual.EPIC_MAX_SIZE)
	end
	return PetVisual.SIZE
end

function PetVisual.offsetLength(): number
	local o = PetVisual.OFFSET
	return math.sqrt(o[1] ^ 2 + o[2] ^ 2 + o[3] ^ 2)
end

-- Asset ids a mesh-based pet depends on (MeshId / TextureID values), without duplicates.
function PetVisual.contentIds(values: { string }): { string }
	local seen, out = {}, {}
	for _, v in values do
		if type(v) == "string" and v ~= "" and not seen[v] then
			seen[v] = true
			table.insert(out, v)
		end
	end
	table.sort(out)
	return out
end

-- The backup look is needed when any of the pet's content failed to load (status is the
-- Enum.AssetFetchStatus name) or nothing of the pet is visible.
function PetVisual.needsFallback(statuses: { [string]: string }, visibleParts: number): boolean
	if visibleParts <= 0 then
		return true
	end
	for _, status in statuses do
		if status ~= "Success" then
			return true
		end
	end
	return false
end

return PetVisual
