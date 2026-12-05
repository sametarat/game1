--!strict
-- The Winter Mix teaser (before the event): an ice dome at the plaza edge with the winter models
-- frozen inside, seen through the ice but not reachable, and a sign with a real countdown to the
-- start date in Config.EventDates. When the event starts the ice cracks and melts and the spot
-- becomes a small open winter corner; when the event ends it is removed. Pure, tested with Lune;
-- Server.WinterTeaserService builds it, Client.WinterTeaserView writes the sign and plays the melt.

local Events = if script then require(script.Parent.Events) else require("./Events")

local WinterTeaser = {}

WinterTeaser.EVENT = Events.WINTER
-- Between the Slime Lab and Volcano paths, off every sight line (tests/winterteaser.spec).
WinterTeaser.POSITION = { -32, -17 }
WinterTeaser.DOME_RADIUS = 7 -- half-sphere of ice: as wide as it is high
WinterTeaser.FLOOR_RADIUS = 6.4
-- The sign stands between the dome and the plaza, facing the plaza.
WinterTeaser.SIGN_GAP = 2.5 -- studs from the dome edge
WinterTeaser.SIGN_SIZE = { 9, 4.5 }
WinterTeaser.SIGN_HEIGHT = 3 -- bottom of the board above the ground
WinterTeaser.SHOW_DAYS = 30 -- the teaser stands at most this many days before the start
WinterTeaser.MELT_SECONDS = 4
WinterTeaser.MAX_PARTS = 60

-- Frozen models: id, offset from the dome centre (x, z), largest side. The tree in the middle,
-- the others in a ring, all inside the ice with room to spare.
export type Frozen = { id: string, x: number, z: number, size: number }
WinterTeaser.MODELS = {
	{ id = "WinterTree", x = 0, z = 0, size = 5.5 },
	{ id = "KarDede", x = 3.6, z = 0, size = 3.2 },
	{ id = "SnowBuddy", x = 1.8, z = 3.1, size = 2.2 },
	{ id = "Reindeer", x = -1.8, z = 3.1, size = 2.6 },
	{ id = "Sleigh", x = -3.6, z = 0, size = 3 },
	{ id = "FrostDragon", x = -1.8, z = -3.1, size = 2.6 },
	{ id = "SnowKitty", x = 1.8, z = -3.1, size = 2 },
} :: { Frozen }

export type Phase = "teaser" | "open" | "gone"

-- What the spot is now: "teaser" before the start (within SHOW_DAYS), "open" while the event
-- runs (also when forced on in Studio), "gone" otherwise.
function WinterTeaser.phase(now: number, eventOn: boolean): Phase
	if eventOn then
		return "open"
	end
	local event = Events.get(WinterTeaser.EVENT)
	if event and now < event.startUtc and event.startUtc - now <= WinterTeaser.SHOW_DAYS * 86400 then
		return "teaser"
	end
	return "gone"
end

-- Whole days still to wait (a part day counts as one: "1 day left" on the last day; 0 once on).
function WinterTeaser.daysUntil(now: number, target: number): number
	if now >= target then
		return 0
	end
	return math.ceil((target - now) / 86400)
end

-- The start date (day, month) shown on the sign, from Config.EventDates.
function WinterTeaser.startDate(): (number, number)
	local event = Events.get(WinterTeaser.EVENT)
	assert(event, "no Winter Mix dates")
	local days = event.startUtc // 86400
	-- Civil from days (Howard Hinnant), inverse of Events.utc.
	local z = days + 719468
	local era = (if z >= 0 then z else z - 146096) // 146097
	local doe = z - era * 146097
	local yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
	local doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
	local mp = (5 * doy + 2) // 153
	local day = doy - (153 * mp + 2) // 5 + 1
	local month = if mp < 10 then mp + 3 else mp - 9
	return day, month
end

-- The sign's board centre (x, z) and the point it faces (the plaza centre).
function WinterTeaser.signSpot(): (number, number)
	local x, z = WinterTeaser.POSITION[1], WinterTeaser.POSITION[2]
	local d = math.sqrt(x * x + z * z)
	local out = d - WinterTeaser.DOME_RADIUS - WinterTeaser.SIGN_GAP
	return x / d * out, z / d * out
end

return WinterTeaser
