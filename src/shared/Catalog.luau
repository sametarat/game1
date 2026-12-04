--!strict
-- Shared catalogue: what ingredients and results look like (names, icons, colours, rarity,
-- shop prices). Pure, no Roblox APIs.
-- Which pair makes which result is a secret kept on the server (src/server/RecipeBook.luau).

local Catalog = {}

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
	-- Placeholder visual: base ingredient model, tinted and scaled, optional effect.
	visual: { base: string, color: RGB, scale: number, effect: string? },
}

Catalog.GLOOP = "Gloop"

-- Order here is the display order in the UI.
Catalog.Ingredients = {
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

Catalog.IngredientInfo = {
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

-- Economy constants the client may show. Per-recipe sell values are computed on the server.
Catalog.GLOOP_SELL_VALUE = 1
Catalog.DISCOVERY_REWARD = {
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
		visual = { base = base, color = color, scale = scale, effect = effect },
	}
end

-- Keyed by result id.
Catalog.Results = {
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
	[Catalog.GLOOP] = result("Gloop", "Pet", "Common", "Slime", { 140, 120, 90 }, 0.8),
} :: { [string]: ResultInfo }

function Catalog.isIngredient(value: unknown): boolean
	return type(value) == "string" and Catalog.IngredientInfo[value] ~= nil
end

function Catalog.isResult(value: unknown): boolean
	return type(value) == "string" and Catalog.Results[value] ~= nil
end

-- Returns the order-independent key for a pair ("Cat+Rocket"), or nil if either value is not an ingredient.
function Catalog.makeKey(a: unknown, b: unknown): string?
	if not Catalog.isIngredient(a) or not Catalog.isIngredient(b) then
		return nil
	end
	local x, y = a :: string, b :: string
	if y < x then
		x, y = y, x
	end
	return x .. "+" .. y
end

-- Splits "Cat+Rocket" into ("Cat", "Rocket"); nil for anything that is not a valid pair key.
function Catalog.parseKey(key: unknown): (string?, string?)
	if type(key) ~= "string" then
		return nil, nil
	end
	local a, b = string.match(key, "^(%a+)%+(%a+)$")
	if not a or not b or Catalog.makeKey(a, b) ~= key then
		return nil, nil
	end
	return a, b
end

-- One-time coin reward for discovering a recipe for the first time; 0 for Gloop or unknown ids.
function Catalog.getDiscoveryReward(resultId: string): number
	local info = Catalog.Results[resultId]
	if not info or resultId == Catalog.GLOOP then
		return 0
	end
	return Catalog.DISCOVERY_REWARD[info.rarity]
end

export type BookEntry = {
	key: string,
	found: boolean,
	resultId: string?, -- nil while not found
	displayName: string, -- "???" while not found
	ingredients: string, -- "Cat + Rocket", or "? + ?" while not found
}

-- Discovery Book entries. The client only knows the recipes this player discovered
-- (key -> result id, sent by the server) and the total recipe count; the rest are "???".
function Catalog.getBookEntries(discovered: { [string]: string }, totalCount: number): { BookEntry }
	local keys = {}
	for key, resultId in discovered do
		if Catalog.parseKey(key) and Catalog.isResult(resultId) and resultId ~= Catalog.GLOOP then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	local entries = {}
	for _, key in keys do
		local a, b = Catalog.parseKey(key)
		local resultId = discovered[key]
		table.insert(entries, {
			key = key,
			found = true,
			resultId = resultId,
			displayName = Catalog.Results[resultId].displayName,
			ingredients = Catalog.IngredientInfo[a :: string].displayName
				.. " + "
				.. Catalog.IngredientInfo[b :: string].displayName,
		})
	end
	for i = #entries + 1, math.max(totalCount, #entries) do
		table.insert(entries, { key = "?" .. i, found = false, displayName = "???", ingredients = "? + ?" })
	end
	return entries
end

return Catalog
