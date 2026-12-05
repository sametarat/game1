local T = require("./TestLib")
local CraftResult = require("../src/server/CraftResult")
local PlayerData = require("../src/server/PlayerData")
local RecipeBook = require("../src/server/RecipeBook")
local Catalog = require("../src/shared/Catalog")

-- A player who has mixed before (so no Mystery Egg for Commons) holding `a` and `b`.
local function brew(d, a: string, b: string)
	d.inventory = { a, b }
	PlayerData.startBrew(d, 1, 2)
	return PlayerData.finishBrew(d, 0) :: any
end

return T.describe("CraftResult", function()
	T.it("a new Common discovery: new for the player, first on the server, book % after it", function()
		local firsts = CraftResult.newServerFirsts()
		local d = PlayerData.newTemplate()
		d.progress.unlockedZones.SlimeLab = true -- past the first-lock help (G16)
		d.stats.totalMixes = 3
		local outcome = brew(d, "Kitten", "Plushie") -- PlushKitty, Common
		local p = CraftResult.build(outcome, d.discovered, firsts)
		T.expectEqual(p.itemId, "PlushKitty")
		T.expectEqual(p.rarity, "Common")
		T.expectEqual(p.category, "Pet")
		T.expectTrue(p.isNewForPlayer)
		T.expectTrue(p.isFirstInServer)
		T.expectEqual(p.bookPercent, RecipeBook.getCompletionPercent(d.discovered))
		T.expectTrue(p.bookPercent > 0)
		T.expectEqual(p.reward, Catalog.DISCOVERY_REWARD.Common)
		T.expectTrue(not p.isGloop)
		-- Old fields stay for the existing client.
		T.expectEqual(p.resultId, "PlushKitty")
		T.expectTrue(p.isNewDiscovery)
	end)

	T.it("a second player finding the same recipe is new for them but not first on the server", function()
		local firsts = CraftResult.newServerFirsts()
		local a, b = PlayerData.newTemplate(), PlayerData.newTemplate()
		a.stats.totalMixes, b.stats.totalMixes = 3, 3
		local first = CraftResult.build(brew(a, "Kitten", "Plushie"), a.discovered, firsts)
		local second = CraftResult.build(brew(b, "Plushie", "Kitten"), b.discovered, firsts)
		T.expectTrue(first.isFirstInServer)
		T.expectTrue(second.isNewForPlayer)
		T.expectTrue(not second.isFirstInServer)
	end)

	T.it("a known recipe is neither new nor first and pays nothing", function()
		local firsts = CraftResult.newServerFirsts()
		local d = PlayerData.newTemplate()
		d.progress.unlockedZones.SlimeLab = true -- past the first-lock help (G16)
		d.stats.totalMixes = 3
		CraftResult.build(brew(d, "Kitten", "Plushie"), d.discovered, firsts)
		local again = CraftResult.build(brew(d, "Kitten", "Plushie"), d.discovered, firsts)
		T.expectTrue(not again.isNewForPlayer)
		T.expectTrue(not again.isFirstInServer)
		T.expectEqual(again.reward, 0)
	end)

	T.it("Gloop is flagged and never claims a server first", function()
		local firsts = CraftResult.newServerFirsts()
		local d = PlayerData.newTemplate()
		d.progress.unlockedZones.SlimeLab = true -- past the first-lock help (G16)
		d.stats.totalMixes = 3
		local p = CraftResult.build(brew(d, "BubbleTea", "DinoEgg"), d.discovered, firsts)
		T.expectTrue(p.isGloop)
		T.expectTrue(not p.isFirstInServer)
		T.expectTrue(not p.isNewForPlayer)
	end)

	T.it("a broken Mystery Egg reports its discovery the same way", function()
		local firsts = CraftResult.newServerFirsts()
		local d = PlayerData.newTemplate()
		d.progress.unlockedZones.SlimeLab = true -- past the first-lock help (G16)
		d.stats.totalMixes = 3
		local hunt = brew(d, "Kitten", "Rocket") -- AstroKitty, Rare -> egg
		T.expectTrue(hunt.egg ~= nil)
		local p = CraftResult.build(PlayerData.breakEgg(d) :: any, d.discovered, firsts)
		T.expectEqual(p.itemId, "AstroKitty")
		T.expectEqual(p.rarity, "Rare")
		T.expectTrue(p.isNewForPlayer and p.isFirstInServer)
		T.expectEqual(p.bookPercent, RecipeBook.getCompletionPercent(d.discovered))
	end)
end)
