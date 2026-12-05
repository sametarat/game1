local T = require("./TestLib")
local Products = require("../src/shared/Products")
local Slots = require("../src/shared/Slots")
local Config = require("../src/shared/Config")
local Catalog = require("../src/shared/Catalog")
local Strings = require("../src/shared/Strings")

return T.describe("Boutique products and slots (G12)", function()
	T.it("4 Robux sets x 5 pieces at the agreed prices; the set is a real, stated saving", function()
		local robux = 0
		for _, item in Products.Items do
			if item.priceType == "robux" then
				robux += 1
				T.expectEqual(item.price, Products.PIECE_PRICES[item.slot])
			end
		end
		T.expectEqual(robux, 20) -- Galaxy, Rainbow, Slime and the Winter Mix Frost set (G18f)
		for _, set in Products.SETS do
			local pieces = Products.setItems(set)
			T.expectEqual(#pieces, 5)
			T.expectEqual(Products.setSum(set), 265)
			T.expectTrue(Products.SET_PRICE < Products.setSum(set), set .. " set is not cheaper")
		end
		T.expectEqual(Products.SET_PRICE, 179)
	end)

	T.it("at least 8 plain coin items, 500-3000 coins, every boutique slot covered", function()
		local count, slots = 0, {}
		for _, item in Products.Items do
			if item.priceType == "coin" then
				count += 1
				T.expectTrue(item.price >= 500 and item.price <= 3000, item.id)
				T.expectEqual(item.set, nil)
				T.expectEqual(#item.look.colors, 1, item.id .. " is not plain")
				slots[item.slot] = true
			end
		end
		T.expectTrue(count >= 8)
		for _, slot in Products.SET_PIECES do
			T.expectTrue(slots[slot], "no coin item for " .. slot)
		end
	end)

	T.it("achievement rewards cannot be bought and say how they are earned", function()
		local found = 0
		for _, item in Products.Items do
			if item.priceType == "achievement" then
				found += 1
				T.expectEqual(item.price, 0)
				T.expectTrue(Products.ACHIEVEMENTS[item.achievement :: string] ~= nil, item.id)
				T.expectEqual(Products.ACHIEVEMENTS[item.achievement :: string].item, item.id)
				T.expectEqual(Config.ProductIds[item.id], nil, item.id .. " has a Robux product")
				T.expectTrue(Strings.Tables.en["achievement." .. item.achievement :: string] ~= nil)
			end
		end
		T.expectEqual(found, 8) -- + the daily gift hat (G18d), 3 winter path items (G18f), the scarf (G18j)
	end)

	T.it("every Robux product has a Config id slot; nothing else does", function()
		local keys = Products.robuxProductKeys()
		T.expectEqual(#keys, 20 + 4 + 1)
		local seen = {}
		for _, key in keys do
			T.expectTrue(Config.ProductIds[key] ~= nil, key)
			seen[key] = true
		end
		for key in Config.ProductIds do
			T.expectTrue(seen[key], "unknown product id key " .. key)
		end
		T.expectTrue(Config.GamePassIds[Products.QUICK_BREW.id] ~= nil)
	end)

	T.it("no slot sells pets or gear; mixing fills Follower and Hand", function()
		for _, item in Products.Items do
			T.expectTrue(not Slots.MIX_ONLY[item.slot], item.id)
			T.expectTrue(Slots.isSlot(item.slot), item.id)
			T.expectEqual(Slots.slotOf(item.id), item.slot)
		end
		T.expectEqual(Slots.slotOf("PlushShark"), "Follower")
		T.expectTrue(Slots.fits("PlushShark", "Follower"))
		T.expectTrue(not Slots.fits("PlushShark", "Hat"))
		T.expectTrue(not Slots.fits("GalaxyHat", "Back"))
		T.expectEqual(Slots.slotOf("Kitten"), nil) -- ingredient
		T.expectEqual(Slots.slotOf("Gloop"), "Follower") -- a (silly) pet; only never auto-equipped
		local gear
		for id, r in Catalog.Results do
			if r.kind == "Gear" then
				gear = id
				break
			end
		end
		T.expectEqual(Slots.slotOf(gear), "Hand")
		T.expectEqual(#Slots.ORDER, 7)
	end)

	T.it("every product and slot has a name in English and Turkish", function()
		for _, item in Products.Items do
			for _, lang in { "en", "tr" } do
				T.expectTrue(Strings.Tables[lang]["product." .. item.id] ~= nil, lang .. " " .. item.id)
			end
		end
		for _, slot in Slots.ORDER do
			T.expectTrue(Strings.Tables.tr["slot." .. slot] ~= nil, slot)
		end
		for _, set in Products.SETS do
			T.expectTrue(Strings.Tables.tr["set." .. set] ~= nil, set)
		end
	end)

	T.it("first launch sells exactly 8 Robux products: the Galaxy set, Quick Cauldron, the pack (G12e)", function()
		local keys = Products.activeRobuxKeys()
		table.sort(keys)
		T.expectEqual(
			table.concat(keys, ","),
			"GalaxyAura,GalaxyCape,GalaxyHat,GalaxyMix,GalaxySet,GalaxyTrail,IngredientPack,QuickBrew"
		)
		T.expectTrue(not Products.isActive("RainbowHat"))
		T.expectTrue(not Products.isActive("SlimeSet"))
		T.expectTrue(Products.isActive("PlainCap"))
		T.expectTrue(Products.isActive("ExplorerCrown"))
		T.expectTrue(not Products.isActive("Nope"))
	end)

	T.it("inactive items never show in the boutique; coin items and rewards always do", function()
		local BoutiqueCards = require("../src/shared/BoutiqueCards")
		for _, tab in BoutiqueCards.TABS do
			for _, item in BoutiqueCards.itemsFor(tab) do
				T.expectTrue(item.active, item.id)
				T.expectTrue(item.set == nil or item.set == "Galaxy", item.id)
			end
		end
		T.expectEqual(table.concat(BoutiqueCards.activeSets(), ","), "Galaxy")
		for _, item in Products.Items do
			if item.priceType ~= "robux" then
				T.expectTrue(item.active, item.id)
			end
		end
	end)

	T.it("an inactive item already owned is still worn; a paid receipt for it is still granted", function()
		local PlayerData = require("../src/server/PlayerData")
		local Receipts = require("../src/server/Receipts")
		local d = PlayerData.newTemplate()
		PlayerData.sanitize(d)
		T.expectEqual(select(2, PlayerData.wear(d, "Hat", "RainbowHat")), "NotOwned")
		T.expectTrue((Receipts.apply(d, "RainbowHat", "R-1")))
		T.expectTrue(d.owned.RainbowHat)
		T.expectTrue((PlayerData.wear(d, "Hat", "RainbowHat")))
		T.expectTrue((Receipts.apply(d, "SlimeSet", "R-2")))
		T.expectTrue(d.owned.SlimeMix)
		PlayerData.sanitize(d)
		T.expectEqual(d.wearing.Hat, "RainbowHat")
	end)

	T.it("Frost set: on sale only while Winter Mix runs, then off again (G18f)", function()
		local BoutiqueCards = require("../src/shared/BoutiqueCards")
		T.expectTrue(not Products.isActive("FrostSet"))
		T.expectTrue(not Products.isActive("FrostHat"))
		Products.setEventActive("WinterMix", true)
		T.expectTrue(Products.isActive("FrostSet"))
		T.expectTrue(Products.isActive("FrostHat"))
		T.expectTrue(table.find(BoutiqueCards.activeSets(), "Frost") ~= nil)
		T.expectTrue(table.find(Products.activeRobuxKeys(), "FrostSet") ~= nil)
		Products.setEventActive("OtherEvent", false)
		T.expectTrue(Products.isActive("FrostSet"))
		Products.setEventActive("WinterMix", false)
		T.expectTrue(not Products.isActive("FrostSet"))
		T.expectTrue(not Products.isActive("FrostCape"))
		T.expectEqual(table.concat(BoutiqueCards.activeSets(), ","), "Galaxy")
		T.expectEqual(Products.SET_PRICE, 179)
		T.expectEqual(Products.setSum("Frost"), 265)
	end)

	T.it("winter reward path: free, in order, title at 50 (G18f)", function()
		local last = 0
		for _, step in Products.WINTER_PATH do
			T.expectTrue(step.need > last)
			last = step.need
			if step.title then
				T.expectTrue(Products.TITLES[step.reward] ~= nil, step.reward)
				T.expectTrue(Strings.Tables.tr["title." .. step.reward] ~= nil)
			else
				local item = Products.get(step.reward) :: Products.Item
				T.expectEqual(item.priceType, "achievement")
				T.expectEqual(Products.ACHIEVEMENTS[item.achievement :: string].snowflakes, step.need)
				T.expectEqual(Config.ProductIds[item.id], nil)
			end
		end
		T.expectEqual(Products.titleFor(49), nil)
		T.expectEqual(Products.titleFor(50), "WinterWizard")
		local PlayerData = require("../src/server/PlayerData")
		local d = PlayerData.newTemplate()
		d.snowflakes = 24
		T.expectEqual(table.concat(PlayerData.unlockAchievements(d), ","), "SnowTrail")
		d.snowflakes = 100
		T.expectEqual(table.concat(PlayerData.unlockAchievements(d), ","), "SnowHat,WinterCape")
		T.expectEqual(#PlayerData.unlockAchievements(d), 0)
		T.expectEqual(PlayerData.titleOf(d), "WinterWizard")
	end)
end)
