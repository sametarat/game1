local T = require("./TestLib")
local Progression = require("../src/shared/Progression")
local PlayerData = require("../src/server/PlayerData")
local Recipes = require("./Recipes")
local Config = require("../src/shared/Config")

-- A player with every zone open (zone locks have their own tests in progression.spec).
local function fresh()
	local d = PlayerData.newTemplate()
	for zone in Progression.ZONE_UNLOCKS do
		d.progress.unlockedZones[zone] = true
	end
	return d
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
		T.expectTrue((PlayerData.collectIngredient(d, "Kitten")))
		local ok, err = PlayerData.collectIngredient(d, "Dragon")
		T.expectTrue(not ok)
		T.expectEqual(err, "InvalidIngredient")
		for _ = 2, 10 do
			PlayerData.collectIngredient(d, "Rainbow")
		end
		ok, err = PlayerData.collectIngredient(d, "Rainbow")
		T.expectEqual(err, "InventoryFull")
	end)

	T.it("buys ingredients only with enough coins", function()
		local d = fresh()
		d.coins = 7
		T.expectTrue((PlayerData.buyIngredient(d, "Kitten"))) -- 5
		T.expectEqual(d.coins, 2)
		local ok, err = PlayerData.buyIngredient(d, "Kitten")
		T.expectTrue(not ok)
		T.expectEqual(err, "NotEnoughCoins")
		T.expectEqual(d.coins, 2)
		T.expectEqual(#d.inventory, 1)
	end)

	T.it("brews: start removes ingredients, finish grants result and discovery reward once", function()
		local d = fresh()
		d.inventory = { "Rocket", "Rainbow", "Kitten", "Rocket", "Kitten" }
		local coins = d.coins
		local pending = PlayerData.startBrew(d, 3, 1)
		T.expectTrue(pending)
		T.expectEqual(#d.inventory, 3)
		local again, err = PlayerData.startBrew(d, 1, 2)
		T.expectEqual(again, nil)
		T.expectEqual(err, "AlreadyBrewing")

		local outcome = PlayerData.finishBrew(d) :: any
		T.expectEqual(outcome.resultId, "AstroKitty")
		T.expectTrue(outcome.isNewDiscovery)
		T.expectEqual(outcome.reward, Recipes.DISCOVERY_REWARD.Rare)
		T.expectEqual(d.coins, coins + outcome.reward)
		T.expectEqual(d.collection.AstroKitty, 1)
		T.expectTrue(d.discovered["Kitten+Rocket"])
		T.expectEqual(d.pendingBrew, nil)

		-- Same recipe again: no second reward.
		PlayerData.startBrew(d, 2, 3) -- Kitten + Rocket
		local second = PlayerData.finishBrew(d) :: any
		T.expectEqual(second.resultId, "AstroKitty")
		T.expectTrue(not second.isNewDiscovery)
		T.expectEqual(second.reward, 0)
		T.expectEqual(d.collection.AstroKitty, 2)
		T.expectEqual(d.stats.discoveries, 1)
		T.expectEqual(d.stats.totalMixes, 2)
	end)

	T.it("beginner's luck: the very first brew is never Gloop", function()
		local d = fresh()
		d.inventory = { "BubbleTea", "DinoEgg" }
		PlayerData.startBrew(d, 1, 2)
		local o = PlayerData.finishBrew(d) :: any
		T.expectTrue(o.beginnersLuck)
		T.expectTrue(o.resultId ~= Recipes.GLOOP)
		T.expectTrue(o.isNewDiscovery)
		T.expectTrue(o.reward > 0)
		-- The book stores a real recipe that contains the first ingredient.
		T.expectTrue(Recipes.isRecipeKey(o.recipeKey))
		T.expectTrue(string.find(o.recipeKey, "BubbleTea", 1, true) ~= nil)
		T.expectEqual(Recipes.getResultForKey(o.recipeKey), o.resultId)
		T.expectEqual(d.stats.gloops, 0)
	end)

	T.it("beginner's luck does not change a first brew that is already a recipe", function()
		local d = fresh()
		d.inventory = { "Kitten", "Rocket" }
		PlayerData.startBrew(d, 1, 2)
		local o = PlayerData.finishBrew(d) :: any
		T.expectEqual(o.resultId, "AstroKitty")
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
		d.inventory = { "BubbleTea", "DinoEgg" }
		PlayerData.startBrew(d, 1, 2)
		local o = PlayerData.finishBrew(d) :: any
		T.expectEqual(o.resultId, Recipes.GLOOP)
		T.expectEqual(o.reward, 0)
		T.expectEqual(d.stats.gloops, 1)
		T.expectEqual(d.stats.discoveries, 0)
	end)

	T.it("rejects bad brew slots without consuming anything", function()
		local d = fresh()
		d.inventory = { "Kitten", "Rainbow" }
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
		d.inventory = { "Shark", "Rainbow" }
		PlayerData.startBrew(d, 1, 2)
		-- Simulate save/load round trip.
		local loaded = table.clone(d)
		PlayerData.sanitize(loaded)
		local o = PlayerData.finishBrew(loaded) :: any
		T.expectEqual(o.resultId, "RainbowShark")
		T.expectEqual(loaded.collection.RainbowShark, 1)
	end)

	T.it("sells results, unequips the last one, and rejects unowned", function()
		local d = fresh()
		d.collection.PlushKitty = 2
		d.wearing.Follower = "PlushKitty"
		local coins = d.coins
		local value = PlayerData.sellResult(d, "PlushKitty") :: number
		T.expectEqual(value, Recipes.getSellValue("PlushKitty"))
		T.expectEqual(d.wearing.Follower, "PlushKitty")
		PlayerData.sellResult(d, "PlushKitty")
		T.expectEqual(d.collection.PlushKitty, nil)
		T.expectEqual(d.wearing.Follower, nil)
		T.expectEqual(d.coins, coins + 2 * value)
		local v, err = PlayerData.sellResult(d, "PlushKitty")
		T.expectEqual(v, nil)
		T.expectEqual(err, "NotOwned")
		T.expectEqual((PlayerData.sellResult(d, 5)), nil)
	end)

	T.it("wears only owned items, only in their own slot", function()
		local d = fresh()
		T.expectTrue(not PlayerData.wear(d, "Follower", "SharkCat"))
		d.collection.SharkCat = 1
		T.expectEqual(select(2, PlayerData.wear(d, "Hat", "SharkCat")), "WrongSlot")
		T.expectTrue((PlayerData.wear(d, "Follower", "SharkCat")))
		T.expectEqual(d.wearing.Follower, "SharkCat")
		T.expectTrue((PlayerData.wear(d, "Follower", "")))
		T.expectEqual(d.wearing.Follower, nil)
		T.expectTrue(not PlayerData.wear(d, "Follower", {}))
		T.expectTrue(not PlayerData.wear(d, "Pocket", "SharkCat"))
		-- Boutique items: only when owned.
		T.expectEqual(select(2, PlayerData.wear(d, "Hat", "GalaxyHat")), "NotOwned")
		d.owned.GalaxyHat = true
		T.expectTrue((PlayerData.wear(d, "Hat", "GalaxyHat")))
		T.expectEqual(select(2, PlayerData.wear(d, "Back", "GalaxyHat")), "WrongSlot")
	end)

	T.it("sanitize repairs corrupted data", function()
		local d: any = {
			coins = -5,
			inventory = { "Kitten", "Dragon" },
			collection = { PlushKitty = 2, Fake = 3, SharkCat = -1, GooKitty = 0 / 0 },
			equipped = "SharkCat",
			owned = { GalaxyHat = true, NotAThing = true, RedCape = "yes" },
			discovered = { ["Kitten+Plushie"] = true, ["BubbleTea+DinoEgg"] = true, Junk = 1 },
			stats = { totalMixes = "x" },
			pendingBrew = { id = 1, a = "Kitten", b = "Dragon" },
			nextBrewId = 0,
		}
		PlayerData.sanitize(d)
		T.expectEqual(d.coins, Config.STARTING_COINS)
		T.expectEqual(#d.inventory, 1)
		T.expectEqual(d.collection.PlushKitty, 2)
		T.expectEqual(d.collection.Fake, nil)
		T.expectEqual(d.collection.SharkCat, nil)
		T.expectEqual(d.collection.GooKitty, nil)
		T.expectEqual(d.equipped, nil) -- the old field is gone
		T.expectEqual(next(d.wearing), nil) -- SharkCat is not owned any more
		T.expectTrue(d.owned.GalaxyHat)
		T.expectEqual(d.owned.NotAThing, nil)
		T.expectEqual(d.owned.RedCape, nil)
		T.expectTrue(d.discovered["Kitten+Plushie"])
		T.expectEqual(d.discovered["BubbleTea+DinoEgg"], nil)
		T.expectEqual(d.stats.totalMixes, 0)
		T.expectEqual(d.pendingBrew, nil)
		T.expectEqual(d.nextBrewId, 1)
	end)

	T.it("sanitize silently drops ids from the old ingredient set", function()
		local d: any = {
			coins = 30,
			inventory = { "Cat", "Kitten", "Pizza", "Volcano" },
			collection = { AstroCat = 1, LavaLion = 2, GooKitty = 1 },
			equipped = "AstroCat",
			discovered = { ["Cat+Rocket"] = true, ["Kitten+Slime"] = true },
			stats = { totalMixes = 4 },
			pendingBrew = { id = 2, a = "Cat", b = "Pizza", startedAt = 0 },
			nextBrewId = 3,
		}
		PlayerData.sanitize(d)
		T.expectEqual(#d.inventory, 1)
		T.expectEqual(d.inventory[1], "Kitten")
		T.expectEqual(d.collection.AstroCat, nil)
		T.expectEqual(d.collection.LavaLion, nil)
		T.expectEqual(d.collection.GooKitty, 1)
		T.expectEqual(next(d.wearing), nil)
		T.expectEqual(d.discovered["Cat+Rocket"], nil)
		T.expectTrue(d.discovered["Kitten+Slime"])
		T.expectEqual(d.pendingBrew, nil)
		T.expectEqual(d.coins, 30)
	end)

	T.it("brew duration ignores invalid multipliers", function()
		T.expectEqual(PlayerData.getBrewDuration(), Config.BREW_SECONDS)
		T.expectEqual(PlayerData.getBrewDuration(2), Config.BREW_SECONDS / 2)
		T.expectEqual(PlayerData.getBrewDuration(0), Config.BREW_SECONDS)
		T.expectEqual(PlayerData.getBrewDuration(0 / 0), Config.BREW_SECONDS)
	end)

	T.it("volume sliders are validated and saved", function()
		local d = fresh()
		T.expectTrue((PlayerData.setVolume(d, "Ambience", 0.333)))
		T.expectEqual(d.volumes.Ambience, 0.33) -- 1 % steps
		T.expectTrue((PlayerData.setVolume(d, "Effects", 7)))
		T.expectEqual(d.volumes.Effects, 1)
		T.expectTrue(not PlayerData.setVolume(d, "Bogus", 0.5))
		T.expectTrue((PlayerData.setVolume(d, "Music", 0.5)), "Music slider again (G16a main theme)")
		T.expectEqual(d.volumes.Music, 0.5)
		T.expectTrue(not PlayerData.setVolume(d, "Effects", "loud"))
		T.expectTrue(not PlayerData.setVolume(d, "Effects", 0 / 0))
		T.expectTrue(not PlayerData.setVolume(d, {}, 0.5))
		local old: any = PlayerData.newTemplate()
		old.volumes = nil
		PlayerData.sanitize(old)
		T.expectEqual(old.volumes.Ambience, 0.6)
		T.expectEqual(old.volumes.Effects, 1)
		T.expectEqual(PlayerData.toClientState(d, 0).volumes.Ambience, 0.33)
	end)

	T.it("client state is a copy, not the save data itself", function()
		local d = fresh()
		d.inventory = { "Kitten" }
		local s = PlayerData.toClientState(d, 3)
		table.insert(s.inventory, "Rainbow")
		T.expectEqual(#d.inventory, 1)
		T.expectTrue(not s.isBrewing)
		T.expectEqual(s.brewSecondsLeft, 0)
	end)

	T.it("an old save's equipped result moves into its slot", function()
		local d: any = PlayerData.newTemplate()
		d.wearing = nil
		d.equipped = "PlushKitty"
		d.collection.PlushKitty = 1
		PlayerData.sanitize(d)
		T.expectEqual(d.wearing.Follower, "PlushKitty")
		T.expectEqual(d.equipped, nil)
	end)
end)
