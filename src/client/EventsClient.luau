--!strict
-- The client's view of timed events (G18a): reads the attributes the server publishes
-- (Server.EventService) and tells event views when an event starts or ends. Display only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Events = require(ReplicatedStorage.Shared.Events)

local EventsClient = {}

function EventsClient.isActive(id: string): boolean
	return workspace:GetAttribute(Events.activeAttribute(id)) == true
end

-- Seconds until the event's real end (server's date), 0 when unknown or over.
function EventsClient.secondsLeft(id: string): number
	local ends = workspace:GetAttribute(Events.endAttribute(id))
	if type(ends) ~= "number" then
		return 0
	end
	return math.max(0, ends - workspace:GetServerTimeNow())
end

-- Calls `callback(on)` now and whenever the event turns on or off. Views build their event-only
-- things on true and remove them on false.
function EventsClient.watch(id: string, callback: (on: boolean) -> ())
	local last: boolean? = nil
	local function check()
		local on = EventsClient.isActive(id)
		if on ~= last then
			last = on
			task.spawn(callback, on)
		end
	end
	workspace:GetAttributeChangedSignal(Events.activeAttribute(id)):Connect(check)
	check()
end

return EventsClient
