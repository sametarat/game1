local fs = require("@lune/fs")
local T = require("./TestLib")
local PetVisual = require("../src/shared/PetVisual")
local AssetRules = require("../src/shared/AssetRules")

return T.describe("Pet visual checks and backup look", function()
	T.it("follow verdict: near the shoulder is following, far is lost", function()
		T.expectEqual(PetVisual.followVerdict(3.4), "following")
		T.expectEqual(PetVisual.followVerdict(PetVisual.offsetLength() + 3.9), "following")
		T.expectEqual(PetVisual.followVerdict(12), "lagging")
		T.expectEqual(PetVisual.followVerdict(80), "lost")
	end)

	T.it("physics: no collisions, massless extra parts, unanchored, else a problem is named", function()
		local good = {
			{ anchored = false, canCollide = false, massless = false, isMain = true },
			{ anchored = false, canCollide = false, massless = true, isMain = false },
		}
		T.expectEqual(#PetVisual.physicsProblems(good), 0)
		local bad = {
			{ anchored = true, canCollide = true, massless = false, isMain = true },
			{ anchored = false, canCollide = false, massless = false, isMain = false },
		}
		T.expectEqual(#PetVisual.physicsProblems(bad), 3)
	end)

	T.it("backup look when any mesh failed or nothing is visible", function()
		T.expectTrue(not PetVisual.needsFallback({ ["rbxassetid://1"] = "Success" }, 3))
		T.expectTrue(PetVisual.needsFallback({ ["rbxassetid://7430071123"] = "Failure" }, 3))
		T.expectTrue(PetVisual.needsFallback({}, 0))
		T.expectTrue(not PetVisual.needsFallback({}, 4)) -- placeholder pets have no meshes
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

	T.it("the server pet keeps the physics that cannot push the player", function()
		local equip = fs.readFile("src/server/EquipVisuals.luau")
		T.expectTrue(string.find(equip, "d.CanCollide = false", 1, true) ~= nil)
		T.expectTrue(string.find(equip, "d.Massless = d ~= main", 1, true) ~= nil)
		T.expectTrue(string.find(equip, "AlignPosition", 1, true) ~= nil)
		T.expectTrue(string.find(equip, "AlignOrientation", 1, true) ~= nil)
		-- The follow constraints act on the pet only, never pull on the character.
		T.expectEqual(string.find(equip, "ReactionForceEnabled = true", 1, true), nil)
		T.expectTrue(string.find(equip, "[PetEquip]", 1, true) ~= nil)
		T.expectTrue(string.find(equip, 'SetAttribute("PetId"', 1, true) ~= nil)
	end)
end)
