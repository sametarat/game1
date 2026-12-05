local T = require("./TestLib")
local PhotoShots = require("../src/shared/PhotoShots")
local Products = require("../src/shared/Products")

return T.describe("Photo studio shots (G17b)", function()
	T.it("one shot per product on sale, the game icon and three covers, unique names", function()
		local list = PhotoShots.list()
		local seen = {}
		for _, shot in list do
			T.expectTrue(not seen[shot.id], "duplicate " .. shot.id)
			seen[shot.id] = true
			T.expectTrue(string.match(shot.id, "^[%w_]+$") ~= nil, shot.id .. " is a safe file name")
			T.expectEqual(#shot.camera, 3)
			T.expectEqual(#shot.lookAt, 3)
		end
		for _, key in Products.activeRobuxKeys() do
			T.expectTrue(seen["urun_" .. key], "no shot for " .. key)
		end
		T.expectTrue(seen.oyun_ikonu)
		T.expectEqual(#list, #Products.activeRobuxKeys() + 4)
		local covers = 0
		for _, shot in list do
			if shot.kind == "cover" then
				covers += 1
				T.expectEqual(shot.size[1], 1920)
				T.expectTrue(shot.world)
			else
				T.expectEqual(shot.size[1], 512)
				T.expectEqual(shot.world, false)
			end
		end
		T.expectEqual(covers, 3)
	end)

	T.it("wearable products are worn by the studio avatar; the set wears all five pieces", function()
		for _, shot in PhotoShots.list() do
			if shot.id == "urun_GalaxySet" then
				local n = 0
				for _ in shot.wearing :: any do
					n += 1
				end
				T.expectEqual(n, 5)
			elseif shot.id == "urun_IngredientPack" then
				T.expectEqual(shot.prop, "pack")
			end
		end
		T.expectEqual(PhotoShots.label(2, 12, PhotoShots.list()[2]), PhotoShots.list()[2].id .. " 2/12")
	end)
end)
