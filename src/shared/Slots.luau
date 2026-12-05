--!strict
-- Character slots (G12, docs/TASARIM.md "Butik ve satışlar"): which item fits which slot.
-- Pure, tested with Lune. Follower (pets) and Hand (gear) only take results found by mixing;
-- the other five take boutique items (Shared.Products).

local Catalog = if script then require(script.Parent.Catalog) else require("./Catalog")
local Products = if script then require(script.Parent.Products) else require("./Products")

local Slots = {}

export type Slot = "Hat" | "Back" | "Aura" | "Trail" | "MixEffect" | "Follower" | "Hand"

-- Display order on the character screen (clockwise from the top) with their icons.
Slots.ORDER = { "Hat", "Back", "Aura", "Trail", "MixEffect", "Follower", "Hand" } :: { Slot }
Slots.ICONS = {
	Hat = "🎩",
	Back = "🦸",
	Aura = "✨",
	Trail = "💨",
	MixEffect = "💥",
	Follower = "🐾",
	Hand = "🤚",
} :: { [string]: string }

-- Slots that only mixing can fill (never sold).
Slots.MIX_ONLY = { Follower = true, Hand = true } :: { [string]: boolean }

function Slots.isSlot(value: unknown): boolean
	return type(value) == "string" and Slots.ICONS[value] ~= nil
end

-- The slot an item belongs in, or nil (ingredients, Gloop, unknown ids).
function Slots.slotOf(itemId: unknown): Slot?
	if type(itemId) ~= "string" then
		return nil
	end
	local product = Products.get(itemId)
	if product then
		return product.slot :: Slot
	end
	local result = Catalog.Results[itemId]
	if result then
		if result.kind == "Pet" then
			return "Follower"
		elseif result.kind == "Gear" then
			return "Hand"
		end
	end
	return nil
end

function Slots.fits(itemId: unknown, slot: unknown): boolean
	return Slots.isSlot(slot) and Slots.slotOf(itemId) == slot
end

return Slots
