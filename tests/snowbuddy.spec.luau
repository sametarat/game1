local T = require("./TestLib")
local SnowBuddy = require("../src/shared/SnowBuddy")
local PetVisual = require("../src/shared/PetVisual")
local PlayerData = require("../src/server/PlayerData")
local Catalog = require("../src/shared/Catalog")

return T.describe("Snow Buddy grows (G18j)", function()
	T.it("five levels by points; bigger snowballs count more", function()
		T.expectEqual(SnowBuddy.levelFor(0), 1)
		T.expectEqual(SnowBuddy.levelFor(2), 1)
		T.expectEqual(SnowBuddy.levelFor(3), 2)
		T.expectEqual(SnowBuddy.levelFor(999), SnowBuddy.MAX_LEVEL)
		T.expectEqual(SnowBuddy.toNext(0), 3)
		T.expectEqual(SnowBuddy.toNext(999), nil)
		T.expectTrue(Catalog.Results[SnowBuddy.ID] ~= nil)
	end)

	T.it("grows a little each level and stays within the pet limits (5 studs at most)", function()
		local last = 0
		for level = 1, SnowBuddy.MAX_LEVEL do
			local size = SnowBuddy.sizeFor(level)
			T.expectTrue(size > last)
			last = size
			T.expectTrue(
				SnowBuddy.totalHeight(level) <= 5.01,
				"level " .. level .. ": " .. SnowBuddy.totalHeight(level)
			)
			T.expectTrue(#SnowBuddy.accessories(level) >= (level - 1) * 1, "accessories at " .. level)
		end
		T.expectTrue(SnowBuddy.sizeFor(1) >= PetVisual.SIZE)
		T.expectTrue(SnowBuddy.sizeFor(2) <= PetVisual.EPIC_MAX_SIZE, "small levels like any Epic")
		T.expectEqual(#SnowBuddy.accessories(1), 0)
		T.expectEqual(SnowBuddy.danceYaw(4, 0.5), 0)
		T.expectTrue(SnowBuddy.danceYaw(5, 0.5) > 0)
		T.expectEqual(SnowBuddy.danceYaw(5, SnowBuddy.DANCE_SECONDS + 1), 0)
	end)

	T.it("only a Snow Buddy that follows you can be fed; the level is saved", function()
		local d = PlayerData.newTemplate()
		T.expectEqual(select(2, PlayerData.feedBuddy(d, 2)), "BuddyNotOut")
		d.collection.SnowBuddy = 1
		T.expectEqual(select(2, PlayerData.feedBuddy(d, 2)), "BuddyNotOut")
		d.wearing.Follower = "SnowBuddy"
		local level = PlayerData.feedBuddy(d, 2)
		T.expectEqual(level, 1)
		T.expectEqual(PlayerData.feedBuddy(d, 4), 2)
		T.expectEqual(d.buddyPoints, 6)
		local old: any = PlayerData.newTemplate()
		old.buddyPoints = -1
		PlayerData.sanitize(old)
		T.expectEqual(old.buddyPoints, 0)
		T.expectEqual(PlayerData.buddyLevel(d), 2)
	end)
end)
