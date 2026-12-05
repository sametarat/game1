local fs = require("@lune/fs")
local T = require("./TestLib")
local ContentPolicy = require("../src/shared/ContentPolicy")
local Strings = require("../src/shared/Strings")
local Catalog = require("../src/shared/Catalog")

return T.describe("ContentPolicy", function()
	T.it("finds banned words in English and Turkish, as whole words", function()
		T.expectEqual(ContentPolicy.findBanned("Blood Kitty")[1], "blood")
		T.expectEqual(ContentPolicy.findBanned("Zombi Kedi", "tr")[1], "zombi")
		T.expectEqual(ContentPolicy.findBanned("ŞARAP Şişesi", "tr")[1], "şarap")
		-- Parts of harmless words do not count.
		T.expectEqual(#ContentPolicy.findBanned("Glass Wings"), 0)
		T.expectEqual(#ContentPolicy.findBanned("Kanatlı Kedi", "tr"), 0)
		T.expectEqual(#ContentPolicy.findBanned("Betty the Bunny"), 0)
	end)

	T.it("a banned name added to the tables turns the scan red", function()
		local texts = table.clone(Strings.Tables.en)
		texts["result.TestOnly"] = "Vodka Dragon"
		local problems = ContentPolicy.scan(texts, "en")
		T.expectEqual(#problems, 1)
		T.expectEqual(problems[1], "result.TestOnly: vodka")
	end)

	T.it("every text in the game passes, in every language", function()
		for locale, texts in Strings.Tables do
			T.expectEqual(table.concat(ContentPolicy.scan(texts, locale), ", "), "")
		end
	end)

	T.it("the player-text filter fails closed", function()
		T.expectEqual(ContentPolicy.safeText(true, "Ayla"), "Ayla")
		T.expectEqual(ContentPolicy.safeText(false, "Ayla"), ContentPolicy.FALLBACK_NAME)
		T.expectEqual(ContentPolicy.safeText(true, "   "), ContentPolicy.FALLBACK_NAME)
		T.expectEqual(ContentPolicy.safeText(true, nil), ContentPolicy.FALLBACK_NAME)
		T.expectEqual(ContentPolicy.safeText(false, "error text"), ContentPolicy.FALLBACK_NAME)
	end)

	T.it("no player name or text reaches other players without the filter", function()
		-- Player names may only be read inside TextFilter; everything else uses TextFilter.playerName.
		local bad = {}
		for _, name in fs.readDir("src/server") do
			if name ~= "TextFilter.luau" and string.match(name, "%.luau$") then
				local source = fs.readFile("src/server/" .. name)
				if string.find(source, "DisplayName", 1, true) or string.find(source, "player.Name", 1, true) then
					table.insert(bad, name)
				end
			end
		end
		T.expectEqual(table.concat(bad, ", "), "")
	end)

	T.it("item and ingredient ids pass too", function()
		local ids = {}
		for id in Catalog.Results do
			ids["result " .. id] = (string.gsub(id, "(%l)(%u)", "%1 %2"))
		end
		for _, id in Catalog.allIngredients() do
			ids["ingredient " .. id] = (string.gsub(id, "(%l)(%u)", "%1 %2"))
		end
		T.expectEqual(table.concat(ContentPolicy.scan(ids, "en"), ", "), "")
	end)
end)
