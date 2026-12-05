local T = require("./TestLib")
local Recipes = require("./Recipes")
local Catalog = require("../src/shared/Catalog")

-- The G10g recipe table, as the user approved it (order of a pair does not matter).
local EXPECTED = {
	{ "Slime", "Glitter", "GalaxySlime", "Pet", "Rare" },
	{ "Plushie", "DinoEgg", "PlushDino", "Pet", "Common" },
	{ "Shark", "Rocket", "JetShark", "Pet", "Epic" },
	{ "BubbleTea", "Squishy", "BobaSquishy", "Pet", "Common" },
	{ "Rainbow", "Kitten", "RainbowKitty", "Pet", "Rare" },
	{ "Kitten", "Slime", "GooKitty", "Pet", "Common" },
	{ "Kitten", "Plushie", "PlushKitty", "Pet", "Common" },
	{ "Kitten", "Shark", "SharkCat", "Pet", "Rare" },
	{ "Kitten", "Rocket", "AstroKitty", "Pet", "Rare" },
	{ "Kitten", "DinoEgg", "DinoKitty", "Pet", "Common" },
	{ "Kitten", "BubbleTea", "BobaCat", "Pet", "Common" },
	{ "DinoEgg", "Rocket", "RocketRex", "Pet", "Epic" },
	{ "DinoEgg", "Rainbow", "RainbowRaptor", "Pet", "Epic" },
	{ "DinoEgg", "Shark", "Megalodon", "Pet", "Epic" },
	{ "DinoEgg", "Glitter", "CrystalDragon", "Pet", "Epic" },
	{ "DinoEgg", "Squishy", "DinoSquishy", "Pet", "Common" },
	{ "Shark", "Slime", "SlimeShark", "Pet", "Rare" },
	{ "Shark", "Plushie", "PlushShark", "Pet", "Common" },
	{ "Shark", "Rainbow", "RainbowShark", "Pet", "Rare" },
	{ "Slime", "Rainbow", "RainbowSlime", "Gear", "Common" },
	{ "Slime", "Squishy", "SquishBall", "Gear", "Common" },
	{ "Slime", "BubbleTea", "SlimeBoba", "Gear", "Common" },
	{ "Glitter", "Rainbow", "Unicorn", "Pet", "Epic" },
	{ "Glitter", "Plushie", "SparkleBear", "Pet", "Rare" },
	{ "Glitter", "Rocket", "Firework", "Gear", "Rare" },
	{ "Glitter", "BubbleTea", "GlitterBoba", "Gear", "Common" },
	{ "Rainbow", "Rocket", "RainbowJet", "Gear", "Rare" },
	{ "Rainbow", "BubbleTea", "RainbowBoba", "Gear", "Common" },
	{ "Squishy", "Plushie", "MochiBun", "Pet", "Common" },
	{ "Rocket", "Plushie", "Teddynaut", "Pet", "Rare" },
	-- Special elements from the Hidden Discovery Spots, two recipes each.
	{ "Kitten", "Pearl", "PearlKitty", "Pet", "Rare" },
	{ "Squishy", "Pearl", "PearlMochi", "Pet", "Common" },
	{ "Plushie", "RainbowDust", "DreamBear", "Pet", "Rare" },
	{ "Rocket", "RainbowDust", "PrismRocket", "Gear", "Rare" },
	{ "DinoEgg", "LavaCrystal", "EmberDragon", "Pet", "Epic" },
	{ "BubbleTea", "LavaCrystal", "LavaBoba", "Gear", "Common" },
	{ "Slime", "SlimeCore", "SlimeKing", "Pet", "Epic" },
	{ "Glitter", "SlimeCore", "GlowGoo", "Gear", "Rare" },
	{ "Kitten", "CloudPuff", "CloudKitty", "Pet", "Rare" },
	{ "BubbleTea", "CloudPuff", "CloudBoba", "Gear", "Common" },
	-- Winter Mix (G18e), with the Snowflake event ingredient.
	{ "Kitten", "Snowflake", "SnowKitty", "Pet", "Common" },
	{ "BubbleTea", "Snowflake", "HotCocoa", "Gear", "Common" },
	{ "Shark", "Snowflake", "IceShark", "Pet", "Rare" },
	{ "DinoEgg", "Snowflake", "FrostDragon", "Pet", "Epic" },
	-- The secret winter recipe (G18j).
	{ "Carrot", "Coal", "SnowBuddy", "Pet", "Epic" },
}

return T.describe("Recipes", function()
	T.it("has the 10 trend ingredients, each with info", function()
		T.expectEqual(#Recipes.Ingredients, 10)
		local wanted = { "Slime", "Squishy", "Glitter", "Plushie", "BubbleTea", "Kitten", "Shark", "Rainbow" }
		table.insert(wanted, "DinoEgg")
		table.insert(wanted, "Rocket")
		for _, id in wanted do
			local info = Recipes.IngredientInfo[id]
			T.expectTrue(info, "missing info for " .. id)
			T.expectTrue(info.price > 0, "price for " .. id)
			T.expectEqual(#info.color, 3, "color for " .. id)
			T.expectTrue(table.find(Recipes.Ingredients, id) ~= nil, id .. " not listed")
		end
	end)

	T.it("keeps the old price tiers", function()
		local prices = {}
		for _, id in Recipes.Ingredients do
			table.insert(prices, Recipes.IngredientInfo[id].price)
		end
		table.sort(prices)
		T.expectEqual(table.concat(prices, ","), "5,8,8,8,10,10,15,15,20,20")
	end)

	T.it("matches the approved table exactly, in either order", function()
		T.expectEqual(Recipes.getRecipeCount(), 45) -- 30 + 10 element + 4 winter + 1 secret winter
		for _, row in EXPECTED do
			T.expectEqual((Recipes.mix(row[1], row[2])), row[3], row[1] .. "+" .. row[2])
			T.expectEqual((Recipes.mix(row[2], row[1])), row[3], row[2] .. "+" .. row[1])
			local info = Recipes.Results[row[3]]
			T.expectEqual(info.kind, row[4], row[3])
			T.expectEqual(info.rarity, row[5], row[3])
		end
	end)

	T.it("all 45 pairs are defined: 30 recipes and 15 Gloop", function()
		local recipes, gloop = 0, 0
		for i, a in Recipes.Ingredients do
			for j = i + 1, #Recipes.Ingredients do
				local r = Recipes.mix(a, Recipes.Ingredients[j])
				if r == Recipes.GLOOP then
					gloop += 1
				else
					T.expectTrue(Recipes.Results[r], "unknown result " .. tostring(r))
					recipes += 1
				end
			end
		end
		T.expectEqual(recipes, 30)
		T.expectEqual(gloop, 15)
		for _, id in Recipes.Ingredients do
			T.expectEqual((Recipes.mix(id, id)), Recipes.GLOOP, "double " .. id)
		end
	end)

	T.it("has 19 Common, 16 Rare and 10 Epic results, all unique", function()
		local counts = { Common = 0, Rare = 0, Epic = 0 }
		local seen = {}
		for _, key in Recipes.getRecipeKeys() do
			local resultId = Recipes.getResultForKey(key) :: string
			T.expectTrue(not seen[resultId], "duplicate result " .. resultId)
			seen[resultId] = true
			counts[Recipes.Results[resultId].rarity] += 1
		end
		T.expectEqual(counts.Common, 19)
		T.expectEqual(counts.Rare, 16)
		T.expectEqual(counts.Epic, 10)
		local total = 0
		for id in Recipes.Results do
			if id ~= Recipes.GLOOP then
				total += 1
				T.expectTrue(seen[id], id .. " is not made by any recipe")
			end
		end
		T.expectEqual(total, 45)
	end)

	T.it("every result has valid metadata and a two-shape placeholder visual", function()
		for id, info in Recipes.Results do
			T.expectTrue(info.kind == "Pet" or info.kind == "Gear", "kind for " .. id)
			T.expectTrue(Recipes.getSellValue(id) > 0, "sellValue for " .. id)
			T.expectTrue(Recipes.isIngredient(info.visual.base), "visual base for " .. id)
			if id ~= Recipes.GLOOP then
				T.expectTrue(Recipes.isIngredient(info.visual.extra), "visual extra for " .. id)
				local a, b = info.visual.base, info.visual.extra :: string
				T.expectEqual((Recipes.mix(a, b)), id, id .. " visual uses its own ingredients")
			end
		end
	end)

	T.it("makes order-independent keys", function()
		T.expectEqual(Recipes.makeKey("Rocket", "Kitten"), "Kitten+Rocket")
		T.expectEqual(Recipes.makeKey("Kitten", "Rocket"), "Kitten+Rocket")
		T.expectEqual(Recipes.makeKey("Kitten", "Kitten"), "Kitten+Kitten")
	end)

	T.it("returns Gloop for valid but unknown pairs", function()
		local r, k = Recipes.mix("BubbleTea", "DinoEgg")
		T.expectEqual(r, Recipes.GLOOP)
		T.expectEqual(k, nil)
		T.expectTrue(Recipes.getSellValue(Recipes.GLOOP) < Recipes.getSellValue("PlushKitty"))
	end)

	T.it("rejects invalid input (untrusted client data)", function()
		local bad: { any } = { nil, 1, true, {}, "", "kitten", "Dragon", "Kitten+Rocket", "Gloop", "Cat", "Pizza" }
		for i = 1, 11 do
			local v = bad[i]
			local r, k = Recipes.mix(v, "Kitten")
			T.expectEqual(r, nil, "mix(" .. tostring(v) .. ", Kitten)")
			T.expectEqual(k, nil)
			T.expectEqual((Recipes.mix("Kitten", v)), nil)
			T.expectEqual(Recipes.makeKey(v, "Kitten"), nil)
		end
	end)

	T.it("validates recipe keys", function()
		T.expectTrue(Recipes.isRecipeKey("Kitten+Rocket"))
		T.expectTrue(not Recipes.isRecipeKey("Rocket+Kitten"))
		T.expectTrue(not Recipes.isRecipeKey("BubbleTea+DinoEgg"))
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
			Recipes.getCompletionPercent({
				["Kitten+Rocket"] = true,
				["Kitten+Plushie"] = true,
				["Kitten+Shark"] = true,
			}),
			6 -- 3 of 45
		)
		T.expectEqual(
			Recipes.getCompletionPercent({ ["BubbleTea+DinoEgg"] = true, Fake = true, ["Kitten+Rocket"] = false }),
			0
		)
	end)

	T.it("returns a copy of recipe keys", function()
		local keys = Recipes.getRecipeKeys()
		table.clear(keys)
		T.expectEqual(#Recipes.getRecipeKeys(), 45)
	end)

	T.it("every special element has at least 2 recipes and a catalyst mark, and is never sold", function()
		T.expectEqual(#Recipes.Elements, 5)
		for _, id in Recipes.Elements do
			local info = Recipes.IngredientInfo[id]
			T.expectTrue(info.secret == true, id .. " secret")
			T.expectTrue(type(info.catalyst) == "string", id .. " catalyst")
			T.expectTrue(table.find(Recipes.Ingredients, id) == nil, id .. " must not be in the shop list")
			T.expectTrue(not Recipes.isShopIngredient(id), id .. " is sold")
			T.expectTrue(#Recipes.getPartners(id) >= 2, id .. " has " .. #Recipes.getPartners(id) .. " recipes")
		end
		local catalysts = {}
		for _, id in Recipes.Elements do
			catalysts[Recipes.IngredientInfo[id].catalyst] = true
		end
		for _, c in { "Water", "Light", "Fire", "Nature", "Ice" } do
			T.expectTrue(catalysts[c], "no element for catalyst " .. c)
		end
		T.expectTrue(Recipes.isShopIngredient("Kitten"))
		T.expectEqual((Recipes.mix("Pearl", "CloudPuff")), Recipes.GLOOP)
	end)

	T.it("winter recipes are a bonus: never needed for every-recipe goals (G18e)", function()
		T.expectTrue(Recipes.isEventKey(Catalog.makeKey("Kitten", "Snowflake")))
		T.expectTrue(not Recipes.isEventKey("Kitten+Rocket"))
		T.expectEqual(Recipes.getPermanentCount(), 40)
		T.expectTrue(not Catalog.isShopIngredient("Snowflake"))
		T.expectTrue(Catalog.isEventResult("FrostDragon"))
		T.expectTrue(not Catalog.isEventResult("Unicorn"))
		local PlayerData = require("../src/server/PlayerData")
		local d = PlayerData.newTemplate()
		for _, key in Recipes.getRecipeKeys() do
			if not Recipes.isEventKey(key) then
				d.discovered[key] = true
			end
		end
		T.expectTrue(PlayerData.allFound(d), "all permanent recipes are enough")
		local a = PlayerData.achievementProgress(d)
		T.expectEqual(a.AllRecipes.have, a.AllRecipes.need)
		T.expectEqual(a.AllEpics.have, a.AllEpics.need)
	end)
end)
