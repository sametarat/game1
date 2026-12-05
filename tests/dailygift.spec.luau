local T = require("./TestLib")
local DailyGift = require("../src/shared/DailyGift")
local PlayerData = require("../src/server/PlayerData")

return T.describe("Daily gift (G18d)", function()
	T.it("seven fixed gifts, no chance, day 7 is the hat with a coin fallback", function()
		T.expectEqual(#DailyGift.REWARDS, 7)
		for _, r in DailyGift.REWARDS do
			T.expectTrue(r.kind == "coins" or r.kind == "xp" or r.kind == "pack" or r.kind == "item")
			if r.kind == "coins" or r.kind == "xp" then
				T.expectTrue((r.amount :: number) > 0)
			end
		end
		T.expectEqual(DailyGift.REWARDS[7].item, DailyGift.ITEM)
		T.expectTrue((DailyGift.REWARDS[7].fallbackCoins :: number) > 0)
	end)

	T.it("following days walk the row; once a day; after day 7 the row starts again", function()
		local s = DailyGift.new()
		local today = 20000
		T.expectEqual(DailyGift.claim(s, today), 1)
		local again, err = DailyGift.claim(s, today)
		T.expectEqual(again, nil)
		T.expectEqual(err, "AlreadyClaimed")
		local nextDay, can = DailyGift.next(s, today)
		T.expectEqual(nextDay, 2)
		T.expectEqual(can, false)
		for d = 2, 7 do
			T.expectEqual(DailyGift.claim(s, today + d - 1), d)
		end
		T.expectEqual(s.weeks, 1)
		T.expectEqual(DailyGift.weekProgress(s), 7)
		T.expectEqual(DailyGift.claim(s, today + 7), 1)
	end)

	T.it("a server clock behind the last claim never gives a second gift (G18h)", function()
		local s = DailyGift.new()
		T.expectTrue(DailyGift.claim(s, 500) ~= nil)
		local day, err = DailyGift.claim(s, 499)
		T.expectEqual(day, nil)
		T.expectEqual(err, "AlreadyClaimed")
		T.expectEqual(s.last, 500, "the row is untouched")
		T.expectTrue(DailyGift.claim(s, 501) ~= nil)
	end)

	T.it("a missed day starts the row again, nothing is taken back", function()
		local s = DailyGift.new()
		DailyGift.claim(s, 100)
		DailyGift.claim(s, 101)
		DailyGift.claim(s, 102)
		T.expectEqual(s.streak, 3)
		T.expectEqual(DailyGift.claim(s, 104), 1)
		T.expectEqual(DailyGift.weekProgress(s), 1)
	end)

	T.it("uses UTC days of the server clock and a real countdown", function()
		T.expectEqual(DailyGift.dayOf(0), 0)
		T.expectEqual(DailyGift.dayOf(86399), 0)
		T.expectEqual(DailyGift.dayOf(86400), 1)
		T.expectEqual(DailyGift.secondsToNextDay(86400 - 10), 10)
		T.expectEqual(DailyGift.secondsToNextDay(86400), 86400)
	end)

	T.it("repairs bad saves", function()
		local s = DailyGift.sanitize({ last = "x", streak = 99, weeks = -3 })
		T.expectEqual(s.last, -1)
		T.expectEqual(s.streak, 7)
		T.expectEqual(s.weeks, 0)
		T.expectEqual(DailyGift.sanitize(nil).streak, 0)
		T.expectEqual(DailyGift.sanitize({ last = 5, streak = 2.5 }).streak, 0)
	end)

	T.it("the server grants each day's gift: coins, XP, ingredients, then the hat (coins when owned)", function()
		local d = PlayerData.newTemplate()
		local coins = d.coins
		local news = PlayerData.newNews()
		local c1 = PlayerData.claimDaily(d, news, 500) :: any
		T.expectEqual(c1.kind, "coins")
		T.expectEqual(d.coins, coins + 50)
		T.expectEqual(select(2, PlayerData.claimDaily(d, PlayerData.newNews(), 500)), "AlreadyClaimed")
		PlayerData.claimDaily(d, PlayerData.newNews(), 501)
		local c3 = PlayerData.claimDaily(d, PlayerData.newNews(), 502) :: any
		T.expectEqual(c3.kind, "pack")
		T.expectTrue(#d.inventory + #d.stash >= 10)
		PlayerData.claimDaily(d, PlayerData.newNews(), 503)
		local xpBefore = d.progress.xp
		T.expectEqual((PlayerData.claimDaily(d, PlayerData.newNews(), 504) :: any).kind, "xp")
		T.expectEqual(d.progress.xp, xpBefore + 60)
		PlayerData.claimDaily(d, PlayerData.newNews(), 505)
		local c7 = PlayerData.claimDaily(d, PlayerData.newNews(), 506) :: any
		T.expectEqual(c7.item, "CozyCap")
		T.expectTrue(d.owned.CozyCap)
		T.expectEqual(PlayerData.achievementProgress(d).DailyWeek.have, 7)
		-- Next week's day 7: the hat is owned, coins instead.
		for day = 507, 512 do
			PlayerData.claimDaily(d, PlayerData.newNews(), day)
		end
		local again = PlayerData.claimDaily(d, PlayerData.newNews(), 513) :: any
		T.expectEqual(again.kind, "coins")
		T.expectEqual(again.amount, 250)
		local state = PlayerData.dailyState(d, 514 * 86400 + 100)
		T.expectEqual(state.day, 1)
		T.expectTrue(state.ready)
		T.expectEqual(state.wait, 86300)
	end)

	T.it("old saves without a daily row load cleanly", function()
		local d: any = PlayerData.newTemplate()
		d.daily = nil
		PlayerData.sanitize(d)
		T.expectEqual(d.daily.streak, 0)
		T.expectEqual(d.daily.last, -1)
	end)
end)
