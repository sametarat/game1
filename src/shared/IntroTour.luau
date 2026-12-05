--!strict
-- The short "curiosity tour" a player sees on their very first visit (pure data + timing,
-- tested with Lune; Client.IntroTourView plays it). The camera glides (Sine) from stop to stop
-- and a big line of text shows at each one. To add a stop (e.g. the portal, design doc
-- section 8), add one line to STOPS before the last stop.

local IntroTour = {}

export type Stop = {
	id: string,
	position: { number }?, -- camera position; nil = behind the player (last stop)
	lookAt: { number }?,
	textKey: string, -- Shared.Strings key
	move: number, -- seconds gliding here from the previous stop (0 = cut)
	hold: number, -- seconds resting here
}

IntroTour.STOPS = {
	{
		id = "overview",
		position = { 0, 45, 70 },
		lookAt = { 0, 0, 0 },
		textKey = "intro.overview",
		move = 0,
		hold = 1.9,
	},
	{ id = "ocean", position = { 48, 9, 30 }, lookAt = { 80, 2, -2 }, textKey = "intro.ocean", move = 1.0, hold = 0.6 },
	{
		id = "slime",
		position = { -40, 10, 32 },
		lookAt = { -70, 2, 0 },
		textKey = "intro.slime",
		move = 1.0,
		hold = 0.6,
	},
	-- Portal (design doc section 8) goes here as one more line like the ones above (its own text key).
	{
		id = "billboard",
		position = { 6, 11, 10 },
		lookAt = { 0, 13, -14 },
		textKey = "intro.billboard",
		move = 0.9,
		hold = 0.8,
	},
	{ id = "player", position = nil, lookAt = nil, textKey = "intro.go", move = 0.8, hold = 0.2 },
} :: { Stop }

IntroTour.MAX_SECONDS = 8 -- full tour
IntroTour.REDUCED_SECONDS = 4 -- "reduce effects" version
-- Last stop: camera behind and above the player's root part, looking at it.
IntroTour.PLAYER_OFFSET = { 0, 5, 11 }

export type Step = { stop: Stop, startAt: number, move: number, hold: number }

-- The stops with their start times; `reduced` squeezes the whole tour into REDUCED_SECONDS.
function IntroTour.timeline(reduced: boolean?, stops: { Stop }?): ({ Step }, number)
	local list = stops or IntroTour.STOPS
	local full = 0
	for _, stop in list do
		full += stop.move + stop.hold
	end
	local factor = if reduced and full > 0 then math.min(1, IntroTour.REDUCED_SECONDS / full) else 1
	local steps: { Step } = {}
	local t = 0
	for _, stop in list do
		local move, hold = stop.move * factor, stop.hold * factor
		table.insert(steps, { stop = stop, startAt = t, move = move, hold = hold })
		t += move + hold
	end
	return steps, t
end

-- Plays only on a player's very first visit: never seen it and never mixed (players from before
-- the tour existed have mixed already, so they are not sent through it).
function IntroTour.shouldPlay(introSeen: boolean?, totalMixes: number?): boolean
	return introSeen ~= true and (totalMixes or 0) == 0
end

return IntroTour
