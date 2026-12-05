local T = require("./TestLib")
local Inventory = require("../src/shared/Inventory")

return T.describe("Inventory", function()
	T.it("adds valid ingredients up to 10 slots", function()
		local inv = {}
		for _ = 1, 10 do
			T.expectTrue(Inventory.add(inv, "Kitten"))
		end
		T.expectTrue(Inventory.isFull(inv))
		T.expectTrue(not Inventory.add(inv, "Kitten"), "11th item must be refused")
		T.expectEqual(#inv, 10)
	end)

	T.it("refuses invalid ingredients", function()
		local inv = {}
		for _, bad in { "Dragon", "cat", "", 1, true, {} } :: { any } do
			T.expectTrue(not Inventory.add(inv, bad))
		end
		T.expectEqual(#inv, 0)
	end)

	T.it("validates slot numbers", function()
		local inv = { "Kitten", "Rainbow" }
		T.expectTrue(Inventory.isValidSlot(inv, 1))
		T.expectTrue(Inventory.isValidSlot(inv, 2))
		for _, bad in { 0, 3, -1, 1.5, 0 / 0, math.huge, "1", nil, {} } :: { any } do
			T.expectTrue(not Inventory.isValidSlot(inv, bad), "slot " .. tostring(bad))
		end
	end)

	T.it("takes a pair of different slots in either order", function()
		local inv = { "Kitten", "Rainbow", "Plushie", "Slime" }
		local a, b = Inventory.takePair(inv, 4, 2)
		T.expectEqual(a, "Slime")
		T.expectEqual(b, "Rainbow")
		T.expectEqual(#inv, 2)
		T.expectEqual(inv[1], "Kitten")
		T.expectEqual(inv[2], "Plushie")
	end)

	T.it("refuses same slot twice or invalid slots without changing anything", function()
		local inv = { "Kitten", "Rainbow" }
		T.expectEqual((Inventory.takePair(inv, 1, 1)), nil)
		T.expectEqual((Inventory.takePair(inv, 1, 3)), nil)
		T.expectEqual((Inventory.takePair(inv, "1", 2)), nil)
		T.expectEqual(#inv, 2)
	end)

	T.it("sanitizes stored data", function()
		local clean = Inventory.sanitize({ "Kitten", "Dragon", 5, "Rainbow" })
		T.expectEqual(#clean, 2)
		T.expectEqual(#Inventory.sanitize("junk"), 0)
		local many = {}
		for _ = 1, 15 do
			table.insert(many, "BubbleTea")
		end
		T.expectEqual(#Inventory.sanitize(many), 10)
	end)
end)
