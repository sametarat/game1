local T = require("./TestLib")
local Recipes = require("../src/shared/Recipes")

return T.describe("Recipes", function()
	T.it("has 10 ingredients, each with info", function()
		T.expectEqual(#Recipes.Ingredients, 10)
		for _, id in Recipes.Ingredients do
			local info = Recipes.IngredientInfo[id]
			T.expectTrue(info, "missing info for " .. id)
			T.expectTrue(info.price > 0, "price for " .. id)
			T.expectEqual(#info.color, 3, "color for " .. id)
		end
	end)

	T.it("has exactly 30 recipes with unique results", function()
		T.expectEqual(Recipes.getRecipeCount(), 30)
		local seen = {}
		for _, key in Recipes.getRecipeKeys() do
			local resultId = Recipes.getResultForKey(key)
			T.expectTrue(resultId, "no result for " .. key)
			T.expectTrue(resultId ~= Recipes.GLOOP, "Gloop must not be a recipe")
			T.expectTrue(not seen[resultId], "duplicate result " .. tostring(resultId))
			seen[resultId] = true
		end
	end)

	T.it("every result has valid metadata", function()
		for id, info in Recipes.Results do
			T.expectTrue(info.kind == "Pet" or info.kind == "Gear", "kind for " .. id)
			T.expectTrue(info.sellValue > 0, "sellValue for " .. id)
			T.expectTrue(Recipes.isIngredient(info.visual.base), "visual base for " .. id)
		end
	end)

	T.it("makes order-independent keys", function()
		T.expectEqual(Recipes.makeKey("Rocket", "Cat"), "Cat+Rocket")
		T.expectEqual(Recipes.makeKey("Cat", "Rocket"), "Cat+Rocket")
		T.expectEqual(Recipes.makeKey("Cat", "Cat"), "Cat+Cat")
	end)

	T.it("mixes known recipes in either order", function()
		local r1, k1 = Recipes.mix("Cat", "Rocket")
		local r2, k2 = Recipes.mix("Rocket", "Cat")
		T.expectEqual(r1, "AstroCat")
		T.expectEqual(r2, "AstroCat")
		T.expectEqual(k1, "Cat+Rocket")
		T.expectEqual(k2, k1)
		T.expectEqual((Recipes.mix("Cat", "Cat")), "MegaCat")
	end)

	T.it("returns Gloop for valid but unknown pairs", function()
		local r, k = Recipes.mix("Banana", "Volcano")
		T.expectEqual(r, Recipes.GLOOP)
		T.expectEqual(k, nil)
		T.expectEqual((Recipes.mix("Ice", "Ice")), Recipes.GLOOP)
		T.expectTrue(Recipes.Results[Recipes.GLOOP].sellValue < Recipes.Results.PizzaCat.sellValue)
	end)

	T.it("rejects invalid input (untrusted client data)", function()
		local bad: { any } = { nil, 1, true, {}, "", "cat", "Dragon", "Cat+Rocket", "Gloop" }
		for i = 1, 9 do
			local v = bad[i]
			local r, k = Recipes.mix(v, "Cat")
			T.expectEqual(r, nil, "mix(" .. tostring(v) .. ", Cat)")
			T.expectEqual(k, nil)
			T.expectEqual((Recipes.mix("Cat", v)), nil)
			T.expectEqual(Recipes.makeKey(v, "Cat"), nil)
		end
	end)

	T.it("validates recipe keys", function()
		T.expectTrue(Recipes.isRecipeKey("Cat+Rocket"))
		T.expectTrue(not Recipes.isRecipeKey("Rocket+Cat"))
		T.expectTrue(not Recipes.isRecipeKey("Banana+Volcano"))
		T.expectTrue(not Recipes.isRecipeKey(42))
	end)

	T.it("computes completion percent and ignores junk entries", function()
		T.expectEqual(Recipes.getCompletionPercent({}), 0)
		local all = {}
		for _, key in Recipes.getRecipeKeys() do
			all[key] = true
		end
		T.expectEqual(Recipes.getCompletionPercent(all), 100)
		T.expectEqual(
			Recipes.getCompletionPercent({ ["Cat+Rocket"] = true, ["Cat+Pizza"] = true, ["Cat+Ghost"] = true }),
			10
		)
		T.expectEqual(
			Recipes.getCompletionPercent({ ["Banana+Volcano"] = true, Fake = true, ["Cat+Rocket"] = false }),
			0
		)
	end)

	T.it("returns a copy of recipe keys", function()
		local keys = Recipes.getRecipeKeys()
		table.clear(keys)
		T.expectEqual(#Recipes.getRecipeKeys(), 30)
	end)
end)
