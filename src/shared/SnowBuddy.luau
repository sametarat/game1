--!strict
-- The Snow Buddy grows (G18j): give it snowballs while it follows you and it levels up 1-5.
-- Each level makes it a little bigger and adds an accessory: scarf, mittens, top hat, broom; at
-- level 5 it dances now and then. Pure, tested with Lune: points, levels, size and the
-- accessory parts (relative to the pet's centre, for Client.Pets).

local SnowBuddy = {}

SnowBuddy.ID = "SnowBuddy"
SnowBuddy.LEVEL_POINTS = { 0, 3, 8, 16, 30 } -- points needed for levels 1..5 (kept forever)
SnowBuddy.MAX_LEVEL = #SnowBuddy.LEVEL_POINTS
SnowBuddy.DANCE_EVERY = 10 -- seconds between little dances at level 5
SnowBuddy.DANCE_SECONDS = 1.2

-- Shape height of the placeholder snowman (Shared.Shapes.Specials.SnowBuddy), studs.
local SHAPE_HEIGHT = 3.85

function SnowBuddy.levelFor(points: number): number
	local level = 1
	for i, need in SnowBuddy.LEVEL_POINTS do
		if points >= need then
			level = i
		end
	end
	return level
end

-- Points still needed for the next level, or nil at the top.
function SnowBuddy.toNext(points: number): number?
	local level = SnowBuddy.levelFor(points)
	local need = SnowBuddy.LEVEL_POINTS[level + 1]
	return if need then need - points else nil
end

-- Largest side of the snowman body (studs) at a level; accessories add a little on top.
function SnowBuddy.sizeFor(level: number): number
	return 3.2 + (math.clamp(level, 1, SnowBuddy.MAX_LEVEL) - 1) * 0.25
end

export type Part = {
	name: string,
	shape: string, -- "Ball" | "Block" | "Cylinder" (cylinders run along X)
	size: { number },
	pos: { number }, -- from the pet's centre, studs
	rot: { number }?, -- degrees
	color: { number },
}

local UP = { 0, 0, 90 }
local RED = { 255, 107, 107 }

-- Accessory parts for a level, sized for a body of `size` studs.
function SnowBuddy.accessories(level: number): { Part }
	local k = SnowBuddy.sizeFor(level) / SHAPE_HEIGHT
	local cy = SHAPE_HEIGHT / 2
	local list: { Part } = {}
	local function add(
		name: string,
		shape: string,
		size: { number },
		pos: { number },
		rot: { number }?,
		color: { number }
	)
		table.insert(list, {
			name = name,
			shape = shape,
			size = { size[1] * k, size[2] * k, size[3] * k },
			pos = { pos[1] * k, (pos[2] - cy) * k, pos[3] * k },
			rot = rot,
			color = color,
		})
	end
	if level >= 2 then
		add("Scarf", "Cylinder", { 0.25, 1.3, 1.3 }, { 0, 2.95, 0 }, UP, RED)
		add("ScarfEnd", "Block", { 0.3, 0.7, 0.12 }, { 0.3, 2.6, -0.62 }, { 0, 0, 10 }, RED)
	end
	if level >= 3 then
		add("Mitten", "Ball", { 0.4, 0.4, 0.4 }, { -0.82, 2.2, -0.15 }, nil, { 76, 141, 255 })
		add("Mitten", "Ball", { 0.4, 0.4, 0.4 }, { 0.82, 2.2, -0.15 }, nil, { 76, 141, 255 })
	end
	if level >= 4 then
		add("HatBrim", "Cylinder", { 0.1, 1.1, 1.1 }, { 0, 3.83, 0 }, UP, { 20, 11, 51 })
		add("HatTop", "Cylinder", { 0.65, 0.75, 0.75 }, { 0, 4.2, 0 }, UP, { 20, 11, 51 })
	end
	if level >= 5 then
		add("Broom", "Cylinder", { 2.6, 0.12, 0.12 }, { 1.05, 1.5, 0.1 }, { 0, 0, 75 }, { 150, 100, 60 })
		add("Bristles", "Block", { 0.55, 0.6, 0.3 }, { 1.4, 0.3, 0.1 }, { 0, 0, -15 }, { 220, 180, 100 })
	end
	return list
end

-- Height of the whole buddy (body and accessories) at a level, studs.
function SnowBuddy.totalHeight(level: number): number
	local k = SnowBuddy.sizeFor(level) / SHAPE_HEIGHT
	local top = SHAPE_HEIGHT * k
	for _, p in SnowBuddy.accessories(level) do
		top = math.max(top, p.pos[2] + SHAPE_HEIGHT / 2 * k + p.size[1] / 2)
	end
	return top
end

-- Extra spin (radians) of the level-5 dance at time `now`; 0 otherwise.
function SnowBuddy.danceYaw(level: number, now: number): number
	if level < SnowBuddy.MAX_LEVEL then
		return 0
	end
	local t = now % SnowBuddy.DANCE_EVERY
	if t >= SnowBuddy.DANCE_SECONDS then
		return 0
	end
	return t / SnowBuddy.DANCE_SECONDS * math.pi * 2
end

return SnowBuddy
