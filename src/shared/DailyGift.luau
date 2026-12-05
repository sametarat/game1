--!strict
-- Daily gift (G18d), pure and tested with Lune. Permanent, not only for events: coming back on
-- following days (UTC, server clock) walks a 7-day row whose gifts are FIXED and shown in
-- advance. No chance anywhere. Missing a day starts the row again at day 1, but nothing that
-- was already given is taken back. During Winter Mix, Kar Dede hands it out; otherwise the gift
-- box on the plaza.

local DailyGift = {}

DailyGift.DAY_SECONDS = 86400
DailyGift.DAYS = 7
DailyGift.ITEM = "CozyCap" -- day 7: a hat (Products achievement item "DailyWeek")

export type Reward = { kind: "coins" | "xp" | "pack" | "item", amount: number?, item: string?, fallbackCoins: number? }

DailyGift.REWARDS = {
	{ kind = "coins", amount = 50 },
	{ kind = "coins", amount = 80 },
	{ kind = "pack" }, -- one of each shop ingredient (like the Ingredient Pack)
	{ kind = "coins", amount = 120 },
	{ kind = "xp", amount = 60 },
	{ kind = "coins", amount = 150 },
	{ kind = "item", item = DailyGift.ITEM, fallbackCoins = 250 }, -- coins when the hat is owned
} :: { Reward }

export type State = {
	last: number, -- UTC day number of the last claim (-1: never)
	streak: number, -- days in the current row, 0..7 (the last claimed day of the row)
	weeks: number, -- full rows finished
}

function DailyGift.new(): State
	return { last = -1, streak = 0, weeks = 0 }
end

function DailyGift.dayOf(time: number): number
	return math.floor(time / DailyGift.DAY_SECONDS)
end

local function isWhole(v: unknown): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge and math.floor(v) == v
end

-- Repairs a saved state (old saves have none).
function DailyGift.sanitize(value: unknown): State
	local s = DailyGift.new()
	if type(value) == "table" then
		local v = value :: any
		if isWhole(v.last) and v.last >= -1 then
			s.last = v.last
		end
		if isWhole(v.streak) then
			s.streak = math.clamp(v.streak, 0, DailyGift.DAYS)
		end
		if isWhole(v.weeks) and v.weeks >= 0 then
			s.weeks = v.weeks
		end
	end
	return s
end

-- The row day the next claim gives (1..7), and whether it can be claimed today.
function DailyGift.next(state: State, today: number): (number, boolean)
	if state.last == today then
		-- Already claimed today: tomorrow continues the row.
		return state.streak % DailyGift.DAYS + 1, false
	end
	if state.last == today - 1 then
		return state.streak % DailyGift.DAYS + 1, true
	end
	return 1, true -- first time, or a day was missed
end

-- Claims today's gift. Returns the row day (1..7) or nil and an error code.
function DailyGift.claim(state: State, today: number): (number?, string?)
	if today < state.last then
		return nil, "AlreadyClaimed" -- a server clock behind the last claim: never a second gift
	end
	local day, can = DailyGift.next(state, today)
	if not can then
		return nil, "AlreadyClaimed"
	end
	state.last = today
	state.streak = day
	if day == DailyGift.DAYS then
		state.weeks += 1
	end
	return day, nil
end

-- Seconds until the next UTC day starts (the "come back in" timer; a real time, no fake rush).
function DailyGift.secondsToNextDay(time: number): number
	return DailyGift.DAY_SECONDS - (math.floor(time) % DailyGift.DAY_SECONDS)
end

-- Achievement progress for the day-7 hat (Products.ACHIEVEMENTS.DailyWeek): the longest row so far.
function DailyGift.weekProgress(state: State): number
	return if state.weeks > 0 then DailyGift.DAYS else state.streak
end

return DailyGift
