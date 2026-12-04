local T = require("./TestLib")
local Catalog = require("../src/shared/Catalog")

return T.describe("Discovery Book entries (client side)", function()
	T.it("shows only ??? boxes when nothing is found", function()
		local entries = Catalog.getBookEntries({}, 30)
		T.expectEqual(#entries, 30)
		for _, e in entries do
			T.expectTrue(not e.found)
			T.expectEqual(e.displayName, "???")
			T.expectEqual(e.ingredients, "? + ?")
			T.expectEqual(e.resultId, nil)
		end
	end)

	T.it("shows discovered recipes first (sorted), then fills the rest with ???", function()
		local entries = Catalog.getBookEntries({ ["Cat+Rocket"] = "AstroCat", ["Banana+Cat"] = "BananaCat" }, 30)
		T.expectEqual(#entries, 30)
		T.expectEqual(entries[1].key, "Banana+Cat")
		T.expectEqual(entries[1].displayName, "Banana Cat")
		T.expectEqual(entries[2].displayName, "Astro Cat")
		T.expectEqual(entries[2].ingredients, "Cat + Rocket")
		T.expectTrue(not entries[3].found)
	end)

	T.it("ignores junk sent to it", function()
		local entries =
			Catalog.getBookEntries({ ["Rocket+Cat"] = "AstroCat", Junk = "AstroCat", ["Cat+Ice"] = "Nope" }, 5)
		T.expectEqual(#entries, 5)
		for _, e in entries do
			T.expectTrue(not e.found)
		end
	end)

	T.it("parses pair keys strictly", function()
		local a, b = Catalog.parseKey("Cat+Rocket")
		T.expectEqual(a, "Cat")
		T.expectEqual(b, "Rocket")
		T.expectEqual((Catalog.parseKey("Rocket+Cat")), nil) -- not sorted
		T.expectEqual((Catalog.parseKey("Cat+Dragon")), nil)
		T.expectEqual((Catalog.parseKey(5)), nil)
	end)
end)
