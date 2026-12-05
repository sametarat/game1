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
end)
