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

-- Between stops the camera does not glide in a straight (low) line: it swings up through a
-- high waypoint (a quadratic curve that peaks at ARC_HEIGHT), so e.g. Ocean -> Slime Lab passes
-- over the plaza instead of skimming past the Mix Computer. Moves that already start or end
-- that high stay straight.
IntroTour.ARC_HEIGHT = 25

-- Camera position at progress t (0-1, already eased) of the move from `from` to `to`.
function IntroTour.arcPoint(from: { number }, to: { number }, t: number): { number }
	local u = math.clamp(t, 0, 1)
	local peak = IntroTour.ARC_HEIGHT
	local control = { (from[1] + to[1]) / 2, (from[2] + to[2]) / 2, (from[3] + to[3]) / 2 }
	if math.max(from[2], to[2]) < peak then
		-- The curve's middle (t = 0.5) reaches exactly `peak`.
		control[2] = 2 * peak - (from[2] + to[2]) / 2
	end
	local a, b, c = (1 - u) * (1 - u), 2 * (1 - u) * u, u * u
	return {
		a * from[1] + b * control[1] + c * to[1],
		a * from[2] + b * control[2] + c * to[2],
		a * from[3] + b * control[3] + c * to[3],
	}
end

-- With StreamingEnabled the client asks the server to stream these points in before the camera
-- gets there (the map itself is a Persistent model; this covers everything else). The point
-- the camera looks at matters more than where it stands, so both are listed, lookAt first.
function IntroTour.streamPoints(stops: { Stop }?): { { number } }
	local points = {}
	for _, stop in stops or IntroTour.STOPS do
		if stop.lookAt then
			table.insert(points, stop.lookAt)
		end
		if stop.position then
			table.insert(points, stop.position)
		end
	end
	return points
end

-- The tour starts only after the loading screen is gone, never later than this after joining.
IntroTour.WAIT_FOR_LOADING_SECONDS = 15
-- The tour ends by itself this long after its timeline should have finished (safety net).
IntroTour.TIMEOUT_MARGIN_SECONDS = 4

-- Plays only on a player's very first visit: never seen it and never mixed (players from before
-- the tour existed have mixed already, so they are not sent through it).
function IntroTour.shouldPlay(introSeen: boolean?, totalMixes: number?): boolean
	return introSeen ~= true and (totalMixes or 0) == 0
end

return IntroTour
