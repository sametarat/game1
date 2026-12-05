--!strict
-- Ingredient inventory: a compact list of ingredient ids (no holes, so it saves cleanly).
-- Slot numbers are list positions 1..#inventory.

local Catalog = if script then require(script.Parent.Catalog) else require("./Catalog")

local Inventory = {}

Inventory.MAX_SLOTS = 10

-- `capacity` is the player's bag size (Big Bag upgrade, Shared.Progression); default MAX_SLOTS.
function Inventory.isFull(inventory: { string }, capacity: number?): boolean
	return #inventory >= (capacity or Inventory.MAX_SLOTS)
end

function Inventory.isValidSlot(inventory: { string }, slot: unknown): boolean
	if type(slot) ~= "number" then
		return false
	end
	-- Rejects NaN, infinities and fractions.
	return slot == math.floor(slot) and slot >= 1 and slot <= #inventory
end

function Inventory.add(inventory: { string }, ingredientId: unknown, capacity: number?): boolean
	if not Catalog.isIngredient(ingredientId) or Inventory.isFull(inventory, capacity) then
		return false
	end
	table.insert(inventory, ingredientId :: string)
	return true
end

-- Removes two different slots and returns their ingredients, or nil if the slots are invalid.
function Inventory.takePair(inventory: { string }, slotA: unknown, slotB: unknown): (string?, string?)
	if not Inventory.isValidSlot(inventory, slotA) or not Inventory.isValidSlot(inventory, slotB) then
		return nil, nil
	end
	local a, b = slotA :: number, slotB :: number
	if a == b then
		return nil, nil
	end
	local itemA, itemB = inventory[a], inventory[b]
	-- Remove the higher slot first so the lower index stays valid.
	table.remove(inventory, math.max(a, b))
	table.remove(inventory, math.min(a, b))
	return itemA, itemB
end

-- Returns a cleaned copy: only real ingredients, at most `capacity` (default MAX_SLOTS).
function Inventory.sanitize(inventory: unknown, capacity: number?): { string }
	local clean = {}
	if type(inventory) ~= "table" then
		return clean
	end
	for _, item in ipairs(inventory :: { any }) do
		if #clean >= (capacity or Inventory.MAX_SLOTS) then
			break
		end
		if Catalog.isIngredient(item) then
			table.insert(clean, item)
		end
	end
	return clean
end

return Inventory
