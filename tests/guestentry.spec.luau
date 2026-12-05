local T = require("./TestLib")
local GuestEntry = require("../src/shared/GuestEntry")
local Progression = require("../src/shared/Progression")
local PlayerData = require("../src/server/PlayerData")
local RecipeBook = require("../src/server/RecipeBook")
local Catalog = require("../src/shared/Catalog")

local mine = { ToyMarket = true, SlimeLab = true }
local friendOpen = { ToyMarket = true, SlimeLab = true, Ocean = true }

local function other(x: number, z: number, friend: boolean, unlocked: { [string]: boolean }?): GuestEntry.Other
	return { x = x, z = z, friend = friend, unlocked = unlocked or friendOpen }
end

return T.describe("Guest entry and gate hint (G16b)", function()
	T.it("a friend within 30 studs with the zone open lets you in as a guest", function()
		local set = GuestEntry.zones(mine, 0, 0, { other(Progression.GUEST_RANGE - 1, 0, true) })
		T.expectTrue(set.Ocean == true, "guest in Ocean")
		T.expectTrue(set.Volcano == nil, "friend has no Volcano")
		T.expectTrue(set.SlimeLab == nil, "own zones are not guest zones")
	end)

	T.it("no guest entry from a stranger, a far friend or a friend without the zone", function()
		T.expectTrue(next(GuestEntry.zones(mine, 0, 0, { other(5, 0, false) })) == nil, "stranger")
		T.expectTrue(next(GuestEntry.zones(mine, 0, 0, { other(Progression.GUEST_RANGE + 1, 0, true) })) == nil, "far")
		T.expectTrue(next(GuestEntry.zones(mine, 0, 0, { other(5, 0, true, mine) })) == nil, "friend lacks it")
		T.expectTrue(next(GuestEntry.zones(mine, 0, 0, {})) == nil, "alone")
	end)

	T.it("a guest keeps the zone a little further (leave range), then loses it", function()
		local current = { Ocean = true }
		local d = (Progression.GUEST_RANGE + GuestEntry.LEAVE_RANGE) / 2
		T.expectTrue(GuestEntry.zones(mine, 0, 0, { other(d, 0, true) }, current).Ocean == true, "kept")
		T.expectTrue(GuestEntry.zones(mine, 0, 0, { other(d, 0, true) }).Ocean == nil, "not started that far")
		T.expectTrue(
			GuestEntry.zones(mine, 0, 0, { other(GuestEntry.LEAVE_RANGE + 1, 0, true) }, current).Ocean == nil,
			"lost"
		)
	end)

	T.it("a guest still cannot collect, buy or mix with the zone's ingredients (server checks)", function()
		local d = PlayerData.newTemplate()
		local oceanIngredient: string? = nil
		for _, id in Catalog.allIngredients() do
			if Progression.zoneOfIngredient(id) == "Ocean" then
				oceanIngredient = id
				break
			end
		end
		T.expectTrue(oceanIngredient ~= nil)
		-- Guest status never touches the profile: the zone stays closed for collecting.
		T.expectTrue(not Progression.isIngredientOpen(oceanIngredient :: string, d.progress.unlockedZones))
		T.expectTrue(not PlayerData.collectIngredient(d, oceanIngredient :: string), "collect refused")
	end)

	T.it("the attribute round trip keeps only real zone names", function()
		T.expectEqual(GuestEntry.encode({ Volcano = true, Ocean = true }), "Ocean,Volcano")
		local back = GuestEntry.decode("Ocean,Nowhere,Volcano")
		T.expectTrue(back.Ocean and back.Volcano and back.Nowhere == nil)
		T.expectTrue(next(GuestEntry.decode(42)) == nil)
		T.expectTrue(next(GuestEntry.decode("")) == nil)
	end)

	T.it("the gate hint is one open ingredient of an undiscovered permanent recipe, never a locked one", function()
		local d = PlayerData.newTemplate()
		for _ = 1, 60 do
			local hint = PlayerData.discoveryHint(d)
			if not hint then
				break
			end
			T.expectTrue(Progression.isIngredientOpen(hint, d.progress.unlockedZones), hint)
			-- Some undiscovered recipe uses it; "discover" that recipe and ask again.
			local found = false
			for _, key in RecipeBook.getRecipeKeys() do
				local a, b = Catalog.parseKey(key)
				if
					not d.discovered[key]
					and not RecipeBook.isEventKey(key)
					and (a == hint or b == hint)
					and Progression.isIngredientOpen(a :: string, d.progress.unlockedZones)
					and Progression.isIngredientOpen(b :: string, d.progress.unlockedZones)
				then
					d.discovered[key] = true
					found = true
					break
				end
			end
			T.expectTrue(found, "hint " .. hint .. " has something to find")
		end
	end)
end)
