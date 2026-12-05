--!strict
-- Where a new item flies on screen (docs/mix-efektleri-tasarim.md section 3, M3 / Ö2).
-- Pure, tested with Lune; the HUD maps the target names to its buttons and plays the flight.

local Catalog = if script then require(script.Parent.Catalog) else require("./Catalog")

local FlyTarget = {}

export type Category = "Ingredient" | "Pet" | "Gear" | "Wear"

-- One destination: a bag slot ("slot", index) or a HUD button ("items", "book", "wardrobe").
export type Target = { kind: string, index: number? }

export type Plan = {
	targets: { Target }, -- the item flies to the first; the others get the "+1" too
	bounce: boolean, -- bag full: the icon bounces off the bag and the item stays in the world
}

export type InventoryState = { used: number, max: number, hasWardrobe: boolean? }

-- Same target within this many seconds: "+2", "+3" instead of another "+1".
FlyTarget.MERGE_SECONDS = 0.5

function FlyTarget.resolve(category: Category, inventory: InventoryState, isNewForPlayer: boolean): Plan
	local targets: { Target } = {}
	local bounce = false
	if category == "Ingredient" then
		if inventory.used >= inventory.max then
			-- Nothing is lost: the ingredient stays where it was and can be picked up later.
			bounce = true
			table.insert(targets, { kind = "bag" })
		else
			table.insert(targets, { kind = "slot", index = inventory.used + 1 })
		end
	elseif category == "Wear" then
		-- Until the Wardrobe exists, clothes live in Items.
		table.insert(targets, { kind = if inventory.hasWardrobe then "wardrobe" else "items" })
	else
		-- Pets and Gear are both kept (and equipped) from Items in this game.
		table.insert(targets, { kind = "items" })
	end
	if isNewForPlayer and category ~= "Ingredient" then
		table.insert(targets, { kind = "book" })
	end
	return { targets = targets, bounce = bounce }
end

-- A short key for a target ("slot3", "items").
function FlyTarget.key(target: Target): string
	return if target.index then target.kind .. target.index else target.kind
end

-- Counts arrivals per target so close ones show "+2", "+3". Returns the number to show.
export type Counter = { [string]: { count: number, at: number } }

function FlyTarget.arrive(counter: Counter, key: string, now: number): number
	local last = counter[key]
	if last and now - last.at <= FlyTarget.MERGE_SECONDS then
		last.count += 1
		last.at = now
		return last.count
	end
	counter[key] = { count = 1, at = now }
	return 1
end

-- Emoji for the flying icon: an ingredient's own icon, a result's main ingredient icon.
function FlyTarget.icon(itemId: string): string
	local ingredient = Catalog.IngredientInfo[itemId]
	if ingredient then
		return ingredient.icon
	end
	local result = Catalog.Results[itemId]
	if result then
		local base = Catalog.IngredientInfo[result.visual.base]
		return if base then base.icon else "❔"
	end
	return "❔"
end

-- Point on the 3-point curve start -> control (above the middle) -> finish, t in 0..1.
-- Works on {x, y} tables so it stays free of Roblox types.
function FlyTarget.curve(
	from: { x: number, y: number },
	to: { x: number, y: number },
	lift: number,
	t: number
): (number, number)
	local cx = (from.x + to.x) / 2
	local cy = math.min(from.y, to.y) - lift
	local u = 1 - t
	return u * u * from.x + 2 * u * t * cx + t * t * to.x, u * u * from.y + 2 * u * t * cy + t * t * to.y
end

return FlyTarget
