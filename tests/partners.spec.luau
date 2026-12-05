local T = require("./TestLib")
local Recipes = require("./Recipes")

return T.describe("Recipe partners and beginner recipe", function()
	T.it("every ingredient has an emoji icon", function()
		for _, id in Recipes.Ingredients do
			local icon = Recipes.IngredientInfo[id].icon
			T.expectTrue(type(icon) == "string" and #icon > 0, id .. " has no icon")
		end
	end)

	T.it("partners are exactly the ingredients that form a recipe", function()
		local partners = Recipes.getPartners("Kitten")
		T.expectTrue(table.find(partners, "Rocket") ~= nil)
		T.expectTrue(table.find(partners, "Kitten") == nil, "doubles are never recipes")
		for _, p in partners do
			T.expectTrue(Recipes.isRecipeKey(Recipes.makeKey("Kitten", p)))
		end
		T.expectEqual(#Recipes.getPartners("Dragon"), 0)
	end)

	T.it("every ingredient has at least one partner", function()
		for _, id in Recipes.Ingredients do
			T.expectTrue(#Recipes.getPartners(id) > 0, id .. " has no recipe")
		end
	end)

	T.it("beginner recipe exists for every non-recipe pair and contains the first ingredient", function()
		for _, a in Recipes.Ingredients do
			for _, b in Recipes.Ingredients do
				local resultId, key = Recipes.getBeginnerRecipe(a, b)
				if Recipes.isRecipeKey(Recipes.makeKey(a, b)) then
					T.expectEqual(resultId, nil)
				else
					T.expectTrue(resultId and key, a .. "+" .. b .. " has no beginner recipe")
					T.expectTrue(string.find(key :: string, a, 1, true) ~= nil)
				end
			end
		end
		T.expectEqual((Recipes.getBeginnerRecipe("Kitten", "Dragon")), nil)
	end)
end)
