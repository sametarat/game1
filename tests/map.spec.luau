local T = require("./TestLib")
local Spawns = require("../src/shared/Spawns")
local MapLayout = require("../src/shared/MapLayout")
local Catalog = require("../src/shared/Catalog")

local function dist(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

local function allSpawns()
	local list = {}
	for i = 1, MapLayout.MAX_SPAWNS do
		local zoneIndex, x, z = MapLayout.getSpawnPlacement(i)
		table.insert(list, { zoneIndex = zoneIndex, x = x, z = z })
	end
	return list
end

-- Angle in degrees between the camera's view direction and the direction to a point.
local function viewAngle(target: { number }): number
	local cam = MapLayout.CINEMATIC_CAMERA
	local p, l = cam.position, cam.lookAt
	local ax, ay, az = l[1] - p[1], l[2] - p[2], l[3] - p[3]
	local bx, by, bz = target[1] - p[1], target[2] - p[2], target[3] - p[3]
	local dot = ax * bx + ay * by + az * bz
	local la = math.sqrt(ax * ax + ay * ay + az * az)
	local lb = math.sqrt(bx * bx + by * by + bz * bz)
	return math.deg(math.acos(math.clamp(dot / (la * lb), -1, 1)))
end

-- Distance from point (px, pz) to the segment a-b, in the ground plane.
local function segmentDistance(px: number, pz: number, ax: number, az: number, bx: number, bz: number): number
	local vx, vz = bx - ax, bz - az
	local t = math.clamp(((px - ax) * vx + (pz - az) * vz) / (vx * vx + vz * vz), 0, 1)
	return dist(px, pz, ax + vx * t, az + vz * t)
end

return T.describe("Map layout", function()
	T.it("spawn count scales with players (2 each, at least 10) up to the slot count", function()
		local max = MapLayout.MAX_SPAWNS
		T.expectTrue(max >= 20, "room for at least 10 players")
		T.expectEqual(Spawns.getTargetCount(0, max), 10)
		T.expectEqual(Spawns.getTargetCount(5, max), 10)
		T.expectEqual(Spawns.getTargetCount(6, max), 12)
		T.expectEqual(Spawns.getTargetCount(100, max), max)
		T.expectEqual(Spawns.getTargetCount(-3, max), 10)
		T.expectEqual(Spawns.getTargetCount(0 / 0, max), 10)
	end)

	T.it("every ingredient belongs to exactly one zone", function()
		local seen = {}
		for _, zone in MapLayout.Zones do
			for _, id in zone.ingredients do
				T.expectTrue(Catalog.isIngredient(id), id)
				T.expectTrue(not seen[id], id .. " is in two zones")
				seen[id] = true
			end
		end
		for _, id in Catalog.Ingredients do
			T.expectTrue(seen[id], id .. " has no zone")
		end
	end)

	T.it("spawn points are at least 15 studs apart and inside their zone", function()
		local points = allSpawns()
		for i, p in points do
			local cx, cz = MapLayout.getZoneCenter(p.zoneIndex)
			T.expectTrue(dist(p.x, p.z, cx, cz) <= MapLayout.ZONE_RADIUS - 3, "point " .. i .. " leaves its zone")
			for j = i + 1, #points do
				local q = points[j]
				T.expectTrue(dist(p.x, p.z, q.x, q.z) >= 15, string.format("points %d and %d too close", i, j))
			end
		end
	end)

	T.it("spawn points are not on a path or inside an object", function()
		for i, p in allSpawns() do
			T.expectTrue(not MapLayout.isOnPath(p.x, p.z, MapLayout.SPAWN_RADIUS), "point " .. i .. " on a path")
			for _, o in MapLayout.getObstacles() do
				T.expectTrue(
					dist(p.x, p.z, o.x, o.z) >= o.radius + MapLayout.SPAWN_RADIUS + 1,
					"point " .. i .. " inside " .. o.name
				)
			end
		end
	end)

	T.it("the first 10 points cover all four zones", function()
		local zones = {}
		for i = 1, 10 do
			zones[(MapLayout.getSpawnPlacement(i))] = true
		end
		for z = 1, #MapLayout.Zones do
			T.expectTrue(zones[z], "zone " .. z .. " empty")
		end
	end)

	T.it("picks only zone ingredients, each of them", function()
		for zoneIndex, zone in MapLayout.Zones do
			local seen = {}
			for r = 0, 99 do
				local id = MapLayout.pickIngredient(zoneIndex, r / 100)
				T.expectTrue(table.find(zone.ingredients, id) ~= nil)
				seen[id] = true
			end
			for _, id in zone.ingredients do
				T.expectTrue(seen[id], id .. " never picked in " .. zone.id)
			end
		end
	end)

	T.it("everything stays inside the fence", function()
		local limit = MapLayout.FENCE_RADIUS - 1
		T.expectTrue(MapLayout.FENCE_RADIUS < MapLayout.ISLAND_RADIUS)
		for _, o in MapLayout.getObstacles() do
			T.expectTrue(dist(o.x, o.z, 0, 0) + o.radius <= limit, o.name .. " outside the fence")
		end
		for i, p in allSpawns() do
			T.expectTrue(dist(p.x, p.z, 0, 0) + MapLayout.SPAWN_RADIUS <= limit, "spawn " .. i)
		end
		for zoneIndex = 1, #MapLayout.Zones do
			local cx, cz = MapLayout.getZoneCenter(zoneIndex)
			T.expectTrue(dist(cx, cz, 0, 0) + MapLayout.ZONE_RADIUS <= limit, "zone " .. zoneIndex)
		end
	end)

	T.it("objects do not overlap each other", function()
		local list = MapLayout.getObstacles()
		for i, a in list do
			for j = i + 1, #list do
				local b = list[j]
				T.expectTrue(
					dist(a.x, a.z, b.x, b.z) >= a.radius + b.radius,
					string.format("%s (%d) overlaps %s (%d)", a.name, i, b.name, j)
				)
			end
		end
	end)

	T.it("tall objects keep the paths free", function()
		for _, o in MapLayout.getObstacles() do
			if o.tall and o.name ~= "Shop" then
				T.expectTrue(not MapLayout.isOnPath(o.x, o.z, o.radius), o.name .. " blocks a path")
			end
		end
	end)

	T.it("spawn is 30-60 studs from the cauldron, zones 40-90", function()
		local s = MapLayout.PLAYER_SPAWN
		local d = dist(s[1], s[2], 0, 0)
		T.expectTrue(d >= 30 and d <= 60, "spawn distance " .. d)
		for zoneIndex = 1, #MapLayout.Zones do
			local cx, cz = MapLayout.getZoneCenter(zoneIndex)
			local zd = dist(cx, cz, 0, 0)
			T.expectTrue(zd >= 40 and zd <= 90, "zone distance " .. zd)
		end
		local shopX, shopZ = MapLayout.getShop()
		T.expectTrue(dist(shopX, shopZ, 0, 0) <= 110, "shop is reachable")
	end)

	T.it("the plaza stays compact and holds the cauldron, computer and torches", function()
		T.expectTrue(MapLayout.PLAZA_RADIUS <= 25)
		local c = MapLayout.COMPUTER
		T.expectTrue(dist(c[1], c[2], 0, 0) < MapLayout.PLAZA_RADIUS - 3, "computer on the plaza")
	end)

	T.it("nothing tall stands between the spawn and the billboard or the cauldron", function()
		local s, b = MapLayout.PLAYER_SPAWN, MapLayout.BILLBOARD
		for _, o in MapLayout.getObstacles() do
			if o.tall and o.name ~= "Cauldron" and o.name ~= "Computer" and o.name ~= "BillboardLeg" then
				T.expectTrue(
					segmentDistance(o.x, o.z, s[1], s[2], b[1], b[2]) > o.radius,
					o.name .. " blocks the view from the spawn"
				)
			end
		end
		-- The billboard screen is above the cauldron and the Mega Mixer in the view line from the
		-- spawn (eye 5 studs).
		local eye = 5
		local cauldronTop = MapLayout.PLAZA_HEIGHT + math.max(6, MapLayout.MIXER_HEIGHT)
		local t = s[2] / (s[2] - b[2]) -- fraction of the way at the cauldron (z = 0)
		T.expectTrue(eye + (MapLayout.BILLBOARD_BOTTOM - eye) * t > cauldronTop, "cauldron hides the billboard")
	end)

	T.it("from the spawn the Ocean and Slime Lab zones are in view, nothing tall in the way", function()
		local s = MapLayout.PLAYER_SPAWN
		-- Facing the cauldron; a 16:9 screen at the default 70° vertical FOV shows about ±51°.
		local facing = math.atan2(-s[2], -s[1])
		for zoneIndex, zone in MapLayout.Zones do
			if zone.id == "Ocean" or zone.id == "SlimeLab" then
				local cx, cz = MapLayout.getZoneCenter(zoneIndex)
				-- Some point of the zone (its edge or centre) must be inside the view and have a
				-- clear line from the spawn.
				local seen = false
				local closest = math.huge
				for k = 0, 24 do
					local px, pz = cx, cz
					if k > 0 then
						local a = k / 24 * 2 * math.pi
						px, pz =
							cx + math.cos(a) * MapLayout.ZONE_RADIUS * 0.9,
							cz + math.sin(a) * MapLayout.ZONE_RADIUS * 0.9
					end
					local angle = math.deg(
						math.abs((math.atan2(pz - s[2], px - s[1]) - facing + math.pi) % (2 * math.pi) - math.pi)
					)
					closest = math.min(closest, angle)
					if angle <= 48 then
						local clear = true
						for _, o in MapLayout.getObstacles() do
							if o.tall and o.name ~= "Cauldron" and o.name ~= "Computer" then
								if segmentDistance(o.x, o.z, s[1], s[2], px, pz) <= o.radius then
									clear = false
								end
							end
						end
						seen = seen or clear
					end
				end
				T.expectTrue(seen, zone.id .. " is not in view from the spawn (closest " .. closest .. "°)")
			end
		end
	end)

	T.it("the cinematic camera frames the cauldron and the billboard, with a clear view", function()
		local cam = MapLayout.CINEMATIC_CAMERA
		local halfFov = cam.fov / 2 - 5 -- keep a margin from the frame edge
		-- The reveal plinth sits about 6 studs above the liquid; the result spins on top (up to ~17.7).
		local resultTop = { 0, 17.7, 0 }
		local cauldron = { 0, MapLayout.PLAZA_HEIGHT + 3, 0 }
		local b = MapLayout.BILLBOARD
		local screen = { b[1], MapLayout.BILLBOARD_BOTTOM + MapLayout.BILLBOARD_SIZE[2] / 2, b[2] }
		for name, target in { cauldron = cauldron, result = resultTop, billboard = screen } do
			T.expectTrue(viewAngle(target) < halfFov, name .. " outside the camera view")
		end
		local p = cam.position
		-- In the picture, the top of the result must stay below the billboard's bottom edge
		-- (otherwise it covers the avatar and name of the discoverer).
		local function elevation(target: { number }): number
			local dx, dz = target[1] - p[1], target[3] - p[3]
			return math.deg(math.atan2(target[2] - p[2], math.sqrt(dx * dx + dz * dz)))
		end
		local boardBottom = { b[1], MapLayout.BILLBOARD_BOTTOM, b[2] }
		T.expectTrue(elevation(resultTop) < elevation(boardBottom), "the result covers the billboard")
		for _, o in MapLayout.getObstacles() do
			if o.tall and o.name ~= "Cauldron" and o.name ~= "BillboardLeg" then
				T.expectTrue(
					segmentDistance(o.x, o.z, p[1], p[3], b[1], b[2]) > o.radius
						and segmentDistance(o.x, o.z, p[1], p[3], 0, 0) > o.radius,
					o.name .. " blocks the cinematic view"
				)
			end
		end
	end)
	T.it("a walking agent (radius 2) fits between the shop's door wall and its counter", function()
		local frontWallInner = 1 -- the door wall is 1 stud thick, flush with the front edge
		local counterFront = MapLayout.SHOP_COUNTER_INSET - MapLayout.SHOP_COUNTER_DEPTH / 2
		T.expectTrue(counterFront - frontWallInner >= 4, "gap " .. (counterFront - frontWallInner))
		-- The shopkeeper stands behind the counter, inside the back wall.
		local counterBack = MapLayout.SHOP_COUNTER_INSET + MapLayout.SHOP_COUNTER_DEPTH / 2
		T.expectTrue(MapLayout.SHOPKEEPER_INSET > counterBack)
		T.expectTrue(MapLayout.SHOPKEEPER_INSET < MapLayout.SHOP_SIZE[2] - 1)
		T.expectTrue(MapLayout.SHOP_DOOR_WIDTH >= 6, "the door fits a radius-2 agent with room")
	end)
end)
