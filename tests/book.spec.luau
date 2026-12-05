local T = require("./TestLib")
local Catalog = require("../src/shared/Catalog")

return T.describe("Discovery Book entries (client side)", function()
	T.it("shows only ??? boxes when nothing is found", function()
		local entries = Catalog.getBookEntries({}, 30)
		T.expectEqual(#entries, 30)
		for _, e in entries do
			T.expectTrue(not e.found)
			T.expectEqual(e.resultId, nil)
			T.expectEqual(e.a, nil)
		end
	end)

	T.it("shows discovered recipes first (sorted), then fills the rest with ???", function()
		local entries =
			Catalog.getBookEntries({ ["Kitten+Rocket"] = "AstroKitty", ["BubbleTea+Kitten"] = "BobaCat" }, 30)
		T.expectEqual(#entries, 30)
		T.expectEqual(entries[1].key, "BubbleTea+Kitten")
		T.expectEqual(entries[1].resultId, "BobaCat")
		T.expectEqual(entries[2].resultId, "AstroKitty")
		T.expectEqual(entries[2].a, "Kitten")
		T.expectEqual(entries[2].b, "Rocket")
		-- Hidden entries carry a silhouette of a result not found yet, never a found one.
		local seen = {}
		-- The last unfound card is the locked secret winter card (G18j), with no silhouette.
		T.expectTrue(entries[#entries].secretCard == true)
		T.expectEqual(entries[#entries].silhouetteId, nil)
		for i = 3, #entries - 1 do
			local id = entries[i].silhouetteId
			T.expectTrue(id ~= nil, "entry " .. i .. " has no silhouette")
			T.expectTrue(id ~= "AstroKitty" and id ~= "BobaCat" and id ~= "Gloop", "silhouette of a found result")
			T.expectTrue(not seen[id], "duplicate silhouette " .. tostring(id))
			seen[id] = true
		end
		T.expectTrue(not entries[3].found)
	end)

	T.it("ignores junk sent to it", function()
		local entries = Catalog.getBookEntries(
			{ ["Rocket+Kitten"] = "AstroKitty", Junk = "AstroKitty", ["Kitten+Rainbow"] = "Nope" },
			5
		)
		T.expectEqual(#entries, 5)
		for _, e in entries do
			T.expectTrue(not e.found)
		end
	end)

	T.it("parses pair keys strictly", function()
		local a, b = Catalog.parseKey("Kitten+Rocket")
		T.expectEqual(a, "Kitten")
		T.expectEqual(b, "Rocket")
		T.expectEqual((Catalog.parseKey("Rocket+Kitten")), nil) -- not sorted
		T.expectEqual((Catalog.parseKey("Kitten+Dragon")), nil)
		T.expectEqual((Catalog.parseKey(5)), nil)
	end)

	T.it("the secret winter card stays a locked card until the Snow Buddy is found (G18j)", function()
		local entries = Catalog.getBookEntries({}, 45)
		local secret = 0
		for _, e in entries do
			if e.secretCard then
				secret += 1
			end
			T.expectTrue(e.silhouetteId ~= Catalog.SECRET_CARD, "no silhouette gives it away")
		end
		T.expectEqual(secret, 1)
		local found = Catalog.getBookEntries({ ["Carrot+Coal"] = "SnowBuddy" }, 45)
		for _, e in found do
			T.expectTrue(not e.secretCard)
		end
		T.expectEqual(found[1].resultId, "SnowBuddy")
	end)
end)
