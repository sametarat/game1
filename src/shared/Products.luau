--!strict
-- Every boutique item and paid product in one place (G12, docs/TASARIM.md "Butik ve satışlar").
-- Pure data, tested with Lune. Nothing here is random: each product says exactly what it gives.
-- Robux ids live in Config.ProductIds / Config.GamePassIds (0 = not created yet -> "coming soon").

local Products = {}

export type PriceType = "robux" | "coin" | "achievement"
export type Look = {
	colors: { { number } }, -- 1-3 colours, RGB 0-255
	style: string, -- shape/variant name the visual builders understand
}
export type Item = {
	id: string,
	slot: string, -- Shared.Slots slot (never Follower/Hand)
	set: string?, -- "Galaxy" | "Rainbow" | "Slime" for the Robux sets
	priceType: PriceType,
	price: number, -- Robux or coins; 0 for achievements
	achievement: string?, -- Products.ACHIEVEMENTS key for achievement items
	-- Shown and sold now (G12e). Inactive items are hidden everywhere and never sold; a player
	-- who already owns one keeps wearing it; a paid receipt is always granted.
	active: boolean,
	look: Look,
}

-- Robux price per piece; a full set costs SET_PRICE instead of the sum (265).
Products.PIECE_PRICES = { Hat = 29, Trail = 39, Back = 49, Aura = 69, MixEffect = 79 } :: { [string]: number }
Products.SET_PRICE = 179
Products.SETS = { "Galaxy", "Rainbow", "Slime", "Frost" }
-- First launch (G12e): only the Galaxy set is on sale; new sets open in updates, guided by
-- player data. Coin items and achievement rewards are always active (free players).
Products.ACTIVE_SETS = { Galaxy = true } :: { [string]: boolean }
-- Event sets (G18f): on sale only while their event runs (Products.setEventActive, called by
-- Server.EventService watchers and Client.EventsClient). Owners keep them after the event.
Products.EVENT_SETS = { Frost = "WinterMix" } :: { [string]: string }
Products.SET_PIECES = { "Hat", "Back", "Aura", "Trail", "MixEffect" }

local SET_COLORS = {
	Galaxy = { { 70, 50, 160 }, { 150, 110, 255 }, { 255, 240, 255 } },
	Rainbow = { { 255, 110, 120 }, { 255, 220, 90 }, { 110, 200, 255 } },
	Slime = { { 90, 200, 90 }, { 170, 255, 120 }, { 40, 120, 60 } },
	Frost = { { 150, 200, 255 }, { 235, 245, 255 }, { 90, 140, 230 } },
}
local SET_STYLES = {
	Galaxy = { Hat = "wizard", Back = "cape", Aura = "stars", Trail = "stars", MixEffect = "stars" },
	Rainbow = { Hat = "crown", Back = "cape", Aura = "glow", Trail = "rainbow", MixEffect = "confetti" },
	Slime = { Hat = "blob", Back = "cape", Aura = "bubbles", Trail = "drips", MixEffect = "bubbles" },
	Frost = { Hat = "beanie", Back = "cape", Aura = "stars", Trail = "stars", MixEffect = "confetti" },
}

-- Developer Products and Game Passes that are not wearable items.
Products.QUICK_BREW = { id = "QuickBrew", price = 99, speedMultiplier = 2 }
Products.INGREDIENT_PACK = { id = "IngredientPack", price = 25 }

-- Achievement rewards: how each is earned (checked by PlayerData.unlockAchievements).
Products.ACHIEVEMENTS = {
	AllRecipes = { item = "ExplorerCrown" }, -- every recipe in the book
	AllEpics = { item = "EpicAura" }, -- every Epic result
	EggHunter = { item = "EggHunterTrail", eggs = 10 }, -- break 10 Mystery Eggs
	DailyWeek = { item = "CozyCap", days = 7 }, -- daily gift: 7 days in a row (G18d, Shared.DailyGift)
	-- Winter reward path (G18f): Snowflakes picked up from snow piles. Free, nothing for Robux.
	Snow10 = { item = "SnowTrail", snowflakes = 10 },
	Snow25 = { item = "SnowHat", snowflakes = 25 },
	Snow100 = { item = "WinterCape", snowflakes = 100 },
	-- Kar Dede grew into a giant while you were in the server (G18j, Shared.KarDedeGrowth).
	KarDedeGiant = { item = "KarDedeScarf" },
}

-- Titles under the level badge, earned by playing (fixed texts, never typed by players).
Products.TITLES = {
	WinterWizard = { snowflakes = 50 }, -- "Kış Büyücüsü" (G18f)
}

-- The free winter reward path, in order: what each Snowflake milestone gives (G18f).
export type PathStep = { need: number, reward: string, title: boolean }
Products.WINTER_PATH = {
	{ need = 10, reward = "SnowTrail", title = false },
	{ need = 25, reward = "SnowHat", title = false },
	{ need = 50, reward = "WinterWizard", title = true },
	{ need = 100, reward = "WinterCape", title = false },
} :: { PathStep }

local items: { Item } = {}
local byId: { [string]: Item } = {}

local function add(item: Item)
	assert(not byId[item.id], "duplicate product " .. item.id)
	table.insert(items, item)
	byId[item.id] = item
end

for _, set in Products.SETS do
	for _, slot in Products.SET_PIECES do
		add({
			id = set .. (if slot == "Back" then "Cape" elseif slot == "MixEffect" then "Mix" else slot),
			slot = slot,
			set = set,
			priceType = "robux",
			price = Products.PIECE_PRICES[slot],
			active = Products.ACTIVE_SETS[set] == true,
			look = { colors = SET_COLORS[set], style = SET_STYLES[set][slot] },
		})
	end
end

-- Plain versions for coins: one colour, no effects (sparkle-free), every slot covered.
local function coin(id: string, slot: string, price: number, color: { number }, style: string)
	add({
		id = id,
		slot = slot,
		priceType = "coin",
		price = price,
		active = true,
		look = { colors = { color }, style = style },
	})
end
coin("PlainCap", "Hat", 500, { 220, 70, 70 }, "cap")
coin("StrawHat", "Hat", 800, { 230, 200, 120 }, "wide")
coin("StarHat", "Hat", 3000, { 255, 210, 70 }, "wizard")
coin("RedCape", "Back", 1000, { 210, 60, 70 }, "cape")
coin("SkyCape", "Back", 1000, { 110, 170, 240 }, "cape")
coin("SoftAura", "Aura", 1500, { 255, 255, 255 }, "plain")
coin("WhiteTrail", "Trail", 1200, { 245, 245, 255 }, "plain")
coin("PinkTrail", "Trail", 1200, { 255, 150, 200 }, "plain")
coin("BubbleMix", "MixEffect", 2000, { 150, 210, 255 }, "bubbles")

local function earned(id: string, slot: string, achievement: string, colors: { { number } }, style: string)
	add({
		id = id,
		slot = slot,
		priceType = "achievement",
		price = 0,
		achievement = achievement,
		active = true,
		look = { colors = colors, style = style },
	})
end
earned("ExplorerCrown", "Hat", "AllRecipes", { { 255, 200, 60 }, { 120, 220, 255 } }, "crown")
earned("EpicAura", "Aura", "AllEpics", { { 200, 120, 255 }, { 255, 200, 255 } }, "glow")
earned("EggHunterTrail", "Trail", "EggHunter", { { 255, 240, 200 }, { 255, 170, 90 } }, "drips")
earned("CozyCap", "Hat", "DailyWeek", { { 255, 107, 107 }, { 245, 245, 255 } }, "cap")
earned("SnowTrail", "Trail", "Snow10", { { 235, 245, 255 }, { 170, 210, 255 } }, "stars")
earned("SnowHat", "Hat", "Snow25", { { 245, 248, 255 }, { 255, 107, 107 } }, "beanie")
earned("WinterCape", "Back", "Snow100", { { 120, 170, 240 }, { 245, 248, 255 } }, "cape")
earned("KarDedeScarf", "Back", "KarDedeGiant", { { 255, 107, 107 }, { 245, 245, 255 } }, "cape")

-- All wearable boutique items, in boutique order (sets, then coin items, then achievements).
Products.Items = items

function Products.get(id: unknown): Item?
	if type(id) ~= "string" then
		return nil
	end
	return byId[id]
end

-- The five pieces of a set, in SET_PIECES order.
function Products.setItems(set: string): { Item }
	local list = {}
	for _, item in items do
		if item.set == set then
			table.insert(list, item)
		end
	end
	return list
end

function Products.setSum(set: string): number
	local sum = 0
	for _, item in Products.setItems(set) do
		sum += item.price
	end
	return sum
end

-- Turns an event's sets on or off (G18f). Sets whose event is not running are inactive.
function Products.setEventActive(eventId: string, on: boolean)
	for set, event in Products.EVENT_SETS do
		if event == eventId then
			(Products.ACTIVE_SETS :: any)[set] = if on then true else nil
			for _, item in items do
				if item.set == set then
					item.active = on
				end
			end
		end
	end
end

-- The title a Snowflake count (and later other stats) has earned, or nil.
function Products.titleFor(snowflakes: number): string?
	local best: string? = nil
	for _, step in Products.WINTER_PATH do
		if step.title and snowflakes >= step.need then
			best = step.reward
		end
	end
	return best
end

-- Config key of the Developer Product for a whole set ("GalaxySet").
function Products.setProductKey(set: string): string
	return set .. "Set"
end

-- Every Robux Developer Product key (pieces, sets and the ingredient pack): what URUNLER.md lists.
-- Is a Products item id, set product key ("GalaxySet"), pass or pack on sale now?
function Products.isActive(key: unknown): boolean
	if type(key) ~= "string" then
		return false
	end
	if key == Products.QUICK_BREW.id or key == Products.INGREDIENT_PACK.id then
		return true
	end
	local set = string.match(key, "^(%a+)Set$")
	if set and table.find(Products.SETS, set) then
		return Products.ACTIVE_SETS[set] == true
	end
	local item = byId[key]
	return item ~= nil and item.active
end

-- The Robux products to create for this launch (docs/URUNLER.md top table): Developer
-- Products and the Game Pass that are active.
function Products.activeRobuxKeys(): { string }
	local keys = {}
	for _, key in Products.robuxProductKeys() do
		if Products.isActive(key) then
			table.insert(keys, key)
		end
	end
	table.insert(keys, Products.QUICK_BREW.id)
	return keys
end

function Products.robuxProductKeys(): { string }
	local keys = {}
	for _, item in items do
		if item.priceType == "robux" then
			table.insert(keys, item.id)
		end
	end
	for _, set in Products.SETS do
		table.insert(keys, Products.setProductKey(set))
	end
	table.insert(keys, Products.INGREDIENT_PACK.id)
	return keys
end

return Products
