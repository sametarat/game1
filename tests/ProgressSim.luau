-- New-player simulation (G16, G16b flow tuning): played with the real rules (PlayerData,
-- Goals). Shared by tests/progression.spec.luau; not a test file itself.
local Progression = require("../src/shared/Progression")
local Catalog = require("../src/shared/Catalog")
local PlayerData = require("../src/server/PlayerData")
local RecipeBook = require("../src/server/RecipeBook")

local Sim = {}

-- Ingredients (and special elements) that come from the zones in `open`.
local function openIngredients(open: { [string]: boolean }): { string }
	local list = {}
	for _, id in Catalog.allIngredients() do
		if Progression.isIngredientOpen(id, open) then
			table.insert(list, id)
		end
	end
	return list
end

-- Recipes both of whose ingredients are open.
function Sim.openRecipes(open: { [string]: boolean }): number
	local n = 0
	for _, key in RecipeBook.getRecipeKeys() do
		local a, b = Catalog.parseKey(key)
		-- Event recipes (winter) do not count: thresholds must be reachable all year.
		if
			a
			and b
			and not RecipeBook.isEventKey(key)
			and Progression.isIngredientOpen(a, open)
			and Progression.isIngredientOpen(b, open)
		then
			n += 1
		end
	end
	return n
end

-- Small deterministic random numbers (the same every run).
function Sim.rng(seed: number): () -> number
	local state = seed
	return function()
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
end

--[[ A new player, played with the real rules (PlayerData, Goals). Assumptions, on purpose on
the slow side for a child:
  * one mix cycle = CYCLE seconds: walk from the plaza to a zone (~78 studs at 16 studs/s,
    ~5 s), pick up two ingredients (spawns refill every Config.SPAWN_RESPAWN_SECONDS, ~10 s with
    searching), walk back (~5 s), choose in the panel (~8 s), brew (Config.BREW_SECONDS) and
    watch the reveal (~7 s): about 40 s;
  * the two ingredients come at random from the open zones (a child does not plan pairs), but
    a pair already tried is changed once for another pickup (+5 s);
  * a Mystery Egg costs EGG seconds of searching before it is broken;
  * duplicate results are sold now and then (counts for "sell" goals). ]]
local CYCLE = 40
local EGG = 30

export type SimRun = {
	data: any,
	time: number,
	firstUnlock: number?,
	levelAt: { [number]: number },
	unlockAt: { [string]: number },
}

function Sim.simulate(seed: number, seconds: number): SimRun
	local random = Sim.rng(seed)
	local d = PlayerData.newTemplate()
	local sim: SimRun = { data = d, time = 0, firstUnlock = nil, levelAt = {}, unlockAt = {} }
	PlayerData.settle(d, PlayerData.newNews(), random())
	local tried: { [string]: boolean } = {}
	while sim.time < seconds do
		local news = PlayerData.newNews()
		local pool = {}
		for _, id in openIngredients(d.progress.unlockedZones) do
			if not Catalog.isElement(id) then -- special elements are rare finds; left out
				table.insert(pool, id)
			end
		end
		local function pick(): string
			return pool[math.floor(random() * #pool) + 1]
		end
		local a, b = pick(), pick()
		-- A child remembers pairs already tried and swaps one for another pickup (a bit slower).
		if tried[Catalog.makeKey(a, b) :: string] then
			b = pick()
			sim.time += 5
		end
		tried[Catalog.makeKey(a, b) :: string] = true
		for _, id in { a, b } do
			if PlayerData.collectIngredient(d, id) then
				PlayerData.record(d, news, "collect")
			end
		end
		local n = #d.inventory
		local pending = PlayerData.startBrew(d, n - 1, n)
		sim.time += CYCLE
		if pending then
			local outcome = PlayerData.finishBrew(d, 0, { random(), random(), random() }, {})
			if outcome then
				PlayerData.recordOutcome(d, news, outcome, false)
				if outcome.egg then
					sim.time += EGG
					local broken = PlayerData.breakEgg(d)
					if broken then
						PlayerData.recordOutcome(d, news, broken, true)
					end
				end
			end
		end
		-- Sell a duplicate now and then.
		for id, count in d.collection do
			if count > 1 and random() < 0.3 then
				if PlayerData.sellResult(d, id) then
					PlayerData.record(d, news, "sell")
				end
				break
			end
		end
		PlayerData.settle(d, news, random())
		if not sim.firstUnlock and d.progress.unlockedZones.SlimeLab then
			sim.firstUnlock = sim.time
		end
		for zone in d.progress.unlockedZones do
			sim.unlockAt[zone] = sim.unlockAt[zone] or sim.time
		end
		for level = 2, d.progress.level do
			sim.levelAt[level] = sim.levelAt[level] or sim.time
		end
	end
	return sim
end

function Sim.percentile(values: { number }, p: number): number
	table.sort(values)
	return values[math.clamp(math.ceil(#values * p), 1, #values)]
end

return Sim
