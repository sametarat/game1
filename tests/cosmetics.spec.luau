local T = require("./TestLib")
local CosmeticLooks = require("../src/shared/CosmeticLooks")
local Products = require("../src/shared/Products")

return T.describe("Boutique looks (G12, G8 limits)", function()
	T.it("every wearable item has a look; Mix Effects show at the cauldron", function()
		for _, item in Products.Items do
			if item.slot == "MixEffect" then
				T.expectEqual(CosmeticLooks.get(item.id), nil)
				T.expectTrue(CosmeticLooks.mixEffect(item.id) ~= nil, item.id)
			else
				local look = CosmeticLooks.get(item.id)
				T.expectTrue(look ~= nil, item.id)
				T.expectTrue(#look.parts > 0 or look.emitter ~= nil or look.trail ~= nil, item.id)
			end
		end
		T.expectEqual(CosmeticLooks.mixEffect("GalaxyHat"), nil)
	end)

	T.it("stays within the G8 brightness and the mobile particle budget", function()
		for _, item in Products.Items do
			local look = CosmeticLooks.get(item.id)
			if look and look.emitter then
				T.expectTrue(look.emitter.lightEmission <= CosmeticLooks.MAX_EMISSION, item.id)
				T.expectTrue(look.emitter.rate <= CosmeticLooks.MAX_RATE, item.id)
			end
			if look and look.trail then
				T.expectTrue(look.trail.lightEmission <= CosmeticLooks.MAX_EMISSION, item.id)
			end
			if look then
				for _, p in look.parts do
					T.expectTrue(p.material ~= "Neon", item.id .. " uses Neon")
				end
			end
		end
	end)

	T.it("coin items are plain: no particle effects", function()
		for _, item in Products.Items do
			local look = CosmeticLooks.get(item.id)
			if item.priceType == "coin" and look and look.trail then
				T.expectEqual(look.trail.lightEmission, 0, item.id)
			end
		end
	end)

	T.it("a full set glows only when all five pieces of one set are worn", function()
		local wearing = {}
		for _, item in Products.setItems("Galaxy") do
			wearing[item.slot] = item.id
		end
		T.expectEqual(CosmeticLooks.fullSet(wearing), "Galaxy")
		wearing.Hat = "RainbowHat"
		T.expectEqual(CosmeticLooks.fullSet(wearing), nil)
	end)

	T.it("far-away or reduced effects are thinned out, never boosted", function()
		T.expectEqual(CosmeticLooks.rateFor(6, 10, false), 6)
		T.expectTrue(CosmeticLooks.rateFor(6, 80, false) < 6)
		T.expectTrue(CosmeticLooks.rateFor(6, 10, true) < 6)
	end)
end)
