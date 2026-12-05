-- The recipe table must stay on the server: nothing the client can load may contain it.
local fs = require("@lune/fs")
local T = require("./TestLib")
local Catalog = require("../src/shared/Catalog")
local RecipeBook = require("./Recipes")
local PlayerData = require("../src/server/PlayerData")

local function readAll(dir: string, out: { string })
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			readAll(path, out)
		elseif string.match(name, "%.luau$") then
			table.insert(out, fs.readFile(path))
		end
	end
	return out
end

return T.describe("Recipe secrecy", function()
	T.it("Catalog exposes no recipe lookup", function()
		for _, name in { "mix", "getResultForKey", "isRecipeKey", "getRecipeKeys", "getPartners", "getSellValue" } do
			T.expectEqual((Catalog :: any)[name], nil, "Catalog." .. name)
		end
		for id, info in Catalog.Results do
			T.expectEqual((info :: any).sellValue, nil, id .. " leaks a recipe-derived sell value")
		end
	end)

	T.it("no shared or client file mentions a recipe pair next to its result", function()
		local sources = readAll("src/shared", readAll("src/client", {}))
		local joined = table.concat(sources, "\n")
		for _, key in RecipeBook.getRecipeKeys() do
			local a, b = Catalog.parseKey(key)
			local resultId = RecipeBook.getResultForKey(key) :: string
			-- The server's RECIPE_LIST style: { "A", "B", "Result" }
			for _, pattern in
				{
					string.format('"%s", "%s", "%s"', a, b, resultId),
					string.format('"%s", "%s", "%s"', b, a, resultId),
				}
			do
				T.expectTrue(string.find(joined, pattern, 1, true) == nil, "client-visible code contains " .. pattern)
			end
		end
	end)

	T.it("client state reveals only the player's own discoveries", function()
		local d = PlayerData.newTemplate()
		d.discovered["Kitten+Rocket"] = true
		d.stats.totalMixes = 3
		local s = PlayerData.toClientState(d, 0)
		local count = 0
		for key, resultId in s.discovered do
			count += 1
			T.expectEqual(key, "Kitten+Rocket")
			T.expectEqual(resultId, "AstroKitty")
		end
		T.expectEqual(count, 1)
		T.expectEqual(s.recipeCount, 40)
		T.expectEqual(#s.guidePartners, 0, "no hints after the tutorial")
	end)

	T.it("tutorial hint only before the first brew, only for the first bag item", function()
		local d = PlayerData.newTemplate()
		d.inventory = { "Kitten" }
		local s = PlayerData.toClientState(d, 0)
		T.expectTrue(#s.guidePartners > 0)
		for _, p in s.guidePartners do
			T.expectTrue(RecipeBook.isRecipeKey(Catalog.makeKey("Kitten", p)))
		end
	end)

	T.it("sell values are sent only for owned results", function()
		local d = PlayerData.newTemplate()
		d.collection.PlushKitty = 1
		local s = PlayerData.toClientState(d, 0)
		T.expectEqual(s.sellValues.PlushKitty, RecipeBook.getSellValue("PlushKitty"))
		T.expectEqual(s.sellValues.AstroKitty, nil)
	end)
end)
