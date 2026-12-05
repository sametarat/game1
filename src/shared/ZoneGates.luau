--!strict
-- Where the zone lock fences stand (G16). Pure, tested with Lune; the client builds them for the
-- zones that are locked FOR THAT PLAYER (Client.ZoneGatesView) and the engine test builds them
-- on the server to prove nobody gets past. The server never trusts the fence: it refuses
-- pickups, shop buys and eggs in a locked zone (PlayerData, GameService).
--
-- Each locked zone gets a closed ring: SEGMENTS wall pieces around the zone centre, a low wooden
-- fence for the look and a tall shimmering ForceField wall that cannot be jumped. The piece
-- facing the plaza is the gate, right on the path, with a sign ("🔒 6 discoveries", "2/6").

local MapLayout = if script then require(script.Parent.MapLayout) else require("./MapLayout")

local ZoneGates = {}

ZoneGates.RADIUS = MapLayout.ZONE_RADIUS + 3 -- outside the zone floor, everything of the zone inside
ZoneGates.SEGMENTS = 16
ZoneGates.OVERLAP = 1.5 -- studs each piece is longer than its share, so corners never leave a gap
ZoneGates.WALL_HEIGHT = 22 -- well over a jump (7.2), even with players standing on each other
ZoneGates.WALL_THICKNESS = 1.2
ZoneGates.FENCE_HEIGHT = 3.5
ZoneGates.GATE_WIDTH = MapLayout.PATH_WIDTH + 2
ZoneGates.POST_HEIGHT = 9
ZoneGates.SIGN_SIZE = { 12, 7 } -- width, height, above the gate (three lines since G16b)
ZoneGates.SIGN_PIXELS_PER_STUD = 40
ZoneGates.SIGN_MIN_LETTER = 1.5 -- studs: readable on a phone from the plaza edge
ZoneGates.JUMP_HEIGHT = 7.2 -- default Humanoid JumpHeight
ZoneGates.CLIMB_CLEARANCE = 6 -- no tall decor this close outside the wall (it could be a step)
ZoneGates.NEAR = 4 -- a player this close outside the wall is told why it is closed

export type Piece = {
	index: number,
	x: number,
	z: number,
	yaw: number, -- radians around Y; the piece's length runs along its local X axis
	length: number,
	isGate: boolean,
}

-- Angle (world, atan2(z, x)) from the zone centre towards the plaza: the gate sits there.
function ZoneGates.gateAngle(zoneIndex: number): number
	local d = MapLayout.Zones[zoneIndex].direction
	return math.atan2(-d[2], -d[1])
end

-- The ring pieces of a zone, piece 1 is the gate (centred on the path).
function ZoneGates.pieces(zoneIndex: number): { Piece }
	local cx, cz = MapLayout.getZoneCenter(zoneIndex)
	local r = ZoneGates.RADIUS
	local n = ZoneGates.SEGMENTS
	local start = ZoneGates.gateAngle(zoneIndex)
	local length = 2 * r * math.sin(math.pi / n) + ZoneGates.OVERLAP
	local list = {}
	for k = 0, n - 1 do
		local a = start + k * 2 * math.pi / n
		table.insert(list, {
			index = k + 1,
			x = cx + math.cos(a) * r,
			z = cz + math.sin(a) * r,
			-- Tangent to the ring: the piece's X axis points along the ring.
			yaw = -(a + math.pi / 2),
			length = length,
			isGate = k == 0,
		})
	end
	return list
end

-- The gate: centre (x, z) and the direction it faces (towards the plaza, unit x, z).
function ZoneGates.gate(zoneIndex: number): (number, number, number, number)
	local piece = ZoneGates.pieces(zoneIndex)[1]
	local a = ZoneGates.gateAngle(zoneIndex)
	return piece.x, piece.z, math.cos(a), math.sin(a)
end

-- Largest footprint (studs, square model) a zone centre model may have so its corners stay
-- inside the ring with room to spare (MapBuilder caps the Studio zone models with it).
function ZoneGates.maxCentreModel(): number
	return math.floor((ZoneGates.RADIUS - ZoneGates.WALL_THICKNESS - 2) * 2 / math.sqrt(2))
end

-- Is (x, z) inside the zone's ring?
function ZoneGates.isInside(zoneIndex: number, x: number, z: number): boolean
	local cx, cz = MapLayout.getZoneCenter(zoneIndex)
	return (x - cx) ^ 2 + (z - cz) ^ 2 < ZoneGates.RADIUS ^ 2
end

-- Largest gap (studs) between neighbouring pieces' ends, measured on the ring; <= 0 means they
-- overlap. Pieces are straight, so their ends sit slightly inside the circle; the overlap covers it.
function ZoneGates.largestGap(zoneIndex: number): number
	local list = ZoneGates.pieces(zoneIndex)
	local worst = -math.huge
	for i, p in list do
		local q = list[i % #list + 1]
		-- End of p (positive X) and start of q (negative X), in world space.
		local px = p.x + math.cos(-p.yaw) * p.length / 2
		local pz = p.z + math.sin(-p.yaw) * p.length / 2
		local qx = q.x - math.cos(-q.yaw) * q.length / 2
		local qz = q.z - math.sin(-q.yaw) * q.length / 2
		-- Positive when the end of p comes before the start of q going round the ring.
		local tx, tz = math.cos(-p.yaw), math.sin(-p.yaw)
		local along = (qx - px) * tx + (qz - pz) * tz
		worst = math.max(worst, along)
	end
	return worst
end

return ZoneGates
