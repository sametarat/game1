--!strict
-- Which inventory slots the player has picked for mixing. Pure helper for the client UI.

local Selection = {}

-- Returns a new list: tapping a selected slot unselects it; tapping a new slot adds it,
-- dropping the oldest pick when already at max.
function Selection.toggle(selected: { number }, slot: number, max: number): { number }
	local result = table.clone(selected)
	local index = table.find(result, slot)
	if index then
		table.remove(result, index)
		return result
	end
	if #result >= max then
		table.remove(result, 1)
	end
	table.insert(result, slot)
	return result
end

return Selection
