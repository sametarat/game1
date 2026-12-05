--!strict
-- Checks for the equipped pet's visual (docs/RAPOR.md, "Pet gelmiyor"). Pure, tested with Lune:
-- Server.EquipVisuals logs with them ([PetEquip]) and Client.PetFallback uses them to decide
-- when a pet needs the simple backup look (coloured ball + name tag).

local PetVisual = {}

-- Where the pet floats relative to the character root (studs; x right, y up, -z forward):
-- at the character's front right, a little below the shoulder, so the camera behind the player
-- never hides it behind the body (G12d).
PetVisual.OFFSET = { 3.2, 1.0, -1.0 }
-- Size (largest side, studs): big enough to notice at a glance; Epic pets a bit bigger.
PetVisual.SIZE = 3.2
PetVisual.EPIC_MAX_SIZE = 4
-- Motion: a slow bob, a lagging follow, and a slow turn towards the player when standing.
PetVisual.BOB = { height = 0.4, seconds = 1.5 }
PetVisual.FOLLOW_RESPONSIVENESS = 10 -- lower = more lag behind the player
PetVisual.TURN_RESPONSIVENESS = 5
PetVisual.TURN_DEGREES = 40 -- faces this far from "forward" towards the player
-- Readability: a white outline (own pet always, others only nearby), a rarity ring, a name.
PetVisual.OUTLINE_DISTANCE = 30
PetVisual.NAME_DISTANCE = 40
PetVisual.RING_COLORS = { Rare = { 70, 150, 255 }, Epic = { 180, 90, 255 } } :: { [string]: { number } }
-- Follow verdict bands, on the distance between pet and character root.
PetVisual.FOLLOW_SLACK = 4 -- up to OFFSET length + this: following
PetVisual.LOST_DISTANCE = 15 -- beyond this: lost (left behind, flung, or fell)
PetVisual.FALLBACK_SIZE = 1.6 -- studs, the backup ball
PetVisual.CHECK_AFTER_SECONDS = 3 -- the server's follow check runs this long after equipping

-- The equipped pet's size from its rarity and the result's visual scale.
function PetVisual.sizeFor(rarity: string?, scale: number?): number
	if rarity == "Epic" then
		return math.clamp(PetVisual.SIZE * (scale or 1), PetVisual.SIZE, PetVisual.EPIC_MAX_SIZE)
	end
	return PetVisual.SIZE
end

-- Outline on someone's pet: always for your own, otherwise only up close.
function PetVisual.showOutline(isOwn: boolean, distance: number): boolean
	return isOwn or distance <= PetVisual.OUTLINE_DISTANCE
end

function PetVisual.offsetLength(): number
	local o = PetVisual.OFFSET
	return math.sqrt(o[1] ^ 2 + o[2] ^ 2 + o[3] ^ 2)
end

-- "following", "lagging" or "lost".
function PetVisual.followVerdict(distance: number): string
	if distance <= PetVisual.offsetLength() + PetVisual.FOLLOW_SLACK then
		return "following"
	elseif distance <= PetVisual.LOST_DISTANCE then
		return "lagging"
	end
	return "lost"
end

export type PartState = {
	anchored: boolean,
	canCollide: boolean,
	massless: boolean,
	isMain: boolean,
}

-- Problems that would make the pet push or fling its player, or not move at all; empty = fine.
function PetVisual.physicsProblems(parts: { PartState }): { string }
	local problems = {}
	for i, p in parts do
		if p.anchored then
			table.insert(problems, "part " .. i .. " anchored (cannot follow)")
		end
		if p.canCollide then
			table.insert(problems, "part " .. i .. " CanCollide (pushes the player)")
		end
		if not p.isMain and not p.massless then
			table.insert(problems, "part " .. i .. " has mass (drags the pet)")
		end
	end
	return problems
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
