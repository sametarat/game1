--!strict
-- Shared catalogue: what ingredients and results look like (icons, colours, rarity, shop prices). Pure, no Roblox APIs.
-- Which pair makes which result is a secret kept on the server (src/server/RecipeBook.luau).

local Catalog = {}

export type ResultKind = "Pet" | "Gear"
export type Rarity = "Common" | "Rare" | "Epic"
export type RGB = { number } -- {r, g, b}, 0-255

export type IngredientInfo = {
	icon: string, -- emoji shown above spawn points and in the UI
	price: number, -- shop price in coins (for secret elements: only their worth for sell values)
	color: RGB,
	secret: boolean?, -- special element: only from Hidden Discovery Spots, never in the shop
	catalyst: string?, -- transformation catalyst mark (design 4.8): Water, Light, Fire, Nature, Ice
	event: string?, -- event ingredient (G18e): only from that event's snow piles, never in the shop
}

-- Looks only; names live in Shared.Strings ("ingredient.<id>", "result.<id>").
export type ResultInfo = {
	kind: ResultKind,
	rarity: Rarity,
	-- Placeholder visual until a Studio model exists: the shapes of the two ingredients
	-- (base is the main body, extra is added on), tinted with color, optional effect.
	visual: { base: string, extra: string?, color: RGB, scale: number, effect: string? },
}

Catalog.GLOOP = "Gloop"

-- Order here is the display order in the UI.
Catalog.Ingredients = {
	"Kitten",
	"Plushie",
	"BubbleTea",
	"Slime",
	"Squishy",
	"Glitter",
	"Shark",
	"Rainbow",
	"DinoEgg",
	"Rocket",
}

-- Prices keep the old tiers: 5, 8, 8, 8, 10, 10, 15, 15, 20, 20.
Catalog.IngredientInfo = {
	Kitten = { icon = "🐱", price = 5, color = { 255, 170, 90 } },
	BubbleTea = { icon = "🥤", price = 8, color = { 205, 160, 120 } },
	Slime = { icon = "🟢", price = 8, color = { 110, 220, 90 } },
	Squishy = { icon = "🍡", price = 8, color = { 255, 160, 200 } },
	Plushie = { icon = "🧸", price = 10, color = { 190, 130, 85 } },
	Glitter = { icon = "✨", price = 10, color = { 230, 140, 255 } },
	Shark = { icon = "🦈", price = 15, color = { 110, 150, 200 } },
	Rainbow = { icon = "🌈", price = 15, color = { 255, 110, 140 } },
	DinoEgg = { icon = "🥚", price = 20, color = { 150, 210, 120 } },
	Rocket = { icon = "🚀", price = 20, color = { 220, 60, 60 } },
	-- Special elements (Shared.SecretSpots): one per zone spot list, never sold in the shop.
	Pearl = { icon = "🦪", price = 15, color = { 240, 235, 250 }, secret = true, catalyst = "Water" },
	RainbowDust = { icon = "💫", price = 15, color = { 255, 190, 230 }, secret = true, catalyst = "Light" },
	LavaCrystal = { icon = "💎", price = 15, color = { 255, 140, 60 }, secret = true, catalyst = "Fire" },
	SlimeCore = { icon = "🧪", price = 15, color = { 90, 240, 120 }, secret = true, catalyst = "Nature" },
	CloudPuff = { icon = "☁️", price = 15, color = { 225, 240, 255 }, secret = true, catalyst = "Ice" },
	-- Winter Mix (G18e): from snow piles in every zone while the event is on.
	Snowflake = { icon = "❄️", price = 10, color = { 200, 225, 255 }, event = "WinterMix" },
	-- Hidden winter spots (G18j): together they make the secret Snow Buddy.
	Carrot = { icon = "🥕", price = 10, color = { 255, 140, 40 }, event = "WinterMix" },
	Coal = { icon = "⚫", price = 10, color = { 45, 40, 50 }, event = "WinterMix" },
} :: { [string]: IngredientInfo }

-- Special elements, in Map page order. They mix like ingredients but only come from the
-- Hidden Discovery Spots.
Catalog.Elements = { "Pearl", "RainbowDust", "LavaCrystal", "SlimeCore", "CloudPuff" }

-- Event ingredients (G18e): gathered only during their event, never sold.
Catalog.EventIngredients = { "Snowflake", "Carrot", "Coal" }

-- The secret winter recipe (G18j): its book card is a locked "Secret Winter Discovery" with one
-- hint instead of a silhouette, until found.
Catalog.SECRET_CARD = "SnowBuddy"

-- Economy constants the client may show. Per-recipe sell values are computed on the server.
Catalog.GLOOP_SELL_VALUE = 1
Catalog.DISCOVERY_REWARD = {
	Common = 50,
	Rare = 100,
	Epic = 200,
} :: { [Rarity]: number }

local function result(
	kind: ResultKind,
	rarity: Rarity,
	base: string,
	extra: string?,
	color: RGB,
	scale: number,
	effect: string?
): ResultInfo
	return {
		kind = kind,
		rarity = rarity,
		visual = { base = base, extra = extra, color = color, scale = scale, effect = effect },
	}
end

-- Keyed by result id (19 Common, 16 Rare, 10 Epic).
Catalog.Results = {
	GalaxySlime = result("Pet", "Rare", "Slime", "Glitter", { 120, 90, 220 }, 1, "Sparkles"),
	PlushDino = result("Pet", "Common", "Plushie", "DinoEgg", { 150, 210, 120 }, 1),
	JetShark = result("Pet", "Epic", "Shark", "Rocket", { 120, 150, 210 }, 1.2, "Fire"),
	BobaSquishy = result("Pet", "Common", "Squishy", "BubbleTea", { 230, 180, 150 }, 1),
	RainbowKitty = result("Pet", "Rare", "Kitten", "Rainbow", { 255, 150, 190 }, 1, "Sparkles"),
	GooKitty = result("Pet", "Common", "Kitten", "Slime", { 120, 220, 100 }, 1),
	PlushKitty = result("Pet", "Common", "Kitten", "Plushie", { 200, 150, 110 }, 1),
	SharkCat = result("Pet", "Rare", "Kitten", "Shark", { 120, 160, 210 }, 1),
	AstroKitty = result("Pet", "Rare", "Kitten", "Rocket", { 210, 210, 245 }, 1, "Sparkles"),
	DinoKitty = result("Pet", "Common", "Kitten", "DinoEgg", { 160, 215, 120 }, 1),
	BobaCat = result("Pet", "Common", "Kitten", "BubbleTea", { 215, 170, 125 }, 1),
	RocketRex = result("Pet", "Epic", "DinoEgg", "Rocket", { 90, 170, 90 }, 1.4, "Fire"),
	RainbowRaptor = result("Pet", "Epic", "DinoEgg", "Rainbow", { 255, 130, 160 }, 1.3, "Sparkles"),
	Megalodon = result("Pet", "Epic", "Shark", "DinoEgg", { 80, 110, 160 }, 1.6),
	CrystalDragon = result("Pet", "Epic", "DinoEgg", "Glitter", { 170, 140, 255 }, 1.4, "Sparkles"),
	DinoSquishy = result("Pet", "Common", "Squishy", "DinoEgg", { 170, 220, 150 }, 1),
	SlimeShark = result("Pet", "Rare", "Shark", "Slime", { 100, 200, 130 }, 1),
	PlushShark = result("Pet", "Common", "Shark", "Plushie", { 150, 170, 200 }, 1),
	RainbowShark = result("Pet", "Rare", "Shark", "Rainbow", { 255, 140, 180 }, 1, "Sparkles"),
	RainbowSlime = result("Gear", "Common", "Slime", "Rainbow", { 255, 140, 170 }, 1),
	SquishBall = result("Gear", "Common", "Squishy", "Slime", { 150, 230, 140 }, 1),
	SlimeBoba = result("Gear", "Common", "BubbleTea", "Slime", { 130, 210, 110 }, 1),
	Unicorn = result("Pet", "Epic", "Rainbow", "Glitter", { 250, 235, 255 }, 1.4, "Sparkles"),
	SparkleBear = result("Pet", "Rare", "Plushie", "Glitter", { 220, 160, 240 }, 1, "Sparkles"),
	Firework = result("Gear", "Rare", "Rocket", "Glitter", { 240, 90, 160 }, 1, "Sparkles"),
	GlitterBoba = result("Gear", "Common", "BubbleTea", "Glitter", { 225, 170, 240 }, 1),
	RainbowJet = result("Gear", "Rare", "Rocket", "Rainbow", { 255, 120, 150 }, 1, "Fire"),
	RainbowBoba = result("Gear", "Common", "BubbleTea", "Rainbow", { 255, 160, 170 }, 1),
	MochiBun = result("Pet", "Common", "Squishy", "Plushie", { 255, 220, 230 }, 1),
	Teddynaut = result("Pet", "Rare", "Plushie", "Rocket", { 200, 200, 235 }, 1, "Sparkles"),
	-- Made with a special element (two each).
	PearlKitty = result("Pet", "Rare", "Kitten", "Pearl", { 245, 235, 250 }, 1, "Sparkles"),
	PearlMochi = result("Pet", "Common", "Squishy", "Pearl", { 250, 230, 240 }, 1),
	DreamBear = result("Pet", "Rare", "Plushie", "RainbowDust", { 255, 190, 230 }, 1, "Sparkles"),
	PrismRocket = result("Gear", "Rare", "Rocket", "RainbowDust", { 255, 170, 210 }, 1, "Sparkles"),
	EmberDragon = result("Pet", "Epic", "DinoEgg", "LavaCrystal", { 255, 130, 60 }, 1.4, "Fire"),
	LavaBoba = result("Gear", "Common", "BubbleTea", "LavaCrystal", { 240, 140, 80 }, 1),
	SlimeKing = result("Pet", "Epic", "Slime", "SlimeCore", { 90, 230, 110 }, 1.4, "Sparkles"),
	GlowGoo = result("Gear", "Rare", "Glitter", "SlimeCore", { 140, 255, 170 }, 1, "Sparkles"),
	CloudKitty = result("Pet", "Rare", "Kitten", "CloudPuff", { 230, 240, 255 }, 1),
	CloudBoba = result("Gear", "Common", "BubbleTea", "CloudPuff", { 220, 230, 250 }, 1),
	-- Winter Mix (G18e): made with a Snowflake.
	SnowKitty = result("Pet", "Common", "Kitten", "Snowflake", { 235, 242, 255 }, 1),
	HotCocoa = result("Gear", "Common", "BubbleTea", "Snowflake", { 150, 100, 70 }, 1),
	IceShark = result("Pet", "Rare", "Shark", "Snowflake", { 170, 215, 255 }, 1.1, "Sparkles"),
	FrostDragon = result("Pet", "Epic", "DinoEgg", "Snowflake", { 150, 200, 255 }, 1.4, "Sparkles"),
	SnowBuddy = result("Pet", "Epic", "Coal", "Carrot", { 240, 245, 255 }, 1.3, "Sparkles"), -- G18j secret
	[Catalog.GLOOP] = result("Pet", "Common", "Slime", nil, { 140, 120, 90 }, 0.8),
} :: { [string]: ResultInfo }

function Catalog.isIngredient(value: unknown): boolean
	return type(value) == "string" and Catalog.IngredientInfo[value] ~= nil
end

-- True for shop ingredients only (special elements are never sold).
function Catalog.isShopIngredient(value: unknown): boolean
	if not Catalog.isIngredient(value) then
		return false
	end
	local info = Catalog.IngredientInfo[value :: string]
	return not info.secret and info.event == nil
end

-- An event ingredient (G18e Snowflake): gathered only while its event is on.
function Catalog.isEventIngredient(value: unknown): boolean
	return Catalog.isIngredient(value) and Catalog.IngredientInfo[value :: string].event ~= nil
end

-- A result made with an event ingredient (its placeholder shape names it as the extra part).
function Catalog.isEventResult(value: unknown): boolean
	if not Catalog.isResult(value) then
		return false
	end
	local visual = Catalog.Results[value :: string].visual
	return Catalog.isEventIngredient(visual.base) or Catalog.isEventIngredient(visual.extra)
end

function Catalog.isElement(value: unknown): boolean
	return Catalog.isIngredient(value) and Catalog.IngredientInfo[value :: string].secret == true
end

-- Shop ingredients followed by the special elements.
function Catalog.allIngredients(): { string }
	local list = table.clone(Catalog.Ingredients)
	for _, id in Catalog.Elements do
		table.insert(list, id)
	end
	for _, id in Catalog.EventIngredients do
		table.insert(list, id)
	end
	return list
end

function Catalog.isResult(value: unknown): boolean
	return type(value) == "string" and Catalog.Results[value] ~= nil
end

-- Returns the order-independent key for a pair ("Kitten+Rocket"), or nil if either value is not an ingredient.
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

-- Splits "Kitten+Rocket" into ("Kitten", "Rocket"); nil for anything that is not a valid pair key.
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
	a: string?, -- ingredient ids, nil while not found
	b: string?,
	silhouetteId: string?, -- while not found: a result still to discover, drawn as a black shape
	secretCard: boolean?, -- the locked secret winter card (G18j), shown with a hint
}

-- Discovery Book entries. The client only knows the recipes this player discovered
-- (key -> result id, sent by the server) and the total recipe count; the rest are hidden.
-- Names are looked up in Shared.Strings by the UI.
function Catalog.getBookEntries(discovered: { [string]: string }, totalCount: number): { BookEntry }
	local keys = {}
	for key, resultId in discovered do
		if Catalog.parseKey(key) and Catalog.isResult(resultId) and resultId ~= Catalog.GLOOP then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	local entries: { BookEntry } = {}
	for _, key in keys do
		local a, b = Catalog.parseKey(key)
		table.insert(entries, { key = key, found = true, resultId = discovered[key], a = a, b = b })
	end
	-- Results not found yet, shown as silhouettes (their names stay hidden). Every result's look
	-- is public in this catalogue anyway; which pair makes it is not.
	local foundIds = {}
	for _, entry in entries do
		foundIds[entry.resultId :: string] = true
	end
	local hidden = {}
	for id in Catalog.Results do
		if id ~= Catalog.GLOOP and id ~= Catalog.SECRET_CARD and not foundIds[id] then
			table.insert(hidden, id)
		end
	end
	table.sort(hidden)
	for i = #entries + 1, math.max(totalCount, #entries) do
		table.insert(entries, { key = "?" .. i, found = false, silhouetteId = hidden[i - #keys] })
	end
	-- The secret winter recipe: the last unfound card is its locked card (no silhouette).
	local last = entries[#entries]
	if not foundIds[Catalog.SECRET_CARD] and last and not last.found then
		last.silhouetteId = nil
		last.secretCard = true
	end
	return entries
end

return Catalog
