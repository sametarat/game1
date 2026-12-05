local T = require("./TestLib")
local KarDedeGrowth = require("../src/shared/KarDedeGrowth")
local Products = require("../src/shared/Products")
local WinterLook = require("../src/shared/WinterLook")

return T.describe("Kar Dede grows (G18j)", function()
	T.it("starts small (~12 studs) and grows to the giant in 5 heights", function()
		T.expectEqual(#KarDedeGrowth.SCALES, 5)
		T.expectTrue(math.abs(KarDedeGrowth.SCALES[1] * WinterLook.KAR_DEDE_HEIGHT - 12.5) < 1)
		T.expectEqual(KarDedeGrowth.SCALES[5], 1)
		for i = 2, 5 do
			T.expectTrue(KarDedeGrowth.SCALES[i] > KarDedeGrowth.SCALES[i - 1])
		end
	end)

	T.it("snowball points move him up; more players, a bigger goal that never shrinks", function()
		local s = KarDedeGrowth.new(1)
		T.expectEqual(s.goal, 12)
		T.expectEqual(#KarDedeGrowth.add(s, 4, 1, 7, 0), 0)
		local reached = KarDedeGrowth.add(s, 8, 1, 7, 1)
		T.expectEqual(table.concat(reached, ","), "2")
		T.expectEqual(s.points, 0)
		KarDedeGrowth.add(s, 0, 10, 8, 2)
		T.expectEqual(s.goal, KarDedeGrowth.goalFor(10))
		KarDedeGrowth.add(s, 0, 2, 8, 3)
		T.expectEqual(s.goal, KarDedeGrowth.goalFor(10), "the goal does not shrink")
		local all = KarDedeGrowth.add(s, 10000, 10, 8, 4)
		T.expectEqual(table.concat(all, ","), "3,4,5")
		T.expectEqual(s.step, 5)
		T.expectEqual(#KarDedeGrowth.add(s, 100, 10, 8, 5), 0, "a giant stays a giant")
		T.expectTrue(KarDedeGrowth.goalFor(100) <= 60)
	end)

	T.it("each height's gift once per player, only for heights reached", function()
		local s = KarDedeGrowth.new(1)
		T.expectTrue(not KarDedeGrowth.claim(s, 2, 1), "not reached yet")
		KarDedeGrowth.add(s, 12, 1, 1, 0)
		T.expectTrue(KarDedeGrowth.claim(s, 2, 1))
		T.expectTrue(not KarDedeGrowth.claim(s, 2, 1), "twice")
		T.expectTrue(KarDedeGrowth.claim(s, 2, 2), "another player")
		T.expectTrue(not KarDedeGrowth.claim(s, 1, 1), "height 1 has no gift")
	end)

	T.it("gifts are fixed, free and shown in advance; the scarf is a real free item", function()
		for step = 2, 5 do
			local g = KarDedeGrowth.GIFTS[step]
			T.expectTrue(g ~= nil, "gift for " .. step)
		end
		local s = KarDedeGrowth.new(1)
		T.expectEqual(KarDedeGrowth.nextGift(s), KarDedeGrowth.GIFTS[2])
		local scarf = Products.get(KarDedeGrowth.GIFTS[5].item) :: Products.Item
		T.expectEqual(scarf.priceType, "achievement")
		T.expectEqual(scarf.price, 0)
	end)

	T.it("helpers: gave a snowball in the last 10 minutes", function()
		local s = KarDedeGrowth.new(1)
		KarDedeGrowth.add(s, 1, 1, 5, 100)
		T.expectTrue(KarDedeGrowth.isHelper(s, 5, 100 + KarDedeGrowth.HELPER_WINDOW))
		T.expectTrue(not KarDedeGrowth.isHelper(s, 5, 101 + KarDedeGrowth.HELPER_WINDOW))
		T.expectTrue(not KarDedeGrowth.isHelper(s, 6, 100))
	end)

	T.it("the gift for a player: scarf once, coins instead when owned; the pack fills bag and stash", function()
		local PlayerData = require("../src/server/PlayerData")
		local d = PlayerData.newTemplate()
		local news = PlayerData.newNews()
		local coins = d.coins
		local g = PlayerData.grantKarDedeGift(d, news, 5) :: any
		T.expectEqual(g.item, "KarDedeScarf")
		T.expectTrue(d.owned.KarDedeScarf)
		T.expectEqual(d.coins, coins + 100)
		local again = PlayerData.grantKarDedeGift(d, news, 5) :: any
		T.expectEqual(again.item, nil)
		T.expectEqual(again.coins, 100 + KarDedeGrowth.ITEM_FALLBACK_COINS)
		local before = #d.inventory + #d.stash
		PlayerData.grantKarDedeGift(d, news, 4)
		T.expectEqual(#d.inventory + #d.stash - before, 10)
		local flakes = d.snowflakes
		PlayerData.grantKarDedeGift(d, news, 3)
		T.expectEqual(d.snowflakes, flakes + 5)
		T.expectEqual(PlayerData.grantKarDedeGift(d, news, 1), nil)
	end)

	T.it("whole-server gifts: once per UTC day per player, whatever the server (G18h)", function()
		local PlayerData = require("../src/server/PlayerData")
		local EventGifts = require("../src/shared/EventGifts")
		local d = PlayerData.newTemplate()
		T.expectTrue(PlayerData.takeEventGift(d, "karDede4", 100))
		T.expectTrue(not PlayerData.takeEventGift(d, "karDede4", 100), "a new server, same day")
		T.expectTrue(PlayerData.takeEventGift(d, "treeStar", 100), "another gift")
		T.expectTrue(PlayerData.takeEventGift(d, "karDede4", 101), "the next day")
		-- Saved and loaded: still remembered; junk is cleaned.
		local back = EventGifts.sanitize({ day = 101, got = { karDede4 = true, [5] = true, x = "y" } })
		T.expectTrue(not EventGifts.take(back, "karDede4", 101))
		T.expectEqual(EventGifts.sanitize("junk").day, 0)
	end)

	T.it("free packs never grow the stash past its cap; the paid pack still fits", function()
		local PlayerData = require("../src/server/PlayerData")
		local d = PlayerData.newTemplate()
		local news = PlayerData.newNews()
		for _ = 1, 20 do
			PlayerData.grantKarDedeGift(d, news, 4)
		end
		T.expectTrue(#d.stash <= 30, "stash " .. #d.stash)
	end)
end)
