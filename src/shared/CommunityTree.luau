--!strict
-- The giant Christmas tree and the community goal (G18c), pure and tested with Lune.
-- Everybody's snowflakes on this server decorate the tree, stage by stage:
-- plain (bare) -> lights -> ornaments -> garland -> star. Every stage gets a short celebration; the star
-- (100 %) gives everyone on the server a small gift. The goal grows with the most players seen
-- this round, so a full server needs more flakes; a stage once reached never goes back. Kept only
-- in server memory: a new server starts bare.

local MapLayout = if script then require(script.Parent.MapLayout) else require("./MapLayout")

local CommunityTree = {}

CommunityTree.STAGES = { "bare", "lights", "ornaments", "garland", "star" }
-- Share of the goal where each stage starts.
CommunityTree.THRESHOLDS = { 0, 0.25, 0.5, 0.75, 1 }

-- Goal in snowflakes: BASE + PER_PLAYER per player, within MIN..MAX.
CommunityTree.BASE = 30
CommunityTree.PER_PLAYER = 30
CommunityTree.MIN = 60
CommunityTree.MAX = 450

-- The gift for everyone on the server when the star goes on.
CommunityTree.GIFT = { coins = 100, xp = 40 }

-- Where the tree stands (G18c): behind the cauldron seen from the spawn, between the Volcano
-- and Ocean paths, clear of every path, zone, decor and sight line (tests/communitytree.spec).
CommunityTree.POSITION = { 35, -19 }
CommunityTree.HEIGHT = 62
CommunityTree.BASE_RADIUS = 9 -- lowest branch tier
CommunityTree.TRUNK_RADIUS = 1.5
CommunityTree.TRUNK_HEIGHT = 10 -- the lowest branches start above a child's head
CommunityTree.MAX_PARTS = 60
-- Tiers from the bottom: radius and bottom height. Two parts each: a wide disc (3 high) and a
-- narrow one on it (5 high), so each tier is 8 high and touches the next (no sky between).
CommunityTree.TIER_HEIGHT = 8
CommunityTree.TIERS = {
	{ radius = 9, y = 8 },
	{ radius = 7.8, y = 16 },
	{ radius = 6.6, y = 24 },
	{ radius = 5.4, y = 32 },
	{ radius = 4.2, y = 40 },
	{ radius = 3, y = 48 },
}
CommunityTree.ORNAMENTS = 16
CommunityTree.GIFT_BOXES = 5
CommunityTree.STAR_PARTS = 3

function CommunityTree.partCount(): number
	return 1 -- trunk
		+ #CommunityTree.TIERS * 2
		+ CommunityTree.ORNAMENTS
		+ CommunityTree.STAR_PARTS
		+ CommunityTree.GIFT_BOXES * 2 -- box and ribbon
end

function CommunityTree.goalFor(players: number): number
	local n = math.max(1, math.floor(players))
	return math.clamp(CommunityTree.BASE + CommunityTree.PER_PLAYER * n, CommunityTree.MIN, CommunityTree.MAX)
end

export type State = {
	count: number, -- snowflakes given this round
	goal: number,
	stage: number, -- 1..#STAGES, never goes down
}

function CommunityTree.new(players: number): State
	return { count = 0, goal = CommunityTree.goalFor(players), stage = 1 }
end

-- Stage index for `count` of `goal`.
function CommunityTree.stageFor(count: number, goal: number): number
	local share = if goal > 0 then count / goal else 0
	local stage = 1
	for i, t in CommunityTree.THRESHOLDS do
		if share >= t then
			stage = i
		end
	end
	return stage
end

function CommunityTree.isComplete(state: State): boolean
	return state.stage >= #CommunityTree.STAGES
end

-- Adds `amount` snowflakes with `players` on the server now. Returns the stages newly reached,
-- in order (empty when none). Nothing is added once the star is on.
function CommunityTree.add(state: State, amount: number, players: number): { number }
	local reached = {}
	if CommunityTree.isComplete(state) or amount ~= amount or amount <= 0 then
		return reached
	end
	state.goal = math.max(state.goal, CommunityTree.goalFor(players))
	state.count = math.min(state.count + math.floor(amount), state.goal)
	local stage = CommunityTree.stageFor(state.count, state.goal)
	for s = state.stage + 1, stage do
		table.insert(reached, s)
	end
	state.stage = math.max(state.stage, stage)
	return reached
end

-- What the HUD card shows: stage name, next stage name (nil at the star), flakes into the next
-- stage and how many that stage needs in total.
function CommunityTree.view(state: State): { stage: string, nextStage: string?, have: number, need: number }
	local nextIndex = state.stage + 1
	if nextIndex > #CommunityTree.STAGES then
		return { stage = CommunityTree.STAGES[state.stage], nextStage = nil, have = state.goal, need = state.goal }
	end
	return {
		stage = CommunityTree.STAGES[state.stage],
		nextStage = CommunityTree.STAGES[nextIndex],
		have = state.count,
		need = math.ceil(state.goal * CommunityTree.THRESHOLDS[nextIndex]),
	}
end

-- Footprint for map tests: the lowest tier (branches start at y = 5, the trunk is the only
-- solid part).
function CommunityTree.footprint(): (number, number, number)
	return CommunityTree.POSITION[1], CommunityTree.POSITION[2], CommunityTree.BASE_RADIUS
end

-- Sanity: the tree is outside the plaza ring but on the island.
assert(
	math.sqrt(CommunityTree.POSITION[1] ^ 2 + CommunityTree.POSITION[2] ^ 2) < MapLayout.ISLAND_RADIUS,
	"tree off the island"
)

return CommunityTree
