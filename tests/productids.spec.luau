local T = require("./TestLib")
local fs = require("@lune/fs")
local Products = require("../src/shared/Products")
local Config = require("../src/shared/Config")

-- The creation script (scripts/urunleri-olustur.py) and the game must agree on every price
-- (G12g); the binding script maps its keys to these Config keys.
local SCRIPT_TO_GAME = {
	FastCauldron = "QuickBrew",
	IngredientPack = "IngredientPack",
	GalaxyHat = "GalaxyHat",
	GalaxyTrail = "GalaxyTrail",
	GalaxyCape = "GalaxyCape",
	GalaxyAura = "GalaxyAura",
	GalaxyMixEffect = "GalaxyMix",
	GalaxyFullSet = "GalaxySet",
}

local function gamePrice(key: string): number
	if key == Products.QUICK_BREW.id then
		return Products.QUICK_BREW.price
	elseif key == Products.INGREDIENT_PACK.id then
		return Products.INGREDIENT_PACK.price
	elseif key == "GalaxySet" then
		return Products.SET_PRICE
	end
	return (Products.get(key) :: any).price
end

return T.describe("Product ids (G12g)", function()
	T.it("the creation script makes exactly the 8 active products at the game's prices", function()
		local source = fs.readFile("scripts/urunleri-olustur.py")
		local seen = 0
		for key, kind, price in string.gmatch(source, '%("(%w+)", "(%a+)", "[^"]*", (%d+),') do
			local gameKey = SCRIPT_TO_GAME[key]
			T.expectTrue(gameKey ~= nil, "unknown script product " .. key)
			T.expectTrue(Products.isActive(gameKey), gameKey)
			T.expectEqual(tonumber(price), gamePrice(gameKey), key)
			T.expectEqual(kind, if gameKey == "QuickBrew" then "pass" else "product")
			seen += 1
		end
		T.expectEqual(seen, #Products.activeRobuxKeys())
	end)

	T.it("every active product is bound to its Roblox id; later products are not", function()
		local active = {}
		for _, key in Products.activeRobuxKeys() do
			active[key] = true
			local id = if key == "QuickBrew" then Config.GamePassIds[key] else Config.ProductIds[key]
			T.expectTrue(type(id) == "number" and id > 0, key .. " has no id")
		end
		for key, id in Config.ProductIds do
			if not active[key] then
				T.expectEqual(id, 0, key .. " is not on sale yet")
			end
		end
	end)
end)
