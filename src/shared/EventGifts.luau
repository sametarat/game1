--!strict
-- Whole-server event gifts (G18h review): Kar Dede's height gifts and the tree's star gift are
-- given to everyone in a server, and every server starts its own Kar Dede and tree. So that
-- hopping servers does not repeat them, each player's profile remembers which of these gifts
-- they got today (UTC day): each one at most once per day, whatever the server.
-- Pure, tested with Lune (tests/kardedegrowth.spec.luau).

local EventGifts = {}

export type Daily = { day: number, got: { [string]: boolean } }

local MAX_KEYS = 16

function EventGifts.newDaily(): Daily
	return { day = 0, got = {} }
end

function EventGifts.sanitize(value: any): Daily
	local out = EventGifts.newDaily()
	if type(value) ~= "table" then
		return out
	end
	if type(value.day) == "number" and value.day == value.day and value.day >= 0 then
		out.day = math.floor(value.day)
	end
	if type(value.got) == "table" then
		local n = 0
		for key, v in value.got do
			if type(key) == "string" and #key <= 32 and v == true and n < MAX_KEYS then
				out.got[key] = true
				n += 1
			end
		end
	end
	return out
end

-- Takes today's `key` gift: true the first time today, false if already got today.
function EventGifts.take(state: Daily, key: string, today: number): boolean
	if state.day ~= today then
		state.day = today
		state.got = {}
	end
	if state.got[key] then
		return false
	end
	state.got[key] = true
	return true
end

return EventGifts
