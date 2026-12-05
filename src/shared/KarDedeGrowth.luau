--!strict
-- Kar Dede grows (G18j, community goal): every server's Kar Dede starts small (~12 studs) and
-- the snowballs players give him make him grow, step by step, to the giant 25 studs. At each new
-- height EVERYONE in the server right then gets that height's gift: fixed and shown in advance,
-- no luck. Players who gave in the last 10 minutes also get a small "Helper" bonus.
-- Pure, tested with Lune; Server.KarDedeGrowthService keeps one state per server.

local KarDedeGrowth = {}

KarDedeGrowth.SCALES = { 0.5, 0.62, 0.75, 0.88, 1 } -- of the 25-stud Kar Dede, per height 1..5
KarDedeGrowth.MAX_STEP = #KarDedeGrowth.SCALES
KarDedeGrowth.HELPER_WINDOW = 600 -- seconds: gave a snowball this recently -> Helper bonus
KarDedeGrowth.HELPER_XP = 15

export type Gift = { coins: number?, xp: number?, snowflakes: number?, pack: boolean?, item: string? }
-- What everyone gets when Kar Dede reaches a height (shown on the HUD card beforehand).
KarDedeGrowth.GIFTS = {
	[2] = { coins = 50 },
	[3] = { snowflakes = 5, xp = 40 },
	[4] = { pack = true }, -- one of each shop ingredient, like the Ingredient Pack
	[5] = { item = "KarDedeScarf", coins = 100 }, -- free cosmetic for everyone, and fireworks
} :: { [number]: Gift }
KarDedeGrowth.ITEM_FALLBACK_COINS = 150 -- already own the scarf (another server): coins

export type State = {
	step: number,
	points: number, -- towards the next height
	goal: number, -- points per height (grows with the most players seen)
	maxPlayers: number,
	claimed: { [number]: { [number]: boolean } }, -- height -> userId -> got the gift
	lastGive: { [number]: number }, -- userId -> time of their last snowball
}

-- Points per height: more players, a bigger goal (snowballs are 1, 2 or 4 points).
function KarDedeGrowth.goalFor(players: number): number
	return math.clamp(8 + 4 * math.max(players, 1), 12, 60)
end

function KarDedeGrowth.new(players: number): State
	return {
		step = 1,
		points = 0,
		goal = KarDedeGrowth.goalFor(players),
		maxPlayers = math.max(players, 1),
		claimed = {},
		lastGive = {},
	}
end

-- Adds a snowball's points from `userId`. Returns the heights reached (usually none or one).
function KarDedeGrowth.add(state: State, points: number, players: number, userId: number, now: number): { number }
	state.lastGive[userId] = now
	if players > state.maxPlayers then
		state.maxPlayers = players
		state.goal = KarDedeGrowth.goalFor(players)
	end
	local reached = {}
	if state.step >= KarDedeGrowth.MAX_STEP then
		return reached
	end
	state.points += math.max(0, math.floor(points))
	while state.step < KarDedeGrowth.MAX_STEP and state.points >= state.goal do
		state.points -= state.goal
		state.step += 1
		table.insert(reached, state.step)
	end
	if state.step >= KarDedeGrowth.MAX_STEP then
		state.points = 0
	end
	return reached
end

-- Marks `userId` as having the gift of `step`; false if they already had it (or no such gift).
function KarDedeGrowth.claim(state: State, step: number, userId: number): boolean
	if KarDedeGrowth.GIFTS[step] == nil or step > state.step then
		return false
	end
	local got = state.claimed[step]
	if not got then
		got = {}
		state.claimed[step] = got
	end
	if got[userId] then
		return false
	end
	got[userId] = true
	return true
end

function KarDedeGrowth.isHelper(state: State, userId: number, now: number): boolean
	local last = state.lastGive[userId]
	return last ~= nil and now - last <= KarDedeGrowth.HELPER_WINDOW
end

-- The next height's gift, or nil when he is a giant already.
function KarDedeGrowth.nextGift(state: State): Gift?
	return KarDedeGrowth.GIFTS[state.step + 1]
end

return KarDedeGrowth
