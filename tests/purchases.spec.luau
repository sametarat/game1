local T = require("./TestLib")
local PlayerData = require("../src/server/PlayerData")
local Receipts = require("../src/server/Receipts")
local Products = require("../src/shared/Products")
local Config = require("../src/shared/Config")
local Catalog = require("../src/shared/Catalog")
local RecipeBook = require("../src/server/RecipeBook")

local function fresh()
	local d = PlayerData.newTemplate()
	PlayerData.sanitize(d)
	return d
end

return T.describe("Purchases, ownership and rewards (G12)", function()
	T.it("coin items: balance checked, coins taken once, owned afterwards, never twice", function()
		local d = fresh()
		d.coins = 499
		T.expectEqual(select(2, PlayerData.buyWithCoins(d, "PlainCap")), "NotEnoughCoins")
		T.expectEqual(d.coins, 499)
		d.coins = 1600
		T.expectTrue((PlayerData.buyWithCoins(d, "PlainCap")))
		T.expectEqual(d.coins, 1100)
		T.expectTrue(d.owned.PlainCap)
		T.expectEqual(select(2, PlayerData.buyWithCoins(d, "PlainCap")), "AlreadyOwned")
		T.expectEqual(d.coins, 1100)
	end)

	T.it("Robux and achievement items cannot be bought with coins", function()
		local d = fresh()
		d.coins = 1e6
		T.expectEqual(select(2, PlayerData.buyWithCoins(d, "GalaxyHat")), "NotForSale")
		T.expectEqual(select(2, PlayerData.buyWithCoins(d, "ExplorerCrown")), "NotForSale")
		T.expectEqual(select(2, PlayerData.buyWithCoins(d, "Nope")), "InvalidResult")
		T.expectEqual(d.coins, 1e6)
		T.expectEqual(next(d.owned), nil)
	end)

	T.it("the same receipt twice grants once (idempotent PurchaseId)", function()
		local d = fresh()
		local ids = table.clone(Config.ProductIds)
		ids.GalaxyHat = 111
		local key = Receipts.keyFor(ids, 111)
		T.expectEqual(key, "GalaxyHat")
		local granted, err = Receipts.apply(d, key, "P-1")
		T.expectTrue(granted)
		T.expectEqual(err, nil)
		T.expectTrue(d.owned.GalaxyHat)
		-- Not saved yet: answer NotProcessedYet; Roblox retries.
		T.expectTrue(not Receipts.isSaved({ purchases = {} }, "P-1"))
		-- The retry finds the PurchaseId and does not grant again.
		d.owned.GalaxyHat = nil -- (to see a second grant if it happened)
		local again = Receipts.apply(d, key, "P-1")
		T.expectTrue(not again)
		T.expectEqual(d.owned.GalaxyHat, nil)
		-- Once the saved copy has the PurchaseId: PurchaseGranted.
		T.expectTrue(Receipts.isSaved({ purchases = { "P-1" } }, "P-1"))
		T.expectTrue(not Receipts.isSaved(nil, "P-1"))
		T.expectTrue(not Receipts.isSaved({ purchases = "P-1" }, "P-1"))
	end)

	T.it("receipts wait when the player is away, the data is not loaded or the product is unknown", function()
		T.expectEqual(select(2, Receipts.apply(nil, "GalaxyHat", "P-2")), "NotLoaded")
		local d = fresh()
		T.expectEqual(select(2, Receipts.apply(d, nil, "P-3")), "UnknownProduct")
		T.expectEqual(Receipts.keyFor(Config.ProductIds, 0), nil) -- uncreated products never match
		T.expectEqual(Receipts.keyFor(Config.ProductIds, 999), nil)
		T.expectEqual(#d.purchases, 0)
	end)

	T.it("the purchase history is bounded and survives sanitize", function()
		local d = fresh()
		for i = 1, Config.PURCHASE_HISTORY + 5 do
			PlayerData.recordPurchase(d, "P" .. i)
		end
		T.expectEqual(#d.purchases, Config.PURCHASE_HISTORY)
		T.expectTrue(not PlayerData.isPurchaseProcessed(d, "P1"))
		T.expectTrue(PlayerData.isPurchaseProcessed(d, "P" .. (Config.PURCHASE_HISTORY + 5)))
		PlayerData.sanitize(d)
		T.expectEqual(#d.purchases, Config.PURCHASE_HISTORY)
	end)

	T.it("a whole set grants all five pieces; the offer is only for players with none of them", function()
		local d = fresh()
		T.expectTrue(PlayerData.canBuySet(d, "Slime"))
		T.expectTrue((PlayerData.grantProduct(d, "SlimeSet")))
		for _, item in Products.setItems("Slime") do
			T.expectTrue(d.owned[item.id], item.id)
		end
		T.expectTrue(not PlayerData.canBuySet(d, "Slime"))
		local e = fresh()
		e.owned.GalaxyHat = true
		T.expectTrue(not PlayerData.canBuySet(e, "Galaxy"))
	end)

	T.it("Ingredient Pack: 1 of each of the 10 shop ingredients; the rest waits for room", function()
		local d = fresh()
		for _ = 1, 7 do
			table.insert(d.inventory, "Kitten")
		end
		T.expectTrue((PlayerData.grantProduct(d, "IngredientPack")))
		T.expectEqual(#d.inventory, 10)
		T.expectEqual(#d.stash, 7)
		-- A brew frees two slots; the stash moves in.
		local pending = PlayerData.startBrew(d, 1, 2)
		T.expectTrue(pending ~= nil)
		T.expectEqual(PlayerData.drainStash(d), 2)
		T.expectEqual(#d.stash, 5)
		-- Every shop ingredient exactly once across bag + stash (counting the 3 pack items).
		local count = 0
		for _, id in Catalog.allIngredients() do
			if Catalog.isShopIngredient(id) then
				count += 1
			end
		end
		T.expectEqual(count, 10)
		-- Junk in a saved stash is dropped.
		d.stash = { "Kitten", "NotReal", 5 } :: any
		PlayerData.sanitize(d)
		T.expectEqual(#d.stash, 1)
	end)

	T.it("achievement rewards unlock by playing, once, and say how far along you are", function()
		local d = fresh()
		local progress = PlayerData.achievementProgress(d)
		T.expectEqual(progress.AllRecipes.need, RecipeBook.getPermanentCount()) -- winter recipes are a bonus (G18e)
		T.expectEqual(progress.EggHunter.need, 10)
		T.expectEqual(#PlayerData.unlockAchievements(d), 0)
		d.stats.eggsBroken = 10
		local first = PlayerData.unlockAchievements(d)
		T.expectEqual(table.concat(first, ","), "EggHunterTrail")
		T.expectTrue(d.owned.EggHunterTrail)
		T.expectEqual(#PlayerData.unlockAchievements(d), 0) -- once
		-- Breaking an egg counts.
		local e = fresh()
		e.stats.eggsBroken = 9
		e.pendingEgg = { resultId = "SharkCat", recipeKey = "Kitten+Shark", zone = 1, spot = 1, createdAt = 0 }
		local outcome = PlayerData.breakEgg(e) :: any
		T.expectEqual(e.stats.eggsBroken, 10)
		T.expectEqual(table.concat(outcome.unlocked, ","), "EggHunterTrail")
	end)

	T.it("Quick Cauldron halves the brew time", function()
		T.expectEqual(PlayerData.getBrewDuration(Products.QUICK_BREW.speedMultiplier), Config.BREW_SECONDS / 2)
	end)

	T.it("the client state carries slots, ownership, stash and achievement progress", function()
		local d = fresh()
		d.owned.RedCape = true
		d.wearing.Back = "RedCape"
		table.insert(d.stash, "Kitten")
		local state = PlayerData.toClientState(d) :: any
		T.expectEqual(state.wearing.Back, "RedCape")
		T.expectTrue(state.owned.RedCape)
		T.expectEqual(state.stashCount, 1)
		T.expectTrue(state.achievements.AllEpics.need >= 1)
		state.owned.GalaxyHat = true
		T.expectEqual(d.owned.GalaxyHat, nil) -- a copy, never the save data
	end)

	T.it("a payment that gives nothing new is detected (stale screen), yet never fails", function()
		local d = fresh()
		T.expectTrue(not Receipts.givesNothingNew(d, "GalaxyHat"))
		d.owned.GalaxyHat = true
		T.expectTrue(Receipts.givesNothingNew(d, "GalaxyHat"))
		T.expectTrue(not Receipts.givesNothingNew(d, "GalaxySet"))
		PlayerData.grantProduct(d, "GalaxySet")
		T.expectTrue(Receipts.givesNothingNew(d, "GalaxySet"))
		T.expectTrue(not Receipts.givesNothingNew(d, "IngredientPack"))
		T.expectTrue((Receipts.apply(d, "GalaxyHat", "P-9"))) -- still recorded and granted
	end)
end)
