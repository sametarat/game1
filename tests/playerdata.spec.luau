local T = require("./TestLib")
local PlayerData = require("../src/shared/PlayerData")
local Recipes = require("../src/shared/Recipes")
local Config = require("../src/shared/Config")

local function fresh()
	return PlayerData.newTemplate()
end

return T.describe("PlayerData", function()
	T.it("starts with starting coins and empty lists", function()
		local d = fresh()
		T.expectEqual(d.coins, Config.STARTING_COINS)
		T.expectEqual(#d.inventory, 0)
		T.expectEqual(d.pendingBrew, nil)
	end)

	T.it("collects ingredients and refuses when full or invalid", function()
		local d = fresh()
		T.expectTrue((PlayerData.collectIngredient(d, "Cat")))
		local ok, err = PlayerData.collectIngredient(d, "Dragon")
		T.expectTrue(not ok)
		T.expectEqual(err, "InvalidIngredient")
		for _ = 2, 10 do
			PlayerData.collectIngredient(d, "Ice")
		end
		ok, err = PlayerData.collectIngredient(d, "Ice")
		T.expectEqual(err, "InventoryFull")
	end)

	T.it("buys ingredients only with enough coins", function()
		local d = fresh()
		d.coins = 12
		T.expectTrue((PlayerData.buyIngredient(d, "Cat"))) -- 10
		T.expectEqual(d.coins, 2)
		local ok, err = PlayerData.buyIngredient(d, "Cat")
		T.expectTrue(not ok)
		T.expectEqual(err, "NotEnoughCoins")
		T.expectEqual(d.coins, 2)
		T.expectEqual(#d.inventory, 1)
	end)

	T.it("brews: start removes ingredients, finish grants result and discovery reward once", function()
		local d = fresh()
		d.inventory = { "Rocket", "Ice", "Cat", "Rocket", "Cat" }
		local coins = d.coins
		local pending = PlayerData.startBrew(d, 3, 1)
		T.expectTrue(pending)
		T.expectEqual(#d.inventory, 3)
		local again, err = PlayerData.startBrew(d, 1, 2)
		T.expectEqual(again, nil)
		T.expectEqual(err, "AlreadyBrewing")

		local outcome = PlayerData.finishBrew(d) :: any
		T.expectEqual(outcome.resultId, "AstroCat")
		T.expectTrue(outcome.isNewDiscovery)
		T.expectEqual(outcome.reward, Recipes.DISCOVERY_REWARD.Rare)
		T.expectEqual(d.coins, coins + outcome.reward)
		T.expectEqual(d.collection.AstroCat, 1)
		T.expectTrue(d.discovered["Cat+Rocket"])
		T.expectEqual(d.pendingBrew, nil)

		-- Same recipe again: no second reward.
		PlayerData.startBrew(d, 2, 3) -- Cat + Rocket
		local second = PlayerData.finishBrew(d) :: any
		T.expectEqual(second.resultId, "AstroCat")
		T.expectTrue(not second.isNewDiscovery)
		T.expectEqual(second.reward, 0)
		T.expectEqual(d.collection.AstroCat, 2)
		T.expectEqual(d.stats.discoveries, 1)
		T.expectEqual(d.stats.totalMixes, 2)
	end)

	T.it("beginner's luck: the very first brew is never Gloop", function()
		local d = fresh()
		d.inventory = { "Banana", "Volcano" }
		PlayerData.startBrew(d, 1, 2)
		local o = PlayerData.finishBrew(d) :: any
		T.expectTrue(o.beginnersLuck)
		T.expectTrue(o.resultId ~= Recipes.GLOOP)
		T.expectTrue(o.isNewDiscovery)
		T.expectTrue(o.reward > 0)
		-- The book stores a real recipe that contains the first ingredient.
		T.expectTrue(Recipes.isRecipeKey(o.recipeKey))
		T.expectTrue(string.find(o.recipeKey, "Banana", 1, true) ~= nil)
		T.expectEqual(Recipes.getResultForKey(o.recipeKey), o.resultId)
		T.expectEqual(d.stats.gloops, 0)
	end)

	T.it("beginner's luck does not change a first brew that is already a recipe", function()
		local d = fresh()
		d.inventory = { "Cat", "Rocket" }
		PlayerData.startBrew(d, 1, 2)
		local o = PlayerData.finishBrew(d) :: any
		T.expectEqual(o.resultId, "AstroCat")
		T.expectTrue(not o.beginnersLuck)
	end)

	T.it("finishBrew with nothing pending does nothing (safe to call on leave/shutdown)", function()
		local d = fresh()
		T.expectEqual(PlayerData.finishBrew(d), nil)
		T.expectEqual(d.stats.totalMixes, 0)
	end)

	T.it("Gloop counts as a mix but not a discovery (after the first brew)", function()
		local d = fresh()
		d.stats.totalMixes = 1
		d.inventory = { "Banana", "Volcano" }
		PlayerData.startBrew(d, 1, 2)
		local o = PlayerData.finishBrew(d) :: any
		T.expectEqual(o.resultId, Recipes.GLOOP)
		T.expectEqual(o.reward, 0)
		T.expectEqual(d.stats.gloops, 1)
		T.expectEqual(d.stats.discoveries, 0)
	end)

	T.it("rejects bad brew slots without consuming anything", function()
		local d = fresh()
		d.inventory = { "Cat", "Ice" }
		for _, pair in { { 1, 1 }, { 0, 1 }, { 1, 3 }, { "1", 2 }, { 1.5, 2 } } :: { any } do
			local p, err = PlayerData.startBrew(d, pair[1], pair[2])
			T.expectEqual(p, nil)
			T.expectEqual(err, "InvalidSlot")
		end
		T.expectEqual(#d.inventory, 2)
		T.expectEqual(d.pendingBrew, nil)
	end)

	T.it("a brew left pending (crash) is completed by sanitize + finishBrew on next load", function()
		local d = fresh()
		d.inventory = { "Ghost", "Ice" }
		PlayerData.startBrew(d, 1, 2)
		-- Simulate save/load round trip.
		local loaded = table.clone(d)
		PlayerData.sanitize(loaded)
		local o = PlayerData.finishBrew(loaded) :: any
		T.expectEqual(o.resultId, "FrostSpirit")
		T.expectEqual(loaded.collection.FrostSpirit, 1)
	end)

	T.it("sells results, unequips the last one, and rejects unowned", function()
		local d = fresh()
		d.collection.PizzaCat = 2
		d.equipped = "PizzaCat"
		local coins = d.coins
		local value = PlayerData.sellResult(d, "PizzaCat") :: number
		T.expectEqual(value, Recipes.Results.PizzaCat.sellValue)
		T.expectEqual(d.equipped, "PizzaCat")
		PlayerData.sellResult(d, "PizzaCat")
		T.expectEqual(d.collection.PizzaCat, nil)
		T.expectEqual(d.equipped, "")
		T.expectEqual(d.coins, coins + 2 * value)
		local v, err = PlayerData.sellResult(d, "PizzaCat")
		T.expectEqual(v, nil)
		T.expectEqual(err, "NotOwned")
		T.expectEqual((PlayerData.sellResult(d, 5)), nil)
	end)

	T.it("equips only owned results", function()
		local d = fresh()
		T.expectTrue(not PlayerData.equip(d, "ZapCat"))
		d.collection.ZapCat = 1
		T.expectTrue((PlayerData.equip(d, "ZapCat")))
		T.expectEqual(d.equipped, "ZapCat")
		T.expectTrue((PlayerData.equip(d, "")))
		T.expectEqual(d.equipped, "")
		T.expectTrue(not PlayerData.equip(d, {}))
	end)

	T.it("sanitize repairs corrupted data", function()
		local d: any = {
			coins = -5,
			inventory = { "Cat", "Dragon" },
			collection = { PizzaCat = 2, Fake = 3, ZapCat = -1, GooCat = 0 / 0 },
			equipped = "ZapCat",
			discovered = { ["Cat+Pizza"] = true, ["Banana+Volcano"] = true, Junk = 1 },
			stats = { totalMixes = "x" },
			pendingBrew = { id = 1, a = "Cat", b = "Dragon" },
			nextBrewId = 0,
		}
		PlayerData.sanitize(d)
		T.expectEqual(d.coins, Config.STARTING_COINS)
		T.expectEqual(#d.inventory, 1)
		T.expectEqual(d.collection.PizzaCat, 2)
		T.expectEqual(d.collection.Fake, nil)
		T.expectEqual(d.collection.ZapCat, nil)
		T.expectEqual(d.collection.GooCat, nil)
		T.expectEqual(d.equipped, "")
		T.expectTrue(d.discovered["Cat+Pizza"])
		T.expectEqual(d.discovered["Banana+Volcano"], nil)
		T.expectEqual(d.stats.totalMixes, 0)
		T.expectEqual(d.pendingBrew, nil)
		T.expectEqual(d.nextBrewId, 1)
	end)

	T.it("brew duration ignores invalid multipliers", function()
		T.expectEqual(PlayerData.getBrewDuration(), Config.BREW_SECONDS)
		T.expectEqual(PlayerData.getBrewDuration(2), Config.BREW_SECONDS / 2)
		T.expectEqual(PlayerData.getBrewDuration(0), Config.BREW_SECONDS)
		T.expectEqual(PlayerData.getBrewDuration(0 / 0), Config.BREW_SECONDS)
	end)

	T.it("client state is a copy, not the save data itself", function()
		local d = fresh()
		d.inventory = { "Cat" }
		local s = PlayerData.toClientState(d, 3)
		table.insert(s.inventory, "Ice")
		T.expectEqual(#d.inventory, 1)
		T.expectTrue(not s.isBrewing)
		T.expectEqual(s.brewSecondsLeft, 0)
	end)
end)
