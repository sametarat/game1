--!strict
-- What each boutique card and the character screen's strip show (G12). Pure, tested with Lune;
-- Client.BoutiqueView draws it. Honest by design: real prices only, no timers, no "x left".

local Catalog = if script then require(script.Parent.Catalog) else require("./Catalog")
local Products = if script then require(script.Parent.Products) else require("./Products")
local Slots = if script then require(script.Parent.Slots) else require("./Slots")

local BoutiqueCards = {}

-- Boutique tabs: one per sold slot, then Extras (sets, Quick Cauldron, Ingredient Pack).
BoutiqueCards.TABS = { "Hat", "Back", "Aura", "Trail", "MixEffect", "Extras" }

-- (Item, restated: the conditional require above hides the exported type.)
type Item = {
	id: string,
	slot: string,
	priceType: string,
	price: number,
	achievement: string?,
	active: boolean,
	look: { colors: { { number } }, style: string },
}

export type CardStatus = "worn" | "owned" | "buy" | "soon" | "locked"
export type Card = {
	id: string,
	status: CardStatus,
	priceType: string, -- "robux" | "coin" | "achievement"
	price: number,
	canTry: boolean,
	affordable: boolean?, -- coin items: enough coins now (the button still works, the server checks)
	progress: { have: number, need: number }?, -- achievement items
}

type StateLike = {
	coins: number,
	owned: { [string]: boolean },
	wearing: { [string]: string },
	achievements: { [string]: { have: number, need: number } },
}

-- Items of one tab, in catalog order.
function BoutiqueCards.itemsFor(tab: string): { Item }
	local list: { Item } = {}
	for _, item in Products.Items do
		-- Inactive items are not shown at all (no "coming soon" either; G12e).
		if item.slot == tab and item.active then
			table.insert(list, item :: any)
		end
	end
	return list
end

function BoutiqueCards.card(item: Item, state: StateLike, productIds: { [string]: number }): Card
	local status: CardStatus
	if state.wearing[item.slot] == item.id then
		status = "worn"
	elseif state.owned[item.id] then
		status = "owned"
	elseif item.priceType == "achievement" then
		status = "locked"
	elseif item.priceType == "robux" and (productIds[item.id] or 0) == 0 then
		status = "soon"
	else
		status = "buy"
	end
	local progress = nil
	if item.achievement then
		progress = state.achievements[item.achievement]
	end
	return {
		id = item.id,
		status = status,
		priceType = item.priceType,
		price = item.price,
		canTry = true,
		affordable = if item.priceType == "coin" then state.coins >= item.price else nil,
		progress = progress,
	}
end

export type SetOffer = {
	set: string,
	status: "deal" | "partly" | "owned" | "soon",
	price: number, -- Products.SET_PRICE
	sum: number, -- the real sum of the five piece prices (no invented "was" price)
}

-- The whole-set offer: only for players who own none of the pieces (nobody pays twice).
function BoutiqueCards.setOffer(set: string, owned: { [string]: boolean }, productIds: { [string]: number }): SetOffer
	local have = 0
	local items = Products.setItems(set)
	for _, item in items do
		if owned[item.id] then
			have += 1
		end
	end
	local status: "deal" | "partly" | "owned" | "soon"
	if have == #items then
		status = "owned"
	elseif have > 0 then
		status = "partly"
	elseif (productIds[Products.setProductKey(set)] or 0) == 0 then
		status = "soon"
	else
		status = "deal"
	end
	return { set = set, status = status, price = Products.SET_PRICE, sum = Products.setSum(set) }
end

-- Sets on sale now (Extras tab, mannequins).
function BoutiqueCards.activeSets(): { string }
	local list = {}
	for _, set in Products.SETS do
		if Products.ACTIVE_SETS[set] then
			table.insert(list, set)
		end
	end
	return list
end

-- Everything the player can put on, for the character screen's strip: boutique items they own,
-- then their pets and gear (one card per kind, however many they have).
function BoutiqueCards.wearables(owned: { [string]: boolean }, collection: { [string]: number }): { string }
	local list = {}
	for _, item in Products.Items do
		if owned[item.id] then
			table.insert(list, item.id)
		end
	end
	local results = {}
	for id, count in collection do
		if count > 0 and Catalog.isResult(id) and id ~= Catalog.GLOOP and Slots.slotOf(id) then
			table.insert(results, id)
		end
	end
	table.sort(results, function(a, b)
		local sa: string, sb: string = Slots.slotOf(a) or "", Slots.slotOf(b) or ""
		if sa ~= sb then
			return sa == "Follower"
		end
		return a < b
	end)
	for _, id in results do
		table.insert(list, id)
	end
	return list
end

-- Character screen while dragging/selecting `itemId`: "fit" glows, "fade" dims.
function BoutiqueCards.slotHighlight(itemId: string?): { [string]: "fit" | "fade" | "normal" }
	local result: { [string]: "fit" | "fade" | "normal" } = {}
	local fit: string? = if itemId then Slots.slotOf(itemId) else nil
	for _, slot in Slots.ORDER do
		result[slot] = (if not itemId then "normal" elseif slot == fit then "fit" else "fade") :: any
	end
	return result
end

return BoutiqueCards
