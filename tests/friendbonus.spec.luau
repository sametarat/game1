local T = require("./TestLib")
local FriendBonus = require("../src/shared/FriendBonus")
local Policy = require("../src/shared/Policy")
local PlayerData = require("../src/server/PlayerData")

return T.describe("Friends and policy (G18g)", function()
	T.it("a friend here for 5 minutes gives a bonus, then not again for an hour", function()
		local since = {}
		FriendBonus.track(since, { 42 }, 1000)
		T.expectTrue(not FriendBonus.isDue(since, 0, 1000 + FriendBonus.TOGETHER_SECONDS - 1))
		T.expectTrue(FriendBonus.isDue(since, 0, 1000 + FriendBonus.TOGETHER_SECONDS))
		local d = PlayerData.newTemplate()
		local now = 1000 + FriendBonus.TOGETHER_SECONDS
		T.expectTrue(PlayerData.takeFriendBonus(d, since, now))
		T.expectTrue(not PlayerData.takeFriendBonus(d, since, now + 60), "only once")
		T.expectTrue(not PlayerData.takeFriendBonus(d, since, now + FriendBonus.COOLDOWN - 1))
		T.expectTrue(PlayerData.takeFriendBonus(d, since, now + FriendBonus.COOLDOWN), "the next hour")
		-- In an hour of play together it pays at most twice (start and the hour mark).
		local count, e = 0, PlayerData.newTemplate()
		for t = 1000, 1000 + 3600, 30 do
			if PlayerData.takeFriendBonus(e, since, t) then
				count += 1
			end
		end
		T.expectTrue(count <= 2, "paid " .. count .. " times")
	end)

	T.it("a friend who leaves starts again; the saved time survives a reload", function()
		local since = {}
		FriendBonus.track(since, { 7, 8 }, 0)
		FriendBonus.track(since, { 8 }, 100)
		T.expectEqual(since[7], nil)
		T.expectEqual(since[8], 0)
		FriendBonus.track(since, { 7, 8 }, 200)
		T.expectEqual(since[7], 200)
		T.expectTrue(not FriendBonus.isDue({}, 0, 99999), "no friend, no bonus")
		local d: any = PlayerData.newTemplate()
		d.friendBonusAt = 1234
		PlayerData.sanitize(d)
		T.expectEqual(d.friendBonusAt, 1234)
		d.friendBonusAt = -5
		PlayerData.sanitize(d)
		T.expectEqual(d.friendBonusAt, 0)
	end)

	T.it("policy: a failed call or missing fields count as restricted", function()
		local failed = Policy.fromInfo(false, nil)
		T.expectEqual(failed.social, false)
		T.expectEqual(failed.paidRandom, false)
		T.expectEqual(failed.known, false)
		T.expectEqual(Policy.fromInfo(true, "x").social, false)
		T.expectEqual(Policy.fromInfo(true, {}).social, false, "no link list: no social links")
		T.expectEqual(
			Policy.fromInfo(true, { AllowedExternalLinkReferences = { "Discord" }, IsSubjectToChinaPolicies = false }).social,
			false,
			"content sharing not said to be allowed"
		)
		local open = Policy.fromInfo(true, {
			IsContentSharingAllowed = true,
			AllowedExternalLinkReferences = { "Discord" },
			ArePaidRandomItemsRestricted = false,
			IsSubjectToChinaPolicies = false,
		})
		T.expectTrue(open.social)
		T.expectTrue(open.paidRandom)
		T.expectEqual(
			Policy.fromInfo(true, { AllowedExternalLinkReferences = {}, IsSubjectToChinaPolicies = true }).social,
			false
		)
		T.expectEqual(
			Policy.fromInfo(true, { AllowedExternalLinkReferences = {}, IsContentSharingAllowed = false }).social,
			false
		)
	end)
end)
