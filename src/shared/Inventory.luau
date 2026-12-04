--!strict
-- Ingredient inventory: a compact list of ingredient ids (no holes, so it saves cleanly).
-- Slot numbers are list positions 1..#inventory.

local Recipes = if script then require(script.Parent.Recipes) else require("./Recipes")

local Inventory = {}

Inventory.MAX_SLOTS = 10

function Inventory.isFull(inventory: { string }): boolean
	return #inventory >= Inventory.MAX_SLOTS
end

function Inventory.isValidSlot(inventory: { string }, slot: unknown): boolean
	if type(slot) ~= "number" then
		return false
	end
	-- Rejects NaN, infinities and fractions.
	return slot == math.floor(slot) and slot >= 1 and slot <= #inventory
end

function Inventory.add(inventory: { string }, ingredientId: unknown): boolean
	if not Recipes.isIngredient(ingredientId) or Inventory.isFull(inventory) then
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

-- Returns a cleaned copy: only real ingredients, at most MAX_SLOTS.
function Inventory.sanitize(inventory: unknown): { string }
	local clean = {}
	if type(inventory) ~= "table" then
		return clean
	end
	for _, item in ipairs(inventory :: { any }) do
		if #clean >= Inventory.MAX_SLOTS then
			break
		end
		if Recipes.isIngredient(item) then
			table.insert(clean, item)
		end
	end
	return clean
end

return Inventory
