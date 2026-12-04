--!strict
-- SERVER ONLY: the secret recipe table (which pair makes which result) and the rules that need it.
-- Lives in ServerScriptService so clients cannot read it. Pure, tested with Lune.

local Catalog = if script
	then require(game:GetService("ReplicatedStorage").Shared.Catalog)
	else require("../shared/Catalog")

local RecipeBook = {}

-- Selling a result pays SELL_RATIO of the shop cost of its two ingredients (rounded down),
-- so buying ingredients to mix and sell always loses coins.
local SELL_RATIO = 0.5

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

-- Recipe key -> result id, and result id -> sell value.
local RECIPES: { [string]: string } = {}
local RECIPE_KEYS: { string } = {}
local SELL_VALUES: { [string]: number } = { [Catalog.GLOOP] = Catalog.GLOOP_SELL_VALUE }
for _, entry in RECIPE_LIST do
	local key = Catalog.makeKey(entry[1], entry[2])
	assert(key, "Recipe uses an unknown ingredient: " .. entry[1] .. " + " .. entry[2])
	assert(RECIPES[key] == nil, "Duplicate recipe: " .. key)
	assert(Catalog.Results[entry[3]], "Recipe has an unknown result: " .. entry[3])
	RECIPES[key] = entry[3]
	local cost = Catalog.IngredientInfo[entry[1]].price + Catalog.IngredientInfo[entry[2]].price
	SELL_VALUES[entry[3]] = math.max(1, math.floor(cost * SELL_RATIO))
	table.insert(RECIPE_KEYS, key)
end
table.sort(RECIPE_KEYS)

-- Mixes two ingredients. Returns (resultId, recipeKey) for a known recipe,
-- (GLOOP, nil) for a valid but unknown pair, or (nil, nil) for invalid input.
function RecipeBook.mix(a: unknown, b: unknown): (string?, string?)
	local key = Catalog.makeKey(a, b)
	if not key then
		return nil, nil
	end
	local resultId = RECIPES[key]
	if resultId then
		return resultId, key
	end
	return Catalog.GLOOP, nil
end

function RecipeBook.isRecipeKey(value: unknown): boolean
	return type(value) == "string" and RECIPES[value] ~= nil
end

function RecipeBook.getResultForKey(key: string): string?
	return RECIPES[key]
end

-- Sorted list of all recipe keys.
function RecipeBook.getRecipeKeys(): { string }
	return table.clone(RECIPE_KEYS)
end

function RecipeBook.getRecipeCount(): number
	return #RECIPE_KEYS
end

-- Coins for selling one of a result; 0 for unknown ids.
function RecipeBook.getSellValue(resultId: unknown): number
	return if type(resultId) == "string" then SELL_VALUES[resultId] or 0 else 0
end

-- Shop cost of the two ingredients of a pair, or nil for invalid input.
function RecipeBook.getPairCost(a: unknown, b: unknown): number?
	if not Catalog.isIngredient(a) or not Catalog.isIngredient(b) then
		return nil
	end
	return Catalog.IngredientInfo[a :: string].price + Catalog.IngredientInfo[b :: string].price
end

-- Ingredients that form a recipe together with the given one (sorted, no duplicates).
function RecipeBook.getPartners(ingredientId: unknown): { string }
	local partners = {}
	if not Catalog.isIngredient(ingredientId) then
		return partners
	end
	for _, other in Catalog.Ingredients do
		if RECIPES[Catalog.makeKey(ingredientId, other) :: string] then
			table.insert(partners, other)
		end
	end
	table.sort(partners)
	return partners
end

-- Beginner's luck: for a pair that is not a recipe, a real recipe that contains ingredient a
-- (first in key order). Returns (resultId, recipeKey), or nil if the pair is already a recipe.
function RecipeBook.getBeginnerRecipe(a: unknown, b: unknown): (string?, string?)
	local pairKey = Catalog.makeKey(a, b)
	if not pairKey or RECIPES[pairKey] then
		return nil, nil
	end
	for _, key in RECIPE_KEYS do
		local x, y = Catalog.parseKey(key)
		if x == a or y == a then
			return RECIPES[key], key
		end
	end
	return nil, nil
end

-- Discovery Book completion, 0-100 (rounded down). Ignores entries that are not real recipes.
function RecipeBook.getCompletionPercent(discovered: { [string]: boolean }): number
	local found = 0
	for key, value in discovered do
		if value == true and RECIPES[key] then
			found += 1
		end
	end
	return math.floor(found * 100 / #RECIPE_KEYS)
end

return RecipeBook
