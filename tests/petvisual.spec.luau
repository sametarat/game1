local fs = require("@lune/fs")
local T = require("./TestLib")
local PetVisual = require("../src/shared/PetVisual")
local AssetRules = require("../src/shared/AssetRules")

return T.describe("Pet visual checks and backup look", function()
	T.it("backup look when any mesh failed or nothing is visible", function()
		T.expectTrue(not PetVisual.needsFallback(3, 0)) -- the Studio model is used as it is
		T.expectTrue(PetVisual.needsFallback(0, 0)) -- nothing visible
		T.expectTrue(PetVisual.needsFallback(3, 1)) -- a MeshPart of size 0
		T.expectTrue(not PetVisual.needsFallback(4, 0)) -- placeholder pets have no meshes
	end)

	T.it("content ids are unique, sorted and skip empty values", function()
		local ids = PetVisual.contentIds({ "rbxassetid://2", "", "rbxassetid://1", "rbxassetid://2" })
		T.expectEqual(table.concat(ids, ","), "rbxassetid://1,rbxassetid://2")
	end)

	T.it("the 7430071xxx series is marked in the mesh report", function()
		T.expectTrue(AssetRules.isBlockedSeries("rbxassetid://7430071555"))
		T.expectTrue(not AssetRules.isBlockedSeries("rbxassetid://1743007100"))
		T.expectTrue(not AssetRules.isBlockedSeries(""))
	end)

	T.it("the server keeps no pet model or physics: only the PetId attribute (G14)", function()
		local equip = fs.readFile("src/server/EquipVisuals.luau")
		T.expectTrue(string.find(equip, 'SetAttribute("PetId"', 1, true) ~= nil)
		for _, banned in { "AlignPosition", "AlignOrientation", "SetNetworkOwner", "PetTarget", "PetAttachment" } do
			T.expectEqual(string.find(equip, banned, 1, true), nil, banned)
		end
		local pets = fs.readFile("src/client/Pets.luau")
		T.expectTrue(string.find(pets, "d.Anchored = true", 1, true) ~= nil)
		T.expectTrue(string.find(pets, "d.CanCollide = false", 1, true) ~= nil)
		T.expectTrue(string.find(pets, "PlayerRemoving", 1, true) ~= nil, "pets of leaving players are removed")
	end)

	T.it("pets are big enough to notice; Epic a bit bigger, never above the cap (G12d)", function()
		T.expectEqual(PetVisual.sizeFor("Common", 1), 3.2)
		T.expectEqual(PetVisual.sizeFor("Rare", 1.5), 3.2)
		T.expectEqual(PetVisual.sizeFor("Epic", 1), 3.2)
		T.expectEqual(PetVisual.sizeFor("Epic", 1.2), 3.2 * 1.2)
		T.expectEqual(PetVisual.sizeFor("Epic", 3), PetVisual.EPIC_MAX_SIZE)
	end)

	T.it("the pet stands front-right, 3-3.5 studs to the side, within 5 studs", function()
		local o = PetVisual.OFFSET
		T.expectTrue(o[1] >= 3 and o[1] <= 3.5, "side")
		T.expectTrue(o[3] < 0, "in front (-z)")
		T.expectTrue(PetVisual.offsetLength() < 5, "within 5 studs")
	end)

	T.it("rings only for Rare and Epic", function()
		T.expectEqual(PetVisual.RING_COLORS.Common, nil)
		T.expectTrue(PetVisual.RING_COLORS.Epic ~= nil)
		T.expectTrue(PetVisual.RING_COLORS.Rare ~= nil)
	end)
end)
