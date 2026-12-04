--!strict
-- Pure recipe data and mixing rules. No Roblox APIs, so it can be tested with Lune.

local Recipes = {}

export type ResultKind = "Pet" | "Gear"
export type Rarity = "Common" | "Rare" | "Epic"
export type RGB = { number } -- {r, g, b}, 0-255

export type IngredientInfo = {
	displayName: string,
	icon: string, -- emoji shown above spawn points and in the UI
	price: number, -- shop price in coins
	color: RGB,
}

export type ResultInfo = {
	displayName: string,
	kind: ResultKind,
	rarity: Rarity,
	sellValue: number, -- coins for each repeat sale; always below the ingredient cost (see below)
	-- Placeholder visual: base ingredient model, tinted and scaled, optional effect.
	visual: { base: string, color: RGB, scale: number, effect: string? },
}

Recipes.GLOOP = "Gloop"

-- Order here is the display order in the UI.
Recipes.Ingredients = {
	"Cat",
	"Rocket",
	"Pizza",
	"Volcano",
	"Ghost",
	"Skateboard",
	"Ice",
	"Lightning",
	"Slime",
	"Banana",
}

Recipes.IngredientInfo = {
	Cat = { displayName = "Cat", icon = "🐱", price = 10, color = { 255, 170, 80 } },
	Rocket = { displayName = "Rocket", icon = "🚀", price = 15, color = { 220, 60, 60 } },
	Pizza = { displayName = "Pizza", icon = "🍕", price = 8, color = { 250, 200, 90 } },
	Volcano = { displayName = "Volcano", icon = "🌋", price = 20, color = { 120, 50, 30 } },
	Ghost = { displayName = "Ghost", icon = "👻", price = 15, color = { 235, 235, 255 } },
	Skateboard = { displayName = "Skateboard", icon = "🛹", price = 10, color = { 60, 60, 70 } },
	Ice = { displayName = "Ice", icon = "🧊", price = 8, color = { 150, 220, 255 } },
	Lightning = { displayName = "Lightning", icon = "⚡", price = 20, color = { 255, 240, 60 } },
	Slime = { displayName = "Slime", icon = "🟢", price = 8, color = { 110, 230, 90 } },
	Banana = { displayName = "Banana", icon = "🍌", price = 5, color = { 255, 225, 70 } },
} :: { [string]: IngredientInfo }

-- Economy rules:
-- * Selling a result pays SELL_RATIO of the shop cost of its two ingredients (rounded down),
--   so buying ingredients to mix and sell always loses coins.
-- * The real reward is a one-time coin bonus for the first discovery of each recipe.
local SELL_RATIO = 0.5
Recipes.GLOOP_SELL_VALUE = 1
Recipes.DISCOVERY_REWARD = {
	Common = 50,
	Rare = 100,
	Epic = 200,
} :: { [Rarity]: number }

local function result(
	displayName: string,
	kind: ResultKind,
	rarity: Rarity,
	base: string,
	color: RGB,
	scale: number,
	effect: string?
): ResultInfo
	return {
		displayName = displayName,
		kind = kind,
		rarity = rarity,
		sellValue = 0, -- set from the recipe's ingredient cost below
		visual = { base = base, color = color, scale = scale, effect = effect },
	}
end

-- Keyed by result id.
Recipes.Results = {
	AstroCat = result("Astro Cat", "Pet", "Rare", "Cat", { 200, 200, 255 }, 1, "Sparkles"),
	PizzaCat = result("Pizza Cat", "Pet", "Common", "Cat", { 250, 190, 80 }, 1),
	GhostKitty = result("Ghost Kitty", "Pet", "Rare", "Cat", { 240, 240, 255 }, 1, "Smoke"),
	SnowLeopard = result("Snow Leopard", "Pet", "Rare", "Cat", { 230, 245, 255 }, 1.2),
	ZapCat = result("Zap Cat", "Pet", "Epic", "Cat", { 255, 240, 60 }, 1, "Sparkles"),
	GooCat = result("Goo Cat", "Pet", "Common", "Cat", { 110, 230, 90 }, 1),
	BananaCat = result("Banana Cat", "Pet", "Common", "Cat", { 255, 225, 70 }, 1),
	SkaterCat = result("Skater Cat", "Pet", "Common", "Cat", { 255, 170, 80 }, 1),
	LavaLion = result("Lava Lion", "Pet", "Epic", "Cat", { 230, 80, 20 }, 1.4, "Fire"),
	MegaCat = result("Mega Cat", "Pet", "Rare", "Cat", { 255, 170, 80 }, 2),
	DeliveryRocket = result("Delivery Rocket", "Gear", "Common", "Rocket", { 250, 200, 90 }, 1),
	RocketBoard = result("Rocket Board", "Gear", "Rare", "Skateboard", { 220, 60, 60 }, 1, "Fire"),
	PhantomJet = result("Phantom Jet", "Gear", "Epic", "Rocket", { 235, 235, 255 }, 1, "Smoke"),
	ThunderRocket = result("Thunder Rocket", "Gear", "Epic", "Rocket", { 255, 240, 60 }, 1.2, "Sparkles"),
	BananaRocket = result("Banana Rocket", "Gear", "Common", "Rocket", { 255, 225, 70 }, 1),
	SteamCloud = result("Steam Cloud", "Pet", "Rare", "Ghost", { 200, 200, 200 }, 1.2, "Smoke"),
	LavaPizza = result("Lava Pizza", "Gear", "Rare", "Pizza", { 230, 80, 20 }, 1, "Fire"),
	HauntedPizza = result("Haunted Pizza", "Gear", "Common", "Pizza", { 200, 200, 255 }, 1, "Smoke"),
	FrozenPizza = result("Frozen Pizza", "Gear", "Common", "Pizza", { 150, 220, 255 }, 1),
	BananaPizza = result("Banana Pizza", "Gear", "Common", "Pizza", { 255, 225, 70 }, 1),
	BananaPeelBoard = result("Banana Peel Board", "Gear", "Common", "Skateboard", { 255, 225, 70 }, 1),
	BananaBlob = result("Banana Blob", "Pet", "Common", "Slime", { 255, 225, 70 }, 1),
	EctoBlob = result("Ecto Blob", "Pet", "Rare", "Slime", { 170, 255, 170 }, 1, "Smoke"),
	Slushie = result("Slushie", "Gear", "Common", "Ice", { 110, 230, 200 }, 1),
	ElectroJelly = result("Electro Jelly", "Pet", "Rare", "Slime", { 255, 240, 60 }, 1, "Sparkles"),
	ThunderDragon = result("Thunder Dragon", "Pet", "Epic", "Volcano", { 80, 80, 200 }, 1.5, "Sparkles"),
	FrostSpirit = result("Frost Spirit", "Pet", "Rare", "Ghost", { 150, 220, 255 }, 1, "Sparkles"),
	IceSkates = result("Ice Skates", "Gear", "Common", "Skateboard", { 150, 220, 255 }, 1),
	HoverBoard = result("Hover Board", "Gear", "Epic", "Skateboard", { 255, 240, 60 }, 1, "Sparkles"),
	MagmaSlug = result("Magma Slug", "Pet", "Rare", "Slime", { 230, 80, 20 }, 1, "Fire"),
	[Recipes.GLOOP] = result("Gloop", "Pet", "Common", "Slime", { 140, 120, 90 }, 0.8),
} :: { [string]: ResultInfo }
-- Gloop is not a recipe: it is the fallback for unknown pairs and is worth the least.
Recipes.Results[Recipes.GLOOP].sellValue = Recipes.GLOOP_SELL_VALUE

-- Pairs are written in any order here; they are normalized into sorted keys below.
local RECIPE_LIST: { { string } } = {
	{ "Cat", "Rocket", "AstroCat" },
	{ "Cat", "Pizza", "PizzaCat" },
	{ "Cat", "Ghost", "GhostKitty" },
	{ "Cat", "Ice", "SnowLeopard" },
	{ "Cat", "Lightning", "ZapCat" },
	{ "Cat", "Slime", "GooCat" },
	{ "Cat", "Banana", "BananaCat" },
	{ "Cat", "Skateboard", "SkaterCat" },
	{ "Cat", "Volcano", "LavaLion" },
	{ "Cat", "Cat", "MegaCat" },
	{ "Rocket", "Pizza", "DeliveryRocket" },
	{ "Rocket", "Skateboard", "RocketBoard" },
	{ "Rocket", "Ghost", "PhantomJet" },
	{ "Rocket", "Lightning", "ThunderRocket" },
	{ "Rocket", "Banana", "BananaRocket" },
	{ "Ice", "Volcano", "SteamCloud" },
	{ "Pizza", "Volcano", "LavaPizza" },
	{ "Pizza", "Ghost", "HauntedPizza" },
	{ "Pizza", "Ice", "FrozenPizza" },
	{ "Pizza", "Banana", "BananaPizza" },
	{ "Skateboard", "Banana", "BananaPeelBoard" },
	{ "Slime", "Banana", "BananaBlob" },
	{ "Ghost", "Slime", "EctoBlob" },
	{ "Ice", "Slime", "Slushie" },
	{ "Lightning", "Slime", "ElectroJelly" },
	{ "Lightning", "Volcano", "ThunderDragon" },
	{ "Ghost", "Ice", "FrostSpirit" },
	{ "Ice", "Skateboard", "IceSkates" },
	{ "Lightning", "Skateboard", "HoverBoard" },
	{ "Slime", "Volcano", "MagmaSlug" },
}

function Recipes.isIngredient(value: unknown): boolean
	return type(value) == "string" and Recipes.IngredientInfo[value] ~= nil
end

-- Returns the order-independent key for a pair ("Cat+Rocket"), or nil if either value is not an ingredient.
function Recipes.makeKey(a: unknown, b: unknown): string?
	if not Recipes.isIngredient(a) or not Recipes.isIngredient(b) then
		return nil
	end
	local x, y = a :: string, b :: string
	if y < x then
		x, y = y, x
	end
	return x .. "+" .. y
end

-- Recipe key -> result id.
local RECIPES: { [string]: string } = {}
local RECIPE_KEYS: { string } = {}
for _, entry in RECIPE_LIST do
	local key = Recipes.makeKey(entry[1], entry[2])
	assert(key, "Recipe uses an unknown ingredient: " .. entry[1] .. " + " .. entry[2])
	assert(RECIPES[key] == nil, "Duplicate recipe: " .. key)
	assert(Recipes.Results[entry[3]], "Recipe has an unknown result: " .. entry[3])
	RECIPES[key] = entry[3]
	local cost = Recipes.IngredientInfo[entry[1]].price + Recipes.IngredientInfo[entry[2]].price
	Recipes.Results[entry[3]].sellValue = math.max(1, math.floor(cost * SELL_RATIO))
	table.insert(RECIPE_KEYS, key)
end
table.sort(RECIPE_KEYS)

-- Mixes two ingredients. Returns (resultId, recipeKey) for a known recipe,
-- (GLOOP, nil) for a valid but unknown pair, or (nil, nil) for invalid input.
function Recipes.mix(a: unknown, b: unknown): (string?, string?)
	local key = Recipes.makeKey(a, b)
	if not key then
		return nil, nil
	end
	local resultId = RECIPES[key]
	if resultId then
		return resultId, key
	end
	return Recipes.GLOOP, nil
end

-- Ingredients that form a recipe together with the given one (sorted, no duplicates).
function Recipes.getPartners(ingredientId: unknown): { string }
	local partners = {}
	if not Recipes.isIngredient(ingredientId) then
		return partners
	end
	for _, other in Recipes.Ingredients do
		if RECIPES[Recipes.makeKey(ingredientId, other) :: string] then
			table.insert(partners, other)
		end
	end
	table.sort(partners)
	return partners
end

-- Beginner's luck: for a pair that is not a recipe, a real recipe that contains ingredient a
-- (first in key order). Returns (resultId, recipeKey), or nil if the pair is already a recipe.
function Recipes.getBeginnerRecipe(a: unknown, b: unknown): (string?, string?)
	if not Recipes.makeKey(a, b) or Recipes.isRecipeKey(Recipes.makeKey(a, b)) then
		return nil, nil
	end
	for _, key in RECIPE_KEYS do
		local x, y = string.match(key, "^(%a+)%+(%a+)$")
		if x == a or y == a then
			return RECIPES[key], key
		end
	end
	return nil, nil
end

function Recipes.isRecipeKey(value: unknown): boolean
	return type(value) == "string" and RECIPES[value] ~= nil
end

function Recipes.getResultForKey(key: string): string?
	return RECIPES[key]
end

-- Sorted list of all recipe keys (for the Discovery Book).
-- Shop cost of the two ingredients of a pair, or nil for invalid input.
function Recipes.getPairCost(a: unknown, b: unknown): number?
	if not Recipes.isIngredient(a) or not Recipes.isIngredient(b) then
		return nil
	end
	return Recipes.IngredientInfo[a :: string].price + Recipes.IngredientInfo[b :: string].price
end

-- One-time coin reward for discovering a recipe for the first time; 0 for Gloop or unknown ids.
function Recipes.getDiscoveryReward(resultId: string): number
	local info = Recipes.Results[resultId]
	if not info or resultId == Recipes.GLOOP then
		return 0
	end
	return Recipes.DISCOVERY_REWARD[info.rarity]
end

function Recipes.getRecipeKeys(): { string }
	return table.clone(RECIPE_KEYS)
end

function Recipes.getRecipeCount(): number
	return #RECIPE_KEYS
end

export type BookEntry = {
	key: string,
	found: boolean,
	resultId: string?, -- nil while not found
	displayName: string, -- "???" while not found
	ingredients: string, -- "Cat + Rocket", or "? + ?" while not found
}

-- Discovery Book entries in a stable order. Undiscovered recipes reveal nothing.
function Recipes.getBookEntries(discovered: { [string]: boolean }): { BookEntry }
	local entries = {}
	for _, key in RECIPE_KEYS do
		if discovered[key] == true then
			local resultId = RECIPES[key]
			local a, b = string.match(key, "^(%a+)%+(%a+)$")
			table.insert(entries, {
				key = key,
				found = true,
				resultId = resultId,
				displayName = Recipes.Results[resultId].displayName,
				ingredients = Recipes.IngredientInfo[a :: string].displayName
					.. " + "
					.. Recipes.IngredientInfo[b :: string].displayName,
			})
		else
			table.insert(entries, { key = key, found = false, displayName = "???", ingredients = "? + ?" })
		end
	end
	return entries
end

-- Discovery Book completion, 0-100 (rounded down). Ignores entries that are not real recipes.
function Recipes.getCompletionPercent(discovered: { [string]: boolean }): number
	local found = 0
	for key, value in discovered do
		if value == true and RECIPES[key] then
			found += 1
		end
	end
	return math.floor(found * 100 / #RECIPE_KEYS)
end

return Recipes
