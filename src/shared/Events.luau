--!strict
-- Timed events (G18a), e.g. Winter Mix. Pure, tested with Lune. The server decides from its own
-- clock (os.time, UTC) whether an event is on and publishes that as a workspace attribute; clients
-- only draw. Everything event-only (snow, the tree, snowflakes, snowballs, the reward path) goes
-- away by itself when the event ends; discoveries and rewards earned stay.
-- In Studio, the ForceEvent attribute (workspace or ServerScriptService) turns an event on for tests.

local Config = if script then require(script.Parent.Config) else require("./Config")

local Events = {}

export type Event = {
	id: string,
	startUtc: number, -- os.time() seconds, inclusive
	endUtc: number, -- exclusive: the countdown shows this real end
}

-- Seconds since 1970-01-01 00:00 UTC for a calendar date (pure; no os.time with a local zone).
function Events.utc(year: number, month: number, day: number, hour: number?): number
	-- Days from civil (Howard Hinnant's algorithm), valid for the Gregorian calendar.
	local y = if month <= 2 then year - 1 else year
	local era = (if y >= 0 then y else y - 399) // 400
	local yoe = y - era * 400
	local mp = (month + 9) % 12
	local doy = (153 * mp + 2) // 5 + day - 1
	local doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
	local days = era * 146097 + doe - 719468
	return days * 86400 + (hour or 0) * 3600
end

Events.WINTER = "WinterMix"

-- From Config.EventDates (dates can move without touching this file).
Events.LIST = {} :: { Event }
for id, dates in Config.EventDates do
	table.insert(Events.LIST, {
		id = id,
		startUtc = Events.utc(dates.start[1], dates.start[2], dates.start[3]),
		endUtc = Events.utc(dates.stop[1], dates.stop[2], dates.stop[3]),
	})
end
table.sort(Events.LIST, function(a, b)
	return a.startUtc < b.startUtc
end)

function Events.get(id: string): Event?
	for _, e in Events.LIST do
		if e.id == id then
			return e
		end
	end
	return nil
end

-- Is the event on at `now` (UTC seconds)? `force` (Studio test switch) turns it on regardless.
function Events.isActive(event: Event, now: number, force: boolean?): boolean
	if force then
		return true
	end
	return now >= event.startUtc and now < event.endUtc
end

-- Ids of the events on at `now`; `forced` is the ForceEvent value ("WinterMix", or "" / nil).
function Events.active(now: number, forced: string?): { [string]: boolean }
	local set = {}
	for _, e in Events.LIST do
		if Events.isActive(e, now, forced == e.id) then
			set[e.id] = true
		end
	end
	return set
end

-- Seconds left until the real end (0 when over). A forced event in Studio shows the real end too.
function Events.secondsLeft(event: Event, now: number): number
	return math.max(0, event.endUtc - now)
end

-- Countdown parts for the HUD: days, hours, minutes (floored, never negative).
function Events.countdown(seconds: number): (number, number, number)
	local s = math.max(0, math.floor(seconds))
	return s // 86400, (s % 86400) // 3600, (s % 3600) // 60
end

-- Seconds until the next change (start or end) of any event after `now`, for the server's timer.
function Events.nextChange(now: number): number?
	local best: number? = nil
	for _, e in Events.LIST do
		for _, t in { e.startUtc, e.endUtc } do
			if t > now and (best == nil or t - now < best) then
				best = t - now
			end
		end
	end
	return best
end

-- The forced event id: only in Studio; the workspace attribute wins over Config.ForceEvent.
function Events.resolveForce(configValue: unknown, attributeValue: unknown, isStudio: boolean): string?
	if not isStudio then
		return nil
	end
	local value = if type(attributeValue) == "string" and attributeValue ~= "" then attributeValue else configValue
	if type(value) == "string" and Events.get(value) then
		return value
	end
	return nil
end

-- Workspace attribute names the server publishes and clients read.
function Events.activeAttribute(id: string): string
	return "Event_" .. id
end
function Events.endAttribute(id: string): string
	return "EventEnds_" .. id
end

-- Day number (UTC) for daily rules (daily gift streak, daily gift limits).
function Events.dayOf(now: number): number
	return now // 86400
end

return Events
