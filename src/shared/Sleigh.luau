--!strict
-- Reindeer and the flying sleigh (G18k, Winter Mix). Pure numbers and part recipes, tested with
-- Lune: Server.SleighService builds and flies it, Client.SleighView animates the reindeer and
-- shows the boarding prompt.
--
-- The sleigh runs a fixed cycle: FLY (a loop high over the island, nobody aboard), BOARD (it
-- waits at the Sleigh Stop, up to SEATS players get on), TOUR (a scenic flight over every zone,
-- locked ones too, then back to the stop where everyone gets off).

local MapLayout = if script then require(script.Parent.MapLayout) else require("./MapLayout")

local Sleigh = {}

Sleigh.FLY_SECONDS = 70
Sleigh.BOARD_SECONDS = 20
Sleigh.TOUR_SECONDS = 40
Sleigh.CYCLE = Sleigh.FLY_SECONDS + Sleigh.BOARD_SECONDS + Sleigh.TOUR_SECONDS
Sleigh.START_AT = 55 -- the first landing comes 15 s after the event starts
Sleigh.SEATS = 4
Sleigh.BOARD_RANGE = 14 -- studs from the sleigh to get on
Sleigh.FAR_DETAIL = 150 -- phones hide the small parts beyond this camera distance

-- The Sleigh Stop: on the grass between Slime Lab and the Toy Market, outside the plaza. The
-- sleigh stands along the plaza's curve (FORWARD), so it lands and takes off over open grass.
Sleigh.STOP = { -30, 22.5 }
Sleigh.FORWARD = { 0.6, 0.8 }
Sleigh.EXIT = { -26, 19.5 } -- where riders are put when they get off (plaza side)
Sleigh.SIGN = { -29.2, 16.9 }

-- Three chubby reindeer by the Christmas tree, facing the plaza.
Sleigh.REINDEER = {
	{ x = 21, z = -11, scarf = { 255, 107, 107 } }, -- Kar Dede's old spot (he moved to 21, -30)
	{ x = 16, z = -19, scarf = { 90, 170, 255 } },
	{ x = 34, z = -37, scarf = { 120, 210, 120 } },
}

export type Point = { x: number, y: number, z: number }
export type Phase = "fly" | "board" | "tour"

local function at(along: number, y: number): Point
	return {
		x = Sleigh.STOP[1] + Sleigh.FORWARD[1] * along,
		y = y,
		z = Sleigh.STOP[2] + Sleigh.FORWARD[2] * along,
	}
end

local function p(x: number, y: number, z: number): Point
	return { x = x, y = y, z = z }
end

local function circle(angleDeg: number, radius: number, y: number): Point
	local a = math.rad(angleDeg)
	return p(radius * math.cos(a), y, radius * math.sin(a))
end

local takeoff = { at(0, 0), at(8, 1.5), at(18, 8), at(30, 26) } -- over the Toy Market edge
-- High over the Slime Lab wall (22 studs) on the way in (map review G18h).
local landing = { at(-30, 30), at(-15, 12), at(-6, 1.5), at(0, 0) }

local function route(middle: { Point }): { Point }
	local list = table.clone(takeoff)
	for _, point in middle do
		table.insert(list, point)
	end
	for _, point in landing do
		table.insert(list, point)
	end
	return list
end

-- FLY: one wide loop over the sea edge of the island (clockwise seen from above).
Sleigh.FLY_ROUTE = route({
	circle(90, 105, 55),
	circle(45, 105, 60),
	circle(0, 105, 60),
	circle(-45, 105, 60),
	circle(-90, 105, 60),
	circle(-135, 105, 55),
	circle(-165, 90, 40),
})

-- TOUR: over every zone centre (locked ones too: something to look forward to).
local function overZone(id: string, y: number): Point
	for i, zone in MapLayout.Zones do
		if zone.id == id then
			local x, z = MapLayout.getZoneCenter(i)
			return p(x, y, z)
		end
	end
	error("no zone " .. id)
end
Sleigh.TOUR_ROUTE = route({
	overZone("ToyMarket", 40),
	circle(45, 80, 45),
	overZone("Ocean", 40),
	circle(-45, 80, 45),
	overZone("Volcano", 48),
	circle(-135, 80, 45),
	overZone("SlimeLab", 40),
})

-- Lengths along a route (chords), so every stretch flies at about the same speed.
local function lengths(points: { Point }): ({ number }, number)
	local cum = { 0 }
	local total = 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		total += math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 + (b.z - a.z) ^ 2)
		cum[i] = total
	end
	return cum, total
end
local cache: { [{ Point }]: { cum: { number }, total: number } } = {}

-- Smooth point at fraction `u` (0-1) of a route (Catmull-Rom through the points).
function Sleigh.sample(points: { Point }, u: number): Point
	local info = cache[points]
	if not info then
		local cum, total = lengths(points)
		info = { cum = cum, total = total }
		cache[points] = info
	end
	local d = math.clamp(u, 0, 1) * info.total
	local i = 1
	while i < #points - 1 and info.cum[i + 1] < d do
		i += 1
	end
	local segment = info.cum[i + 1] - info.cum[i]
	local t = if segment > 0 then (d - info.cum[i]) / segment else 0
	local p0, p1, p2 = points[math.max(i - 1, 1)], points[i], points[i + 1]
	local p3 = points[math.min(i + 2, #points)]
	local t2, t3 = t * t, t * t * t
	local function f(a: number, b: number, c: number, e: number): number
		return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t2 + (3 * b - a - 3 * c + e) * t3)
	end
	return p(f(p0.x, p1.x, p2.x, p3.x), f(p0.y, p1.y, p2.y, p3.y), f(p0.z, p1.z, p2.z, p3.z))
end

-- Where in the cycle `t` seconds (since the event started) is: phase, seconds into it, and the
-- cycle number (a new number for every tour).
function Sleigh.phase(t: number): (Phase, number, number)
	local shifted = t + Sleigh.START_AT
	local cycle = math.floor(shifted / Sleigh.CYCLE) + 1
	local c = shifted % Sleigh.CYCLE
	if c < Sleigh.FLY_SECONDS then
		return "fly", c, cycle
	elseif c < Sleigh.FLY_SECONDS + Sleigh.BOARD_SECONDS then
		return "board", c - Sleigh.FLY_SECONDS, cycle
	end
	return "tour", c - Sleigh.FLY_SECONDS - Sleigh.BOARD_SECONDS, cycle
end

-- Seconds until the next boarding starts (after the current one, while boarding).
function Sleigh.untilNextBoard(t: number): number
	local phase, into = Sleigh.phase(t)
	if phase == "fly" then
		return Sleigh.FLY_SECONDS - into
	elseif phase == "board" then
		return Sleigh.CYCLE - into
	end
	return Sleigh.TOUR_SECONDS - into + Sleigh.FLY_SECONDS
end

-- The sleigh's position (y above the stop's ground) at time `t`.
function Sleigh.position(t: number): Point
	local phase, into = Sleigh.phase(t)
	if phase == "fly" then
		return Sleigh.sample(Sleigh.FLY_ROUTE, into / Sleigh.FLY_SECONDS)
	elseif phase == "tour" then
		return Sleigh.sample(Sleigh.TOUR_ROUTE, into / Sleigh.TOUR_SECONDS)
	end
	return at(0, 0)
end

-- The sleigh's heading (yaw, radians, Roblox CFrame.Angles(0, yaw, 0)) and a gentle pitch.
function Sleigh.pose(t: number): (Point, number, number)
	local here = Sleigh.position(t)
	local phase = Sleigh.phase(t)
	local ahead = Sleigh.position(t + 0.3)
	local dx, dy, dz = ahead.x - here.x, ahead.y - here.y, ahead.z - here.z
	local flat = math.sqrt(dx * dx + dz * dz)
	if phase == "board" or flat < 0.05 then
		dx, dz, dy, flat = Sleigh.FORWARD[1], Sleigh.FORWARD[2], 0, 1
	end
	local yaw = math.atan2(-dx, -dz)
	local pitch = math.clamp(math.atan2(dy, flat), -0.25, 0.25)
	return here, yaw, pitch
end

-- Can a player get on now? nil, or a notice code.
function Sleigh.boardProblem(phase: Phase, riders: number, alreadyRiding: boolean): string?
	if alreadyRiding then
		return "SleighRiding"
	elseif phase ~= "board" then
		return "SleighNotHere"
	elseif riders >= Sleigh.SEATS then
		return "SleighFull"
	end
	return nil
end

------------------------------------------------------------------ part recipes
-- Parts in model space (ground at y 0, facing -Z). `group`: "body" welds to the root,
-- "head" moves with the head (nod), "earL"/"earR" wiggle; `detail`: hidden far away on phones.
export type PartSpec = {
	name: string,
	shape: "Block" | "Ball" | "Cylinder",
	size: { number },
	pos: { number },
	color: { number },
	group: string?,
	detail: boolean?,
	seat: boolean?,
}

local BROWN = { 150, 100, 62 }
local CREAM = { 240, 225, 200 }
local ANTLER = { 225, 200, 160 }
local WHITE = { 250, 250, 255 }
local DARK = { 30, 30, 40 }
local NOSE = { 95, 60, 40 } -- a soft brown nose: our own reindeer, not a red-nosed one

function Sleigh.reindeerParts(scarf: { number }): { PartSpec }
	local list: { PartSpec } = {
		{ name = "Body", shape = "Ball", size = { 2.6 }, pos = { 0, 2.3, -0.2 }, color = BROWN },
		{ name = "Rump", shape = "Ball", size = { 2.4 }, pos = { 0, 2.2, 1.0 }, color = BROWN },
		{ name = "Belly", shape = "Ball", size = { 1.7 }, pos = { 0, 1.9, -0.9 }, color = CREAM },
		{ name = "Tail", shape = "Ball", size = { 0.6 }, pos = { 0, 2.8, 2.2 }, color = WHITE, detail = true },
		{ name = "Scarf", shape = "Cylinder", size = { 0.5, 1.8, 1.8 }, pos = { 0, 3.15, -1.15 }, color = scarf },
		{ name = "ScarfEnd", shape = "Block", size = { 0.5, 1.1, 0.2 }, pos = { 0.55, 2.6, -1.95 }, color = scarf },
		{ name = "Head", shape = "Ball", size = { 1.7 }, pos = { 0, 3.9, -1.6 }, color = BROWN, group = "head" },
		{ name = "Snout", shape = "Ball", size = { 1.0 }, pos = { 0, 3.6, -2.35 }, color = CREAM, group = "head" },
		{ name = "Nose", shape = "Ball", size = { 0.45 }, pos = { 0, 3.8, -2.8 }, color = NOSE, group = "head" },
		{ name = "EyeL", shape = "Ball", size = { 0.6 }, pos = { -0.42, 4.15, -2.25 }, color = WHITE, group = "head" },
		{ name = "EyeR", shape = "Ball", size = { 0.6 }, pos = { 0.42, 4.15, -2.25 }, color = WHITE, group = "head" },
		{
			name = "PupilL",
			shape = "Ball",
			size = { 0.34 },
			pos = { -0.44, 4.17, -2.48 },
			color = DARK,
			group = "head",
		},
		{ name = "PupilR", shape = "Ball", size = { 0.34 }, pos = { 0.44, 4.17, -2.48 }, color = DARK, group = "head" },
		{
			name = "EarL",
			shape = "Block",
			size = { 0.8, 0.3, 0.4 },
			pos = { -1.0, 4.3, -1.4 },
			color = BROWN,
			group = "earL",
		},
		{
			name = "EarR",
			shape = "Block",
			size = { 0.8, 0.3, 0.4 },
			pos = { 1.0, 4.3, -1.4 },
			color = BROWN,
			group = "earR",
		},
		{
			name = "AntlerL",
			shape = "Block",
			size = { 0.22, 1.0, 0.22 },
			pos = { -0.45, 5.0, -1.4 },
			color = ANTLER,
			group = "head",
		},
		{
			name = "AntlerR",
			shape = "Block",
			size = { 0.22, 1.0, 0.22 },
			pos = { 0.45, 5.0, -1.4 },
			color = ANTLER,
			group = "head",
		},
		{
			name = "BranchL",
			shape = "Block",
			size = { 0.7, 0.22, 0.22 },
			pos = { -0.7, 5.25, -1.4 },
			color = ANTLER,
			group = "head",
			detail = true,
		},
		{
			name = "BranchR",
			shape = "Block",
			size = { 0.7, 0.22, 0.22 },
			pos = { 0.7, 5.25, -1.4 },
			color = ANTLER,
			group = "head",
			detail = true,
		},
	}
	for i, leg in { { -0.6, -0.8 }, { 0.6, -0.8 }, { -0.6, 1.1 }, { 0.6, 1.1 } } do
		table.insert(list, {
			name = "Leg" .. i,
			shape = "Block",
			size = { 0.5, 1.4, 0.5 },
			pos = { leg[1], 0.7, leg[2] },
			color = BROWN,
		})
	end
	return list
end

local RED = { 210, 50, 60 }
local GOLD = { 240, 190, 70 }
local VELVET = { 130, 35, 50 }
local CARROT = { 255, 140, 40 }

-- The sleigh with its small snowman driver and two simple reindeer in front. Root: "Base".
function Sleigh.sleighParts(): { PartSpec }
	local list: { PartSpec } = {
		{ name = "Base", shape = "Block", size = { 4, 0.6, 6 }, pos = { 0, 1.2, 0 }, color = RED },
		{ name = "RunnerL", shape = "Block", size = { 0.3, 0.3, 7 }, pos = { -1.8, 0.3, 0 }, color = GOLD },
		{ name = "RunnerR", shape = "Block", size = { 0.3, 0.3, 7 }, pos = { 1.8, 0.3, 0 }, color = GOLD },
		{
			name = "CurlL",
			shape = "Block",
			size = { 0.3, 1.2, 0.3 },
			pos = { -1.8, 0.9, -3.4 },
			color = GOLD,
			detail = true,
		},
		{
			name = "CurlR",
			shape = "Block",
			size = { 0.3, 1.2, 0.3 },
			pos = { 1.8, 0.9, -3.4 },
			color = GOLD,
			detail = true,
		},
		{ name = "SideL", shape = "Block", size = { 0.3, 1.4, 6 }, pos = { -2, 2.1, 0 }, color = RED },
		{ name = "SideR", shape = "Block", size = { 0.3, 1.4, 6 }, pos = { 2, 2.1, 0 }, color = RED },
		{ name = "Back", shape = "Block", size = { 4.3, 2.6, 0.4 }, pos = { 0, 2.6, 3 }, color = RED },
		{ name = "Front", shape = "Block", size = { 4.3, 1.4, 0.4 }, pos = { 0, 2.1, -3 }, color = RED },
		{ name = "Trim", shape = "Block", size = { 4.5, 0.3, 0.5 }, pos = { 0, 3.95, 3 }, color = GOLD, detail = true },
		{ name = "DriverBody", shape = "Ball", size = { 1.4 }, pos = { 0, 2.2, -2.2 }, color = WHITE },
		{ name = "DriverHead", shape = "Ball", size = { 1.0 }, pos = { 0, 3.25, -2.2 }, color = WHITE },
		{ name = "DriverHat", shape = "Cylinder", size = { 0.7, 0.9, 0.9 }, pos = { 0, 3.9, -2.2 }, color = DARK },
		{
			name = "DriverNose",
			shape = "Ball",
			size = { 0.25 },
			pos = { 0, 3.25, -2.75 },
			color = CARROT,
			detail = true,
		},
		{
			name = "Harness",
			shape = "Block",
			size = { 3.2, 0.25, 0.25 },
			pos = { 0, 2.4, -4.9 },
			color = GOLD,
			detail = true,
		},
	}
	for i, seat in { { -0.9, -0.3 }, { 0.9, -0.3 }, { -0.9, 1.7 }, { 0.9, 1.7 } } do
		table.insert(list, {
			name = "Seat" .. i,
			shape = "Block",
			size = { 1.6, 0.4, 1.5 },
			pos = { seat[1], 1.7, seat[2] },
			color = VELVET,
			seat = true,
		})
	end
	for _, side in { -1.1, 1.1 } do
		local s = if side < 0 then "L" else "R"
		table.insert(
			list,
			{ name = "DeerBody" .. s, shape = "Ball", size = { 1.8 }, pos = { side, 2.2, -6 }, color = BROWN }
		)
		table.insert(
			list,
			{ name = "DeerHead" .. s, shape = "Ball", size = { 1.2 }, pos = { side, 3.2, -7 }, color = BROWN }
		)
		table.insert(list, {
			name = "DeerLegs" .. s,
			shape = "Block",
			size = { 1.0, 1.4, 1.2 },
			pos = { side, 0.9, -6 },
			color = BROWN,
			detail = true,
		})
		table.insert(list, {
			name = "DeerAntler" .. s,
			shape = "Block",
			size = { 0.9, 0.8, 0.2 },
			pos = { side, 4.0, -7 },
			color = ANTLER,
			detail = true,
		})
	end
	return list
end

return Sleigh
