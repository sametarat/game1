local T = require("./TestLib")
local WinterTeaser = require("../src/shared/WinterTeaser")
local Events = require("../src/shared/Events")
local Config = require("../src/shared/Config")
local MapLayout = require("../src/shared/MapLayout")
local WinterLook = require("../src/shared/WinterLook")
local CommunityTree = require("../src/shared/CommunityTree")
local Sleigh = require("../src/shared/Sleigh")
local ZoneGates = require("../src/shared/ZoneGates")

local event = Events.get(Events.WINTER) :: Events.Event
local DAY = 86400

local function segDist(px: number, pz: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
	return math.sqrt((px - ax - t * dx) ^ 2 + (pz - az - t * dz) ^ 2)
end

return T.describe("Winter Mix teaser", function()
	T.it("before the start a frozen teaser, during the event the open corner, after it nothing", function()
		T.expectEqual(WinterTeaser.phase(event.startUtc - 14 * DAY, false), "teaser")
		T.expectEqual(WinterTeaser.phase(event.startUtc - 1, false), "teaser")
		T.expectEqual(WinterTeaser.phase(event.startUtc, true), "open")
		T.expectEqual(WinterTeaser.phase(event.endUtc - 1, true), "open")
		T.expectEqual(WinterTeaser.phase(event.endUtc, false), "gone")
		-- Not months ahead, and a Studio-forced event counts as on.
		T.expectEqual(WinterTeaser.phase(event.startUtc - (WinterTeaser.SHOW_DAYS + 1) * DAY, false), "gone")
		T.expectEqual(WinterTeaser.phase(event.startUtc - 3 * DAY, true), "open")
	end)

	T.it("the countdown is real: whole days to the date in Config, the last day says 1", function()
		T.expectEqual(WinterTeaser.daysUntil(event.startUtc - 14 * DAY, event.startUtc), 14)
		T.expectEqual(WinterTeaser.daysUntil(event.startUtc - 14 * DAY + 1, event.startUtc), 14)
		T.expectEqual(WinterTeaser.daysUntil(event.startUtc - 1, event.startUtc), 1)
		T.expectEqual(WinterTeaser.daysUntil(event.startUtc, event.startUtc), 0)
		-- 2026-12-05 12:00 UTC -> 19 December: 14 days (13.5 rounded up).
		T.expectEqual(WinterTeaser.daysUntil(Events.utc(2026, 12, 5, 12), event.startUtc), 14)
		local day, month = WinterTeaser.startDate()
		local dates = Config.EventDates[Events.WINTER]
		T.expectEqual(day, dates.start[3])
		T.expectEqual(month, dates.start[2])
	end)

	T.it("the dome stands at the plaza edge, off paths, clear of everything and every sight line", function()
		local x, z = WinterTeaser.POSITION[1], WinterTeaser.POSITION[2]
		local r = WinterTeaser.DOME_RADIUS
		local d = math.sqrt(x * x + z * z)
		T.expectTrue(d - r >= MapLayout.PLAZA_RADIUS + 3, "off the plaza")
		T.expectTrue(d - r <= MapLayout.PLAZA_RADIUS + 10, "at the plaza edge")
		T.expectTrue(not MapLayout.isOnPath(x, z, r + 2), "on a path")
		local others = MapLayout.getObstacles()
		local tx, tz, tr = CommunityTree.footprint()
		table.insert(others, { name = "Tree", x = tx, z = tz, radius = tr })
		for _, s in WinterLook.snowmen() do
			table.insert(others, { name = "Snowman", x = s.x, z = s.z, radius = WinterLook.SNOWMAN_RADIUS })
		end
		table.insert(others, {
			name = "KarDede",
			x = WinterLook.KAR_DEDE[1],
			z = WinterLook.KAR_DEDE[2],
			radius = WinterLook.KAR_DEDE_RADIUS,
		})
		table.insert(others, { name = "SleighStop", x = Sleigh.STOP[1], z = Sleigh.STOP[2], radius = 9 })
		for _, deer in Sleigh.REINDEER do
			table.insert(others, { name = "Reindeer", x = deer.x, z = deer.z, radius = 2.5 })
		end
		for _, o in others do
			local gap = math.sqrt((o.x - x) ^ 2 + (o.z - z) ^ 2) - o.radius - r
			T.expectTrue(gap >= 3, "too close to " .. o.name)
		end
		for i = 1, #MapLayout.Zones do
			local cx, cz = MapLayout.getZoneCenter(i)
			T.expectTrue(math.sqrt((cx - x) ^ 2 + (cz - z) ^ 2) >= ZoneGates.RADIUS + r + 3, "inside a zone fence")
		end
		-- Sight lines: spawn to cauldron and billboard, cinematic camera, cauldron to the computer,
		-- spawn and plaza to every zone gate.
		local cam = MapLayout.CINEMATIC_CAMERA.position
		local half = MapLayout.BILLBOARD_SIZE[1] / 2
		local by = MapLayout.BILLBOARD[2]
		local lines = {
			{ 0, 55, 0, 0 },
			{ 0, 55, -half, by },
			{ 0, 55, half, by },
			{ cam[1], cam[3], half, by },
			{ cam[1], cam[3], 0, 0 },
			{ 0, 12, 0, 0 },
		}
		for i = 1, #MapLayout.Zones do
			local gx, gz = ZoneGates.gate(i)
			table.insert(lines, { 0, 55, gx, gz })
			table.insert(lines, { 0, 0, gx, gz })
		end
		for _, l in lines do
			T.expectTrue(segDist(x, z, l[1], l[2], l[3], l[4]) > r + 2, "blocks a sight line")
		end
		-- The sign stands between the dome and the plaza, off the plaza and off paths.
		local sx, sz = WinterTeaser.signSpot()
		local sd = math.sqrt(sx * sx + sz * sz)
		T.expectTrue(sd < d - r and sd > MapLayout.PLAZA_RADIUS, "sign between plaza and dome")
		T.expectTrue(not MapLayout.isOnPath(sx, sz, WinterTeaser.SIGN_SIZE[1] / 2), "sign on a path")
	end)

	T.it("the frozen models fit inside the ice with room to spare, and the parts stay few", function()
		local r = WinterTeaser.DOME_RADIUS
		local ids = {}
		for _, m in WinterTeaser.MODELS do
			local reach = math.sqrt(m.x * m.x + m.z * m.z) + m.size / 2
			T.expectTrue(reach <= r - 1.5, m.id .. " pokes through the ice")
			-- Under the dome's curve at that distance.
			local inner = math.sqrt(m.x * m.x + m.z * m.z)
			T.expectTrue(m.size + 0.4 <= math.sqrt(r * r - inner * inner) - 0.5, m.id .. " too tall there")
			ids[m.id] = true
		end
		for _, id in { "WinterTree", "SnowBuddy", "KarDede", "Reindeer", "Sleigh", "FrostDragon", "SnowKitty" } do
			T.expectTrue(ids[id] == true, id)
		end
		-- Ice, floor, sign and two posts + up to 7 models: the budget leaves room for Studio models.
		T.expectTrue(5 + #WinterTeaser.MODELS * 7 <= WinterTeaser.MAX_PARTS)
		T.expectTrue(WinterTeaser.MELT_SECONDS >= 3)
	end)
end)
