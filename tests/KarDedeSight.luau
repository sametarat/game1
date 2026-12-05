-- Sight-line geometry for Kar Dede's spot (map review G18h, user decision "C", 2026-12-05).
-- Kar Dede is modelled as spheres (three snowballs, hat, stick arms) at every height he grows
-- through (Shared.KarDedeGrowth.SCALES). A view ray is blocked when it passes within a sphere
-- (plus MARGIN). Used by tests/winterlook.spec.luau; not a test file itself.

local CommunityTree = require("../src/shared/CommunityTree")
local KarDedeGrowth = require("../src/shared/KarDedeGrowth")
local MapLayout = require("../src/shared/MapLayout")
local ZoneGates = require("../src/shared/ZoneGates")

local Sight = {}

Sight.MARGIN = 0.5
Sight.MAX_FROM_PLAZA = 15 -- Kar Dede's centre at most this far outside the plaza edge
local EYE = MapLayout.PLAZA_HEIGHT + 4.5 -- a child's eye on the plaza
local GROUND = MapLayout.ZONE_FLOOR_TOP -- he stands on the grass outside the plaza

-- Where people watching the billboard (and walking to the gift box) stand, and the cauldron's front.
Sight.WATCHERS = { vector.create(0, EYE, -15), vector.create(10.6, EYE, -10.6) }
Sight.CAULDRON = vector.create(0, EYE, 6)

-- Model-space spheres { right, up, radius } of the 25-stud Kar Dede (Server.KarDede).
local SPHERES = {
	{ 0, 4.5, 4.5 },
	{ 0, 11.2, 3.5 },
	{ 0, 16.6, 2.7 },
	{ 0, 20.5, 2.0 }, -- hat
}
for i = 0, 4 do
	local t = i / 4
	table.insert(SPHERES, { -8.3 + 5.4 * t, 11.1 + 2.6 * t, 0.4 }) -- left arm
	table.insert(SPHERES, { 3.2 + 4.6 * t, 12 + 3.9 * t, 0.4 }) -- waving arm
end

local function spheres(x: number, z: number, scale: number): { { any } }
	local len = math.sqrt(x * x + z * z)
	local lookX, lookZ = -x / len, -z / len -- he faces the plaza centre
	local right = vector.create(-lookZ, 0, lookX)
	local out = {}
	for _, s in SPHERES do
		local centre = vector.create(x, GROUND, z) + right * (s[1] * scale) + vector.create(0, s[2] * scale, 0)
		table.insert(out, { centre, s[3] * scale })
	end
	return out
end

local function segmentDistance(q: vector, a: vector, b: vector): number
	local ab = b - a
	local t = math.clamp(vector.dot(q - a, ab) / vector.dot(ab, ab), 0, 1)
	return vector.magnitude(q - (a + ab * t))
end

-- Is the ray eye -> target blocked by Kar Dede at (x, z) at any of his heights?
function Sight.blocked(x: number, z: number, eye: vector, target: vector): boolean
	for _, scale in KarDedeGrowth.SCALES do
		for _, s in spheres(x, z, scale) do
			if segmentDistance(s[1], eye, target) < s[2] + Sight.MARGIN then
				return true
			end
		end
	end
	return false
end

-- Points of the Ocean gate: both posts, the middle, from the ground to the sign above.
function Sight.oceanGate(): { vector }
	local index = 0
	for i, zone in MapLayout.Zones do
		if zone.id == "Ocean" then
			index = i
		end
	end
	local cx, cz = MapLayout.getZoneCenter(index)
	local len = math.sqrt(cx * cx + cz * cz)
	local dx, dz = cx / len, cz / len
	local gx, gz = cx - dx * ZoneGates.RADIUS, cz - dz * ZoneGates.RADIUS
	local points = {}
	for _, side in { -ZoneGates.GATE_WIDTH / 2, 0, ZoneGates.GATE_WIDTH / 2 } do
		for _, y in { GROUND + 0.5, GROUND + 4.5, GROUND + ZoneGates.POST_HEIGHT, GROUND + ZoneGates.POST_HEIGHT + 3 } do
			table.insert(points, vector.create(gx - dz * side, y, gz + dx * side))
		end
	end
	return points
end

-- Points of the tree's lower tiers (the stage lights and ornaments), seen from `eye`.
function Sight.lowerTree(eye: vector): { vector }
	local tx, tz = CommunityTree.footprint()
	local toEye = vector.create(eye.x - tx, 0, eye.z - tz)
	toEye = toEye / vector.magnitude(toEye)
	local side = vector.create(-toEye.z, 0, toEye.x)
	local points = {}
	for i = 1, 3 do
		local tier = CommunityTree.TIERS[i]
		for _, y in { tier.y + 1, tier.y + CommunityTree.TIER_HEIGHT - 1 } do
			for _, f in { -0.8, 0, 0.8 } do
				-- On the tree's surface facing the viewer, across its width.
				local r = tier.radius
				table.insert(points, vector.create(tx, y, tz) + side * (f * r) + toEye * (r * math.sqrt(1 - f * f)))
			end
		end
	end
	return points
end

-- The three conditions; returns a list of what fails (empty = all good).
function Sight.problems(x: number, z: number): { string }
	local list = {}
	for _, eye in Sight.WATCHERS do
		for _, p in Sight.oceanGate() do
			if Sight.blocked(x, z, eye, p) then
				table.insert(list, "Ocean gate hidden from the billboard watchers")
				break
			end
		end
	end
	for _, p in Sight.lowerTree(Sight.CAULDRON) do
		if Sight.blocked(x, z, Sight.CAULDRON, p) then
			table.insert(list, "lower tree hidden from the cauldron")
			break
		end
	end
	if math.sqrt(x * x + z * z) - MapLayout.PLAZA_RADIUS > Sight.MAX_FROM_PLAZA then
		table.insert(list, "too far from the plaza")
	end
	return list
end

return Sight
