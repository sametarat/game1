local T = require("./TestLib")
local KarDedeGift = require("../src/shared/KarDedeGift")
local CommunityTree = require("../src/shared/CommunityTree")
local PlayerData = require("../src/server/PlayerData")

return T.describe("Kar Dede gifts (G18i)", function()
	T.it("tiers: ingredients, creatures by rarity, Gloop; Snowflakes and junk cannot be given", function()
		T.expectEqual(KarDedeGift.tierOf("Kitten"), "ingredient")
		T.expectEqual(KarDedeGift.tierOf("Pearl"), "ingredient")
		T.expectEqual(KarDedeGift.tierOf("Snowflake"), nil)
		T.expectEqual(KarDedeGift.tierOf("Gloop"), "Gloop")
		T.expectEqual(KarDedeGift.tierOf("BobaCat"), "Common")
		T.expectEqual(KarDedeGift.tierOf("SharkCat"), "Rare")
		T.expectEqual(KarDedeGift.tierOf("FrostDragon"), "Epic")
		T.expectEqual(KarDedeGift.tierOf("GalaxyHat"), nil)
		T.expectEqual(KarDedeGift.tierOf(5), nil)
	end)

	T.it("bigger shows pay more; never Robux, never coins", function()
		local order = { "ingredient", "Common", "Rare", "Epic" }
		for i = 2, #order do
			local a, b = KarDedeGift.REWARDS[order[i - 1]], KarDedeGift.REWARDS[order[i]]
			T.expectTrue(b.xp > a.xp and b.snowflakes >= a.snowflakes and b.tree >= a.tree, order[i])
		end
		for _, r in KarDedeGift.REWARDS do
			T.expectTrue(r.snowflakes >= 1 and r.tree >= 1)
		end
	end)

	T.it("only spare copies, never the last one or the one you wear", function()
		local d = PlayerData.newTemplate()
		local news = PlayerData.newNews()
		d.collection.SharkCat = 1
		T.expectEqual(select(2, PlayerData.giveToKarDede(d, news, "result", "SharkCat", 10)), "GiftLastCopy")
		d.collection.SharkCat = 2
		d.wearing.Follower = "SharkCat"
		T.expectEqual(select(2, PlayerData.giveToKarDede(d, news, "result", "SharkCat", 10)), "GiftWorn")
		d.wearing.Follower = nil
		local gift = PlayerData.giveToKarDede(d, news, "result", "SharkCat", 10) :: any
		T.expectEqual(gift.tier, "Rare")
		T.expectEqual(d.collection.SharkCat, 1)
		T.expectEqual(d.snowflakes, KarDedeGift.REWARDS.Rare.snowflakes)
		T.expectEqual(gift.left, KarDedeGift.DAILY_LIMIT - 1)
		T.expectEqual(select(2, PlayerData.giveToKarDede(d, news, "result", "Unicorn", 10)), "GiftLastCopy")
		T.expectEqual(select(2, PlayerData.giveToKarDede(d, news, "result", "Nope", 10)), "NotOwned")
		T.expectEqual(select(2, PlayerData.giveToKarDede(d, news, "pocket", 1, 10)), "InvalidSlot")
	end)

	T.it("bag gifts take that slot; 15 a day, a new day starts again", function()
		local d = PlayerData.newTemplate()
		local news = PlayerData.newNews()
		d.inventory = { "Snowflake", "Kitten" }
		T.expectEqual(select(2, PlayerData.giveToKarDede(d, news, "bag", 1, 10)), "InvalidSlot")
		T.expectEqual(select(2, PlayerData.giveToKarDede(d, news, "bag", 9, 10)), "InvalidSlot")
		T.expectEqual(select(2, PlayerData.giveToKarDede(d, news, "bag", 1.5, 10)), "InvalidSlot")
		local gift = PlayerData.giveToKarDede(d, news, "bag", 2, 10) :: any
		T.expectEqual(gift.itemId, "Kitten")
		T.expectEqual(gift.tier, "ingredient")
		T.expectTrue(table.find(d.inventory, "Kitten") == nil)
		d.collection.Gloop = 99
		for _ = 2, KarDedeGift.DAILY_LIMIT do
			T.expectTrue(PlayerData.giveToKarDede(d, news, "result", "Gloop", 10) ~= nil)
		end
		T.expectEqual(select(2, PlayerData.giveToKarDede(d, news, "result", "Gloop", 10)), "GiftLimit")
		T.expectEqual(d.collection.Gloop, 99 - (KarDedeGift.DAILY_LIMIT - 1), "a refused gift keeps the item")
		T.expectTrue(PlayerData.giveToKarDede(d, news, "result", "Gloop", 11) ~= nil, "tomorrow")
		local old: any = PlayerData.newTemplate()
		old.karGifts = { day = 3, count = 500 }
		PlayerData.sanitize(old)
		T.expectEqual(old.karGifts.count, KarDedeGift.DAILY_LIMIT)
		old.karGifts = "x"
		PlayerData.sanitize(old)
		T.expectEqual(old.karGifts.count, 0)
	end)

	T.it("ornaments: at most 40, the oldest goes; they hang on the tree, Epic near the top", function()
		local list = {}
		for i = 1, 45 do
			KarDedeGift.addOrnament(list, { seq = i, userId = i, name = "n", itemId = "BobaCat", tier = "Common" })
		end
		T.expectEqual(#list, KarDedeGift.MAX_ORNAMENTS)
		T.expectEqual(list[1].seq, 6)
		for seq = 1, 40 do
			for _, tier in { "Common", "Rare", "Epic" } do
				local x, y, z = KarDedeGift.ornamentSpot(seq, tier)
				T.expectTrue(y > CommunityTree.TRUNK_HEIGHT * 0.5 and y < CommunityTree.HEIGHT, tier .. " y " .. y)
				T.expectTrue(math.sqrt(x * x + z * z) <= CommunityTree.BASE_RADIUS + 0.5)
			end
			local _, epicY = KarDedeGift.ornamentSpot(seq, "Epic")
			local _, commonY = KarDedeGift.ornamentSpot(seq, "Common")
			T.expectTrue(epicY > commonY + 20)
		end
	end)
end)
