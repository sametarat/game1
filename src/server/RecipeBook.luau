--!strict
-- SERVER ONLY: the secret recipe table (which pair makes which result) and the rules that need it.
-- Lives in ServerScriptService so clients cannot read it. Pure, tested with Lune.

-- In Lune tests Catalog is loaded by path (`require :: any` keeps luau-lsp from resolving it).
local Catalog: typeof(require(game.ReplicatedStorage.Shared.Catalog)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Catalog)
	else (require :: any)("../shared/Catalog")

local RecipeBook = {}

-- Selling a result pays SELL_RATIO of the shop cost of its two ingredients (rounded down),
-- so buying ingredients to mix and sell always loses coins.
local SELL_RATIO = 0.5

-- Pairs are written in any order here; they are normalized into sorted keys below.
local RECIPE_LIST: { { string } } = {
	{ "Slime", "Glitter", "GalaxySlime" },
	{ "Plushie", "DinoEgg", "PlushDino" },
	{ "Shark", "Rocket", "JetShark" },
	{ "BubbleTea", "Squishy", "BobaSquishy" },
	{ "Rainbow", "Kitten", "RainbowKitty" },
	{ "Kitten", "Slime", "GooKitty" },
	{ "Kitten", "Plushie", "PlushKitty" },
	{ "Kitten", "Shark", "SharkCat" },
	{ "Kitten", "Rocket", "AstroKitty" },
	{ "Kitten", "DinoEgg", "DinoKitty" },
	{ "Kitten", "BubbleTea", "BobaCat" },
	{ "DinoEgg", "Rocket", "RocketRex" },
	{ "DinoEgg", "Rainbow", "RainbowRaptor" },
	{ "DinoEgg", "Shark", "Megalodon" },
	{ "DinoEgg", "Glitter", "CrystalDragon" },
	{ "DinoEgg", "Squishy", "DinoSquishy" },
	{ "Shark", "Slime", "SlimeShark" },
	{ "Shark", "Plushie", "PlushShark" },
	{ "Shark", "Rainbow", "RainbowShark" },
	{ "Slime", "Rainbow", "RainbowSlime" },
	{ "Slime", "Squishy", "SquishBall" },
	{ "Slime", "BubbleTea", "SlimeBoba" },
	{ "Glitter", "Rainbow", "Unicorn" },
	{ "Glitter", "Plushie", "SparkleBear" },
	{ "Glitter", "Rocket", "Firework" },
	{ "Glitter", "BubbleTea", "GlitterBoba" },
	{ "Rainbow", "Rocket", "RainbowJet" },
	{ "Rainbow", "BubbleTea", "RainbowBoba" },
	{ "Squishy", "Plushie", "MochiBun" },
	{ "Rocket", "Plushie", "Teddynaut" },
	-- Special elements (Hidden Discovery Spots), two recipes each.
	{ "Kitten", "Pearl", "PearlKitty" },
	{ "Squishy", "Pearl", "PearlMochi" },
	{ "Plushie", "RainbowDust", "DreamBear" },
	{ "Rocket", "RainbowDust", "PrismRocket" },
	{ "DinoEgg", "LavaCrystal", "EmberDragon" },
	{ "BubbleTea", "LavaCrystal", "LavaBoba" },
	{ "Slime", "SlimeCore", "SlimeKing" },
	{ "Glitter", "SlimeCore", "GlowGoo" },
	{ "Kitten", "CloudPuff", "CloudKitty" },
	{ "BubbleTea", "CloudPuff", "CloudBoba" },
	-- Winter Mix (G18e): with the Snowflake event ingredient. Discoveries stay after the event.
	{ "Kitten", "Snowflake", "SnowKitty" },
	{ "BubbleTea", "Snowflake", "HotCocoa" },
	{ "Shark", "Snowflake", "IceShark" },
	{ "DinoEgg", "Snowflake", "FrostDragon" },
	-- The secret winter recipe (G18j): both from hidden winter spots.
	{ "Carrot", "Coal", "SnowBuddy" },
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

-- A recipe with an event ingredient (G18e winter recipes): shown and counted in the book, but
-- never required for "every recipe" goals (Shiny, Explorer's Crown), so players who start after
-- the event can still reach them.
function RecipeBook.isEventKey(key: unknown): boolean
	local a, b = Catalog.parseKey(key)
	return a ~= nil and b ~= nil and (Catalog.isEventIngredient(a) or Catalog.isEventIngredient(b))
end

-- Recipes that are always possible (no event ingredient).
function RecipeBook.getPermanentCount(): number
	local n = 0
	for _, key in RECIPE_KEYS do
		if not RecipeBook.isEventKey(key) then
			n += 1
		end
	end
	return n
end

-- How many permanent recipes of `discovered` are found.
function RecipeBook.countPermanent(discovered: { [string]: boolean }): number
	local n = 0
	for key, value in discovered do
		if value == true and RECIPES[key] and not RecipeBook.isEventKey(key) then
			n += 1
		end
	end
	return n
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
	for _, other in Catalog.allIngredients() do
		if RECIPES[Catalog.makeKey(ingredientId, other) :: string] then
			table.insert(partners, other)
		end
	end
	table.sort(partners)
	return partners
end

-- Beginner's luck: for a pair that is not a recipe, a real recipe that contains ingredient a
-- (first in key order). Returns (resultId, recipeKey), or nil if the pair is already a recipe.
-- A helping recipe for the first steps (G16): an undiscovered recipe that contains `a` (or else
-- `b`, else any) that `allowed` accepts (e.g. only open ingredients). Nil if there is none.
function RecipeBook.getHelpRecipe(a: unknown, b: unknown, allowed: (string) -> boolean): (string?, string?)
	for _, wanted in { a, b } do
		for _, key in RECIPE_KEYS do
			local x, y = Catalog.parseKey(key)
			if (x == wanted or y == wanted) and allowed(key) then
				return RECIPES[key], key
			end
		end
	end
	-- Neither ingredient has one left: any allowed recipe (the book shows its real pair).
	for _, key in RECIPE_KEYS do
		if allowed(key) then
			return RECIPES[key], key
		end
	end
	return nil, nil
end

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
