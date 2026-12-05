local T = require("./TestLib")
local BoutiqueCards = require("../src/shared/BoutiqueCards")
local Products = require("../src/shared/Products")

local function state(extra: any?): any
	local s = { coins = 600, owned = {}, wearing = {}, achievements = { AllRecipes = { have = 3, need = 40 } } }
	for k, v in extra or {} do
		s[k] = v
	end
	return s
end

return T.describe("Boutique cards (G12)", function()
	T.it("Robux items without a product id say 'coming soon', never a buy button", function()
		local card = BoutiqueCards.card(Products.get("GalaxyHat") :: any, state(), {})
		T.expectEqual(card.status, "soon")
		local live = BoutiqueCards.card(Products.get("GalaxyHat") :: any, state(), { GalaxyHat = 123 })
		T.expectEqual(live.status, "buy")
		T.expectEqual(live.price, 29)
	end)

	T.it("owned and worn items are marked; achievements are locked with progress, never for sale", function()
		local s = state({ owned = { PlainCap = true, RedCape = true }, wearing = { Back = "RedCape" } })
		T.expectEqual(BoutiqueCards.card(Products.get("PlainCap") :: any, s, {}).status, "owned")
		T.expectEqual(BoutiqueCards.card(Products.get("RedCape") :: any, s, {}).status, "worn")
		local crown = BoutiqueCards.card(Products.get("ExplorerCrown") :: any, s, {})
		T.expectEqual(crown.status, "locked")
		T.expectEqual((crown.progress :: any).have, 3)
		T.expectEqual(BoutiqueCards.card(Products.get("StarHat") :: any, s, {}).affordable, false)
		T.expectEqual(BoutiqueCards.card(Products.get("PlainCap") :: any, state({}), {}).affordable, true)
	end)

	T.it("the set offer: real sum, only with no pieces owned", function()
		local ids = { GalaxySet = 9 }
		local offer = BoutiqueCards.setOffer("Galaxy", {}, ids)
		T.expectEqual(offer.status, "deal")
		T.expectEqual(offer.sum, 265)
		T.expectEqual(offer.price, 179)
		T.expectEqual(BoutiqueCards.setOffer("Galaxy", { GalaxyHat = true }, ids).status, "partly")
		local all = {}
		for _, item in Products.setItems("Galaxy") do
			all[item.id] = true
		end
		T.expectEqual(BoutiqueCards.setOffer("Galaxy", all, ids).status, "owned")
		T.expectEqual(BoutiqueCards.setOffer("Slime", {}, ids).status, "soon")
	end)

	T.it("tabs cover every active item; mix-only slots are never sold", function()
		local seen = {}
		for _, tab in BoutiqueCards.TABS do
			for _, item in BoutiqueCards.itemsFor(tab) do
				seen[item.id] = true
			end
		end
		for _, item in Products.Items do
			T.expectEqual(seen[item.id] == true, item.active, item.id)
		end
		T.expectEqual(#BoutiqueCards.itemsFor("Follower"), 0)
		T.expectEqual(#BoutiqueCards.itemsFor("Hand"), 0)
	end)

	T.it("strip: owned boutique items, then pets before gear; no Gloop, no ingredients", function()
		local list = BoutiqueCards.wearables(
			{ RedCape = true },
			{ Firework = 1, PlushShark = 2, Gloop = 4, SharkCat = 0 }
		)
		T.expectEqual(table.concat(list, ","), "RedCape,PlushShark,Firework")
	end)

	T.it("dragging lights only the fitting slot", function()
		local h = BoutiqueCards.slotHighlight("PlushShark")
		T.expectEqual(h.Follower, "fit")
		T.expectEqual(h.Hat, "fade")
		T.expectEqual(BoutiqueCards.slotHighlight(nil).Hat, "normal")
	end)
end)
