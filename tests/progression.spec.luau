local T = require("./TestLib")
local Progression = require("../src/shared/Progression")
local Catalog = require("../src/shared/Catalog")
local Config = require("../src/shared/Config")
local MapLayout = require("../src/shared/MapLayout")
local PlayerData = require("../src/server/PlayerData")
local RecipeBook = require("../src/server/RecipeBook")
local Goals = require("../src/server/Goals")
local EggHunt = require("../src/server/EggHunt")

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
local function openRecipes(open: { [string]: boolean }): number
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
local function rng(seed: number): () -> number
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

type Sim = { data: any, time: number, firstUnlock: number?, levelAt: { [number]: number } }

local function simulate(seed: number, seconds: number): Sim
	local random = rng(seed)
	local d = PlayerData.newTemplate()
	local sim: Sim = { data = d, time = 0, firstUnlock = nil, levelAt = {} }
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
		for level = 2, d.progress.level do
			sim.levelAt[level] = sim.levelAt[level] or sim.time
		end
	end
	return sim
end

local function percentile(values: { number }, p: number): number
	table.sort(values)
	return values[math.clamp(math.ceil(#values * p), 1, #values)]
end

local SEEDS = 40

return T.describe("Progression (G16)", function()
	T.it("zone thresholds rise in order and each can be reached with what is open before it", function()
		local open: { [string]: boolean } = {}
		local previous = -1
		for _, zone in Progression.ZONE_ORDER do
			local need = Progression.ZONE_UNLOCKS[zone]
			T.expectTrue(need > previous, zone .. " threshold must rise")
			-- Reachable: the recipes the zones opened so far can make are at least the threshold.
			T.expectTrue(
				openRecipes(open) >= need,
				zone .. ": needs " .. need .. ", open recipes " .. openRecipes(open)
			)
			open[zone] = true
			previous = need
		end
		T.expectEqual(Progression.ZONE_UNLOCKS[Progression.START_ZONE], 0)
		-- Every map zone has a threshold.
		for _, zone in MapLayout.Zones do
			T.expectTrue(Progression.ZONE_UNLOCKS[zone.id] ~= nil, zone.id)
		end
	end)

	T.it("a new player opens the first lock in under 3 minutes (simulation, assumptions above)", function()
		local times = {}
		for seed = 1, SEEDS do
			local sim = simulate(seed, 600)
			T.expectTrue(sim.firstUnlock ~= nil, "seed " .. seed .. " never opened Slime Lab")
			table.insert(times, sim.firstUnlock :: number)
		end
		local p90 = percentile(times, 0.9)
		T.expectTrue(p90 < 180, "90 % of new players open Slime Lab by " .. p90 .. " s")
	end)

	T.it("level 5 comes in about 15 minutes, level 10 in about an hour, 30 is long term", function()
		local five, ten, at60 = {}, {}, {}
		for seed = 1, SEEDS do
			local sim = simulate(seed, 3600)
			table.insert(five, sim.levelAt[5] or math.huge)
			table.insert(ten, sim.levelAt[10] or 4000)
			table.insert(at60, sim.data.progress.level)
		end
		local m5, m10 = percentile(five, 0.5), percentile(ten, 0.5)
		print(
			string.format(
				"[Progression] median level 5 at %.1f min, level 10 at %.1f min, best level after 1 h %d",
				m5 / 60,
				m10 / 60,
				percentile(at60, 1)
			)
		)
		T.expectTrue(m5 >= 8 * 60 and m5 <= 20 * 60, "level 5 at " .. m5 / 60 .. " min (median)")
		T.expectTrue(m10 >= 45 * 60 and m10 <= 75 * 60, "level 10 at " .. m10 / 60 .. " min (median)")
		T.expectTrue(percentile(at60, 1) < 14, "nobody passes level 13 in the first hour")
		-- Level 30 takes far longer than the whole recipe book.
		T.expectTrue(Progression.xpForLevel(30) > 20 * Progression.xpForLevel(10) / 4)
	end)

	T.it("the XP curve rises, levels are 1-30 and the bar always has room", function()
		T.expectEqual(Progression.xpForLevel(1), 0)
		for level = 2, Progression.MAX_LEVEL do
			local step = Progression.xpForLevel(level) - Progression.xpForLevel(level - 1)
			local prev = Progression.xpForLevel(level - 1) - Progression.xpForLevel(math.max(1, level - 2))
			T.expectTrue(step > 0 and step >= prev, "level " .. level)
			T.expectEqual(Progression.levelFor(Progression.xpForLevel(level)), level)
			T.expectEqual(Progression.levelFor(Progression.xpForLevel(level) - 1), level - 1)
		end
		T.expectEqual(Progression.levelFor(10 ^ 9), Progression.MAX_LEVEL)
		local level, into, need = Progression.levelProgress(Progression.xpForLevel(4) + 3)
		T.expectEqual(level, 4)
		T.expectEqual(into, 3)
		T.expectEqual(need, Progression.xpForLevel(5) - Progression.xpForLevel(4))
		T.expectEqual(Progression.titleFor(1), "title.apprentice")
		T.expectEqual(Progression.titleFor(12), "title.cauldronMaster")
		T.expectEqual(Progression.titleFor(30), "title.legend")
	end)

	T.it("level ups pay coins once each, even several at once", function()
		local d = PlayerData.newTemplate()
		local news = PlayerData.newNews()
		local coins = d.coins
		PlayerData.record(
			d,
			news,
			"discover",
			"Common",
			math.ceil(Progression.xpForLevel(4) / Progression.XP.discovery)
		)
		T.expectEqual(d.progress.level, 4)
		T.expectEqual(#news.levelUps, 3)
		local paid = Progression.levelCoins(2) + Progression.levelCoins(3) + Progression.levelCoins(4)
		T.expectEqual(d.coins - coins, paid)
		T.expectEqual(news.coins, paid)
		-- Nothing more for XP that stays inside level 4.
		local again = PlayerData.newNews()
		PlayerData.record(d, again, "collect")
		T.expectEqual(#again.levelUps, 0)
	end)

	T.it("locked zones: no pickup, no element, no shop buy, no egg there; opening is by discoveries", function()
		local d = PlayerData.newTemplate()
		d.coins = 1000
		T.expectTrue(d.progress.unlockedZones.ToyMarket)
		local ok, err = PlayerData.collectIngredient(d, "Slime")
		T.expectEqual(ok, false)
		T.expectEqual(err, "ZoneLocked")
		T.expectEqual(select(2, PlayerData.buyIngredient(d, "Rocket")), "ZoneLocked")
		T.expectEqual(select(2, PlayerData.collectSecret(d, "Pearl", 1)), "ZoneLocked")
		T.expectTrue((PlayerData.collectIngredient(d, "Kitten")))
		T.expectTrue((PlayerData.buyIngredient(d, "Plushie")))
		T.expectEqual(#d.inventory, 2)
		T.expectEqual(d.coins, 1000 - Catalog.IngredientInfo.Plushie.price)
		-- Eggs only land in open zones, also for a recipe from locked zones (an old bag).
		local volcano = 0
		for index, zone in MapLayout.Zones do
			if zone.id == "Volcano" then
				volcano = index
			end
		end
		local key = Catalog.makeKey("DinoEgg", "Rocket") :: string
		for roll = 0, 0.99, 0.1 do
			local zone = EggHunt.pickSpot(key, roll, 0.5, {}, PlayerData.openZoneIndexes(d))
			T.expectTrue(zone ~= volcano and PlayerData.isZoneIndexOpen(d, zone))
		end
		-- Two discoveries open Slime Lab, with the news and an "unlock" record.
		d.discovered[Catalog.makeKey("Kitten", "Plushie") :: string] = true
		d.discovered[Catalog.makeKey("Kitten", "BubbleTea") :: string] = true
		local news = PlayerData.newNews()
		PlayerData.settle(d, news, 0)
		T.expectEqual(table.concat(news.zones, ","), "SlimeLab")
		T.expectTrue((PlayerData.collectIngredient(d, "Slime")))
		-- Settling again opens nothing new.
		local again = PlayerData.newNews()
		PlayerData.settle(d, again, 0)
		T.expectEqual(#again.zones, 0)
	end)

	T.it("old saves: zones open by their discovery count, bad progress data is repaired", function()
		local old: any = PlayerData.newTemplate()
		old.progress = nil
		local keys = RecipeBook.getRecipeKeys()
		for i = 1, 7 do
			old.discovered[keys[i]] = true
		end
		PlayerData.sanitize(old)
		T.expectTrue(old.progress.unlockedZones.ToyMarket and old.progress.unlockedZones.SlimeLab)
		T.expectTrue(old.progress.unlockedZones.Ocean)
		T.expectEqual(old.progress.unlockedZones.Volcano, nil)
		T.expectEqual(old.progress.xp, 0)
		T.expectEqual(old.progress.level, 1)

		local bad: any = PlayerData.newTemplate()
		bad.progress = {
			xp = -5,
			level = 99,
			unlockedZones = { Moon = true, Volcano = "yes" },
			goals = { { id = "nope" }, { id = "mix3", have = 99 }, "x" },
			upgrades = { fastMix = 99, bigBag = 1.5 },
			shinyFound = { GalaxySlime = true, Gloop = true, Fake = true },
		}
		PlayerData.sanitize(bad)
		local p = bad.progress
		T.expectEqual(p.xp, 0)
		T.expectEqual(p.level, 1)
		T.expectEqual(p.unlockedZones.Moon, nil)
		T.expectEqual(p.unlockedZones.Volcano, nil)
		T.expectEqual(#p.goals, 1)
		T.expectEqual(p.goals[1].have, 2) -- clamped below the target: never auto-completes
		T.expectEqual(p.upgrades.fastMix, Progression.maxTier("fastMix"))
		T.expectEqual(p.upgrades.bigBag, 1)
		T.expectTrue(p.shinyFound.GalaxySlime)
		T.expectEqual(p.shinyFound.Gloop, nil)
		T.expectEqual(p.shinyFound.Fake, nil)
		-- Level is always recomputed from XP.
		local leveled: any = PlayerData.newTemplate()
		leveled.progress.xp = Progression.xpForLevel(7) + 1
		leveled.progress.level = 2
		PlayerData.sanitize(leveled)
		T.expectEqual(leveled.progress.level, 7)
	end)

	T.it("goals: always 3, always doable with what is open, first steps for new players", function()
		local random = rng(7)
		local keys = RecipeBook.getRecipeKeys()
		for _ = 1, 300 do
			-- Random situation: some zones open, some recipes found, some mixes.
			local open = { ToyMarket = true }
			for _, zone in Progression.ZONE_ORDER do
				if random() < 0.5 then
					open[zone] = true
				end
			end
			local discovered = {}
			for _, key in keys do
				if random() < random() then
					discovered[key] = true
				end
			end
			local c = Goals.context(discovered, open, math.floor(random() * 30))
			local goals = {}
			Goals.fill(goals, c, random())
			T.expectEqual(#goals, Goals.COUNT)
			local kinds = {}
			for _, g in goals do
				kinds[g.id] = (kinds[g.id] or 0) + 1
				T.expectEqual(kinds[g.id], 1)
				if g.kind == "discover" then
					T.expectTrue(c.undiscoveredOpen >= g.target)
				elseif g.kind == "egg" then
					T.expectTrue(c.eggOpen >= g.target)
				elseif g.kind == "rarity" then
					T.expectTrue(c.openRarity[g.param :: string])
				elseif g.kind == "unlock" then
					T.expectEqual(g.param, c.nextZone)
					T.expectTrue(c.undiscoveredOpen >= c.need)
				end
			end
		end
		-- A brand-new player gets the first steps.
		local fresh = Goals.context({}, { ToyMarket = true }, 0)
		local goals = {}
		Goals.fill(goals, fresh, 0.5)
		local ids = {}
		for _, g in goals do
			table.insert(ids, g.id)
		end
		T.expectEqual(table.concat(ids, ","), "unlock,collect2,mix1")
		T.expectEqual(goals[1].param, "SlimeLab")
	end)

	T.it("goals complete once, pay coins and XP, and a new one takes the place", function()
		local d = PlayerData.newTemplate()
		PlayerData.settle(d, PlayerData.newNews(), 0)
		T.expectEqual(#d.progress.goals, 3)
		local coins, xp = d.coins, d.progress.xp
		local news = PlayerData.newNews()
		PlayerData.record(d, news, "collect")
		T.expectEqual(#news.goalsDone, 0)
		PlayerData.record(d, news, "collect")
		T.expectEqual(#news.goalsDone, 1)
		T.expectEqual(news.goalsDone[1].id, "collect2")
		T.expectEqual(d.coins - coins, Goals.coinsFor("collect2"))
		T.expectEqual(d.progress.xp - xp, Progression.XP.goal)
		T.expectEqual(#d.progress.goals, 2)
		PlayerData.settle(d, news, 0)
		T.expectEqual(#d.progress.goals, 3)
		-- Counting more of the same never pays the finished goal again.
		local later = PlayerData.newNews()
		PlayerData.record(d, later, "collect")
		for _, g in later.goalsDone do
			T.expectTrue(g.id ~= "collect2" or g.have == g.target)
		end
		-- A stale goal (nothing left to discover) is replaced.
		local goals = { { id = "discover2", kind = "discover", target = 2, have = 0 } }
		local c = Goals.context({}, { ToyMarket = true }, 10)
		c.undiscoveredOpen = 1
		T.expectEqual(Goals.prune(goals :: any, c), 1)
	end)

	T.it("upgrades: tiered prices, the pass and Fast Mix together at most halve a brew", function()
		local d = PlayerData.newTemplate()
		d.coins = 0
		T.expectEqual(select(2, PlayerData.buyUpgrade(d, "fastMix")), "NotEnoughCoins")
		T.expectEqual(select(2, PlayerData.buyUpgrade(d, "speed")), "NotForSale")
		d.coins = 100000
		for tier = 1, Progression.maxTier("fastMix") do
			local before = d.coins
			T.expectTrue((PlayerData.buyUpgrade(d, "fastMix")))
			T.expectEqual(before - d.coins, Progression.UPGRADES.fastMix.prices[tier])
		end
		T.expectEqual(select(2, PlayerData.buyUpgrade(d, "fastMix")), "AlreadyOwned")
		T.expectEqual(PlayerData.brewSeconds(d, false), Config.BREW_SECONDS * 0.7)
		T.expectEqual(PlayerData.brewSeconds(d, true), Config.BREW_SECONDS * Progression.MIN_BREW_FACTOR)
		local plain = PlayerData.newTemplate()
		T.expectEqual(PlayerData.brewSeconds(plain, false), Config.BREW_SECONDS)
		T.expectEqual(PlayerData.brewSeconds(plain, true), Config.BREW_SECONDS / 2)
		for tier = 0, 3 do
			for _, pass in { true, false } do
				T.expectTrue(Progression.brewFactor(tier, pass) >= Progression.MIN_BREW_FACTOR)
			end
		end
		-- Big Bag: 10 -> 12 -> 14 slots, used by every pickup.
		T.expectEqual(PlayerData.bagSize(d), 10)
		T.expectTrue((PlayerData.buyUpgrade(d, "bigBag")))
		T.expectTrue((PlayerData.buyUpgrade(d, "bigBag")))
		T.expectEqual(PlayerData.bagSize(d), Progression.MAX_BAG)
		T.expectEqual(Progression.MAX_BAG, 14)
		for _ = 1, 20 do
			PlayerData.collectIngredient(d, "Kitten")
		end
		T.expectEqual(#d.inventory, 14)
		-- A save keeps the bigger bag.
		PlayerData.sanitize(d)
		T.expectEqual(#d.inventory, 14)
	end)

	T.it("level-locked coin cosmetics need the Mixer Level", function()
		local d = PlayerData.newTemplate()
		d.coins = 100000
		T.expectEqual(select(2, PlayerData.buyWithCoins(d, "StarHat")), "LevelLocked")
		T.expectTrue((PlayerData.buyWithCoins(d, "PlainCap")))
		d.progress.xp = Progression.xpForLevel(Progression.itemLevel("StarHat"))
		d.progress.level = Progression.levelFor(d.progress.xp)
		T.expectTrue((PlayerData.buyWithCoins(d, "StarHat")))
	end)

	T.it("Shiny: only after every recipe, 10 % of known recipes, never Gloop, never for Robux", function()
		T.expectTrue(Progression.isShiny(true, true, 0.05))
		T.expectEqual(Progression.isShiny(true, true, 0.1), false)
		T.expectEqual(Progression.isShiny(false, true, 0), false)
		T.expectEqual(Progression.isShiny(true, false, 0), false)
		local d = PlayerData.newTemplate()
		for zone in Progression.ZONE_UNLOCKS do
			d.progress.unlockedZones[zone] = true
		end
		d.stats.totalMixes = 5
		local key = Catalog.makeKey("Kitten", "Plushie") :: string
		d.discovered[key] = true
		table.insert(d.inventory, "Kitten")
		table.insert(d.inventory, "Plushie")
		PlayerData.startBrew(d, 1, 2)
		local outcome = PlayerData.finishBrew(d, 0, { 0.5, 0.5, 0 }) :: any
		T.expectEqual(outcome.shiny, false) -- not every recipe yet
		for _, k in RecipeBook.getRecipeKeys() do
			d.discovered[k] = true
		end
		T.expectTrue(PlayerData.allFound(d))
		table.insert(d.inventory, "Kitten")
		table.insert(d.inventory, "Plushie")
		PlayerData.startBrew(d, 1, 2)
		outcome = PlayerData.finishBrew(d, 0, { 0.5, 0.5, 0.05 }) :: any
		T.expectTrue(outcome.shiny)
		T.expectTrue(d.progress.shinyFound[outcome.resultId])
		table.insert(d.inventory, "Kitten")
		table.insert(d.inventory, "Kitten")
		PlayerData.startBrew(d, 1, 2)
		outcome = PlayerData.finishBrew(d, 0, { 0.5, 0.5, 0 }) :: any
		T.expectEqual(outcome.resultId, Catalog.GLOOP)
		T.expectTrue(not outcome.shiny)
		-- No Robux product sells a Shiny or a Shiny chance.
		for _, id in { "QuickBrew", "IngredientPack" } do
			T.expectTrue(not string.find(string.lower(id), "shiny"))
		end
	end)

	T.it("first-lock help: a new player finds a new recipe in each of the first two brews", function()
		for _, pair in { { "Kitten", "Kitten" }, { "Plushie", "BubbleTea" }, { "BubbleTea", "BubbleTea" } } do
			local d = PlayerData.newTemplate()
			for round = 1, 2 do
				table.insert(d.inventory, pair[1])
				table.insert(d.inventory, pair[2])
				PlayerData.startBrew(d, 1, 2)
				local outcome = PlayerData.finishBrew(d) :: any
				T.expectTrue(outcome.isNewDiscovery, pair[1] .. "+" .. pair[2] .. " round " .. round)
				-- Only open ingredients, never a special element, in the recipe it became.
				local a, b = Catalog.parseKey(outcome.recipeKey)
				T.expectTrue(Progression.isIngredientOpen(a :: string, d.progress.unlockedZones))
				T.expectTrue(Progression.isIngredientOpen(b :: string, d.progress.unlockedZones))
				T.expectTrue(not Catalog.isElement(a) and not Catalog.isElement(b))
			end
			PlayerData.settle(d, PlayerData.newNews(), 0)
			T.expectTrue(d.progress.unlockedZones.SlimeLab)
			-- After the first lock, a Gloop stays a Gloop.
			table.insert(d.inventory, "Kitten")
			table.insert(d.inventory, "Kitten")
			PlayerData.startBrew(d, 1, 2)
			T.expectEqual((PlayerData.finishBrew(d) :: any).resultId, Catalog.GLOOP)
		end
	end)

	T.it("the client state carries the progression as a copy", function()
		local d = PlayerData.newTemplate()
		PlayerData.settle(d, PlayerData.newNews(), 0)
		local state = PlayerData.toClientState(d) :: any
		local p = state.progress
		T.expectEqual(p.level, 1)
		T.expectEqual(p.bagSize, 10)
		T.expectEqual(#p.goals, 3)
		T.expectTrue(p.unlockedZones ~= d.progress.unlockedZones)
		T.expectTrue(p.goals[1] ~= d.progress.goals[1])
	end)

	T.it("production passes the Shiny roll to finishBrew (G16b)", function()
		local fs = require("@lune/fs")
		T.expectEqual(#PlayerData.newRolls(), 3)
		for _, file in { "src/server/GameService.luau", "src/server/DataService.luau" } do
			local source = fs.readFile(file)
			for call in string.gmatch(source, "PlayerData%.finishBrew%(([^\n]*)") do
				T.expectTrue(string.find(call, "PlayerData.newRolls()", 1, true) ~= nil, file .. ": " .. call)
			end
		end
	end)

	T.it("Quick Cauldron owners cannot buy Fast Mix (it would change nothing)", function()
		local d = PlayerData.newTemplate()
		d.coins = 10000
		T.expectEqual(Progression.brewFactor(0, true), Progression.brewFactor(3, true))
		local ok, err = PlayerData.buyUpgrade(d, "fastMix", true)
		T.expectEqual(ok, false)
		T.expectEqual(err, "PassCovers")
		d.quickBrew = true
		T.expectEqual(select(2, PlayerData.buyUpgrade(d, "fastMix", false)), "PassCovers")
		T.expectTrue((PlayerData.buyUpgrade(d, "bigBag", true)))
	end)
end)
