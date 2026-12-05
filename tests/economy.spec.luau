-- Economy invariants: mixing and selling must never be an infinite coin loop.
local T = require("./TestLib")
local Recipes = require("./Recipes")

local function cheapestPairCost(): number
	local cheapest = math.huge
	for _, id in Recipes.Ingredients do
		cheapest = math.min(cheapest, Recipes.IngredientInfo[id].price)
	end
	return cheapest * 2
end

return T.describe("Economy", function()
	T.it("every recipe sells for less than its ingredients cost", function()
		for _, key in Recipes.getRecipeKeys() do
			local a, b = string.match(key, "^(%a+)%+(%a+)$")
			local cost = Recipes.getPairCost(a, b) :: number
			local resultId = Recipes.getResultForKey(key) :: string
			local sell = Recipes.getSellValue(resultId)
			T.expectTrue(sell >= 1, key .. " must sell for at least 1 coin")
			T.expectTrue(sell < cost, string.format("%s sells for %d but costs %d", key, sell, cost))
		end
	end)

	T.it("Gloop sells for less than any pair of ingredients", function()
		local gloop = Recipes.getSellValue(Recipes.GLOOP)
		T.expectTrue(gloop < cheapestPairCost())
		for id, info in Recipes.Results do
			if id ~= Recipes.GLOOP then
				T.expectTrue(
					gloop <= Recipes.getSellValue(id),
					"Gloop must be worth the least, but " .. id .. " is lower"
				)
			end
		end
	end)

	T.it("buying every pair and selling the result always loses coins", function()
		for i, a in Recipes.Ingredients do
			for j = i, #Recipes.Ingredients do
				local b = Recipes.Ingredients[j]
				local resultId = Recipes.mix(a, b) :: string
				local profit = Recipes.getSellValue(resultId) - (Recipes.getPairCost(a, b) :: number)
				T.expectTrue(profit < 0, string.format("%s+%s gives profit %d", a, b, profit))
			end
		end
	end)

	T.it("first discovery rewards grow with rarity and beat the ingredient cost", function()
		local d = Recipes.DISCOVERY_REWARD
		T.expectTrue(d.Common < d.Rare and d.Rare < d.Epic)
		for _, key in Recipes.getRecipeKeys() do
			local a, b = string.match(key, "^(%a+)%+(%a+)$")
			local resultId = Recipes.getResultForKey(key) :: string
			local reward = Recipes.getDiscoveryReward(resultId)
			T.expectEqual(reward, d[Recipes.Results[resultId].rarity], key)
			T.expectTrue(reward > (Recipes.getPairCost(a, b) :: number), key .. " discovery should be worth it")
		end
	end)

	T.it("Gloop and unknown ids give no discovery reward", function()
		T.expectEqual(Recipes.getDiscoveryReward(Recipes.GLOOP), 0)
		T.expectEqual(Recipes.getDiscoveryReward("NotAResult"), 0)
	end)

	T.it("pair cost rejects invalid input", function()
		T.expectEqual(Recipes.getPairCost("Kitten", "Rocket"), 25)
		T.expectEqual(Recipes.getPairCost("Kitten", "Dragon"), nil)
		T.expectEqual(Recipes.getPairCost(nil, "Kitten"), nil)
	end)

	-- G16: progression must not open a coin loop.
	T.it("goals that buying can complete pay less than buying and selling for them loses", function()
		local Goals = require("../src/server/Goals")
		local RecipeBook = require("../src/server/RecipeBook")
		local Catalog = require("../src/shared/Catalog")
		-- Smallest loss of one bought mix that is sold again (optionally of one rarity).
		local function minLoss(rarity: string?): number
			local best = math.huge
			for _, a in Catalog.Ingredients do
				for _, b in Catalog.Ingredients do
					local resultId = RecipeBook.mix(a, b) :: string
					local info = Catalog.Results[resultId]
					if rarity == nil or (info and info.rarity == rarity) then
						local loss = (Recipes.getPairCost(a, b) :: number) - RecipeBook.getSellValue(resultId)
						best = math.min(best, loss)
					end
				end
			end
			return best
		end
		-- One bought mix that is sold again moves a mix, a sell and a rarity goal at the same time
		-- (one goal per kind can be active), so their coins per step together must stay under the
		-- loss of that round (G16b: separately each was fine, together they made a loop).
		-- New-player steps only come in the first three mixes, so they are left out.
		local perStep: { [string]: number } = {}
		for _, t in Goals.templates() do
			if not t.newPlayer then
				local key = if t.kind == "rarity" then "rarity." .. tostring(t.param) else t.kind
				perStep[key] = math.max(perStep[key] or 0, t.coins / t.target)
			end
		end
		local base = (perStep.mix or 0) + (perStep.sell or 0)
		T.expectTrue(base < minLoss(nil), "mix + sell goals pay " .. base .. " per round, it loses " .. minLoss(nil))
		for _, rarity in { "Rare", "Epic" } do
			local pay = base + (perStep["rarity." .. rarity] or 0)
			T.expectTrue(pay < minLoss(rarity), rarity .. " round pays " .. pay .. ", loses " .. minLoss(rarity))
		end
	end)

	T.it("level coins are finite and upgrades only cost coins", function()
		local Progression = require("../src/shared/Progression")
		local total = 0
		for level = 2, Progression.MAX_LEVEL do
			total += Progression.levelCoins(level)
		end
		T.expectTrue(total < 10000, "all level rewards together: " .. total)
		for kind, u in Progression.UPGRADES :: any do
			for tier, price in u.prices do
				T.expectTrue(price > 0, kind .. " tier " .. tier)
				if tier > 1 then
					T.expectTrue(price > u.prices[tier - 1], kind .. " prices rise")
				end
			end
		end
	end)
end)
