local T = require("./TestLib")
local Recipes = require("../src/shared/Recipes")

return T.describe("Discovery Book entries", function()
	T.it("lists all 30 recipes as ??? when nothing is found", function()
		local entries = Recipes.getBookEntries({})
		T.expectEqual(#entries, 30)
		for _, e in entries do
			T.expectTrue(not e.found)
			T.expectEqual(e.displayName, "???")
			T.expectEqual(e.ingredients, "? + ?")
			T.expectEqual(e.resultId, nil)
		end
	end)

	T.it("reveals only discovered recipes, in a stable order", function()
		local entries = Recipes.getBookEntries({ ["Cat+Rocket"] = true, ["Banana+Volcano"] = true })
		local found = 0
		for _, e in entries do
			if e.found then
				found += 1
				T.expectEqual(e.key, "Cat+Rocket")
				T.expectEqual(e.displayName, "Astro Cat")
				T.expectEqual(e.ingredients, "Cat + Rocket")
			end
		end
		T.expectEqual(found, 1)
		T.expectEqual(Recipes.getBookEntries({})[1].key, Recipes.getRecipeKeys()[1])
	end)
end)
