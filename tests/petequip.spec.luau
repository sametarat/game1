local T = require("./TestLib")
local PetEquip = require("../src/shared/PetEquip")
local Catalog = require("../src/shared/Catalog")
local PlayerData = require("../src/server/PlayerData")
local CraftResult = require("../src/server/CraftResult")

-- Brews a + b to the end (no Mystery Egg: Common results only here).
local function brew(data, a: string, b: string)
	table.insert(data.inventory, a)
	table.insert(data.inventory, b)
	local n = #data.inventory
	assert(PlayerData.startBrew(data, n - 1, n))
	return PlayerData.finishBrew(data, 0) :: any
end

return T.describe("Pets: auto-equip and the Equip button", function()
	T.it("Gloop is not a real pet; gear is not a pet", function()
		T.expectTrue(PetEquip.isPet("PlushShark"))
		T.expectTrue(not PetEquip.isPet(Catalog.GLOOP))
		T.expectTrue(not PetEquip.isPet("RainbowSlime"))
		T.expectTrue(not PetEquip.isPet("Nope"))
		T.expectTrue(not PetEquip.ownsPet({ [Catalog.GLOOP] = 3, RainbowSlime = 1 }))
		T.expectTrue(PetEquip.ownsPet({ PlushShark = 1 }))
	end)

	T.it("the first pet is equipped by itself and the client is told", function()
		local d = PlayerData.newTemplate()
		d.stats.totalMixes = 5 -- no beginner's luck
		local outcome = brew(d, "Shark", "Plushie")
		T.expectEqual(outcome.resultId, "PlushShark")
		T.expectTrue(outcome.autoEquipped)
		T.expectEqual(d.equipped, "PlushShark")
		local payload = CraftResult.build(outcome, d.discovered, CraftResult.newServerFirsts())
		T.expectTrue(payload.autoEquipped)
		-- Saved: it survives a save/load clean-up (and comes back on respawn from data.equipped).
		PlayerData.sanitize(d)
		T.expectEqual(d.equipped, "PlushShark")
	end)

	T.it("later pets are not auto-equipped; gear and Gloop never are", function()
		local d = PlayerData.newTemplate()
		d.stats.totalMixes = 5
		local gear = brew(d, "Slime", "Rainbow")
		T.expectTrue(not gear.autoEquipped)
		T.expectEqual(d.equipped, "")
		local gloop = brew(d, "BubbleTea", "DinoEgg")
		T.expectEqual(gloop.resultId, Catalog.GLOOP)
		T.expectTrue(not gloop.autoEquipped)
		T.expectEqual(d.equipped, "")
		T.expectTrue(brew(d, "Shark", "Plushie").autoEquipped)
		local second = brew(d, "Kitten", "Plushie")
		T.expectTrue(not second.autoEquipped)
		T.expectEqual(d.equipped, "PlushShark")
	end)

	T.it("a pet from a Mystery Egg is auto-equipped if it is the first", function()
		local d = PlayerData.newTemplate()
		d.pendingEgg = { resultId = "SharkCat", recipeKey = "Kitten+Shark", zone = 1, spot = 1, createdAt = 0 }
		local outcome = PlayerData.breakEgg(d) :: any
		T.expectTrue(outcome.autoEquipped)
		T.expectEqual(d.equipped, "SharkCat")
	end)

	T.it("result card button: Equip for later pets, Wear it now for egg gear, none otherwise", function()
		T.expectEqual(PetEquip.cardButton("PlushShark", false, "", false), "result.equipPet")
		T.expectEqual(PetEquip.cardButton("PlushShark", true, "PlushShark", false), nil) -- auto-equipped
		T.expectEqual(PetEquip.cardButton("PlushShark", false, "PlushShark", false), nil) -- already on
		T.expectEqual(PetEquip.cardButton("SharkCat", false, "PlushShark", true), "result.equipPet")
		T.expectEqual(PetEquip.cardButton("Firework", false, "", true), "result.equipNow")
		T.expectEqual(PetEquip.cardButton("Firework", false, "", false), nil)
		T.expectEqual(PetEquip.cardButton(Catalog.GLOOP, false, "", false), nil)
	end)
end)
