--!strict
-- Giving Kar Dede a gift (G18i, docs/arayuz/KarDedeHediye.png). Pure, tested with Lune: what can
-- be given, what each gift pays, the daily limit and where the named ornaments hang on the tree.
-- Server.GameService applies it; Client.KarDedeGiftView draws the panel and the show.

local Catalog = if script then require(script.Parent.Catalog) else require("./Catalog")
local CommunityTree = if script then require(script.Parent.CommunityTree) else require("./CommunityTree")

local KarDedeGift = {}

KarDedeGift.DAILY_LIMIT = 15 -- gifts per player per (UTC) day
KarDedeGift.MAX_ORNAMENTS = 40 -- named ornaments on the tree; a new one replaces the oldest

export type Tier = "ingredient" | "Common" | "Rare" | "Epic" | "Gloop"
export type Reward = { snowflakes: number, xp: number, tree: number }

-- Bigger shows pay more. Every gift moves the community tree (`tree` snowflakes' worth).
KarDedeGift.REWARDS = {
	ingredient = { snowflakes = 1, xp = 5, tree = 1 },
	Gloop = { snowflakes = 1, xp = 10, tree = 1 },
	Common = { snowflakes = 2, xp = 15, tree = 2 },
	Rare = { snowflakes = 3, xp = 30, tree = 3 },
	Epic = { snowflakes = 5, xp = 60, tree = 5 },
} :: { [string]: Reward }
KarDedeGift.EPIC_SHARE = 1 -- an Epic gift: everyone in the server gets 1 Snowflake

-- Which show an item gets, or nil when it cannot be given at all. Event ingredients (Snowflake)
-- are not given back: Kar Dede pays in Snowflakes.
function KarDedeGift.tierOf(id: unknown): Tier?
	if Catalog.isIngredient(id) then
		return if Catalog.isEventIngredient(id) then nil else "ingredient"
	end
	if id == Catalog.GLOOP then
		return "Gloop"
	end
	if Catalog.isResult(id) then
		return Catalog.Results[id :: string].rarity :: Tier
	end
	return nil
end

-- A creature from the collection: only spare copies, never the one you are wearing.
-- Returns nil when it can be given, else the reason (a notice code).
function KarDedeGift.resultProblem(count: number, worn: boolean): string?
	if worn then
		return "GiftWorn"
	end
	if count < 2 then
		return "GiftLastCopy"
	end
	return nil
end

------------------------------------------------------------------ daily limit (save data)

export type Daily = { day: number, count: number }

function KarDedeGift.newDaily(): Daily
	return { day = 0, count = 0 }
end

function KarDedeGift.sanitize(value: unknown): Daily
	if type(value) ~= "table" then
		return KarDedeGift.newDaily()
	end
	local t = value :: { [string]: any }
	local function count(v: any): number
		return if type(v) == "number" and v == v and v >= 0 and v < 1e9 then math.floor(v) else 0
	end
	return { day = count(t.day), count = math.min(count(t.count), KarDedeGift.DAILY_LIMIT) }
end

function KarDedeGift.left(daily: Daily, today: number): number
	if daily.day ~= today then
		return KarDedeGift.DAILY_LIMIT
	end
	return math.max(0, KarDedeGift.DAILY_LIMIT - daily.count)
end

-- Uses one of today's gifts; false when none is left.
function KarDedeGift.use(daily: Daily, today: number): boolean
	if KarDedeGift.left(daily, today) <= 0 then
		return false
	end
	if daily.day ~= today then
		daily.day = today
		daily.count = 0
	end
	daily.count += 1
	return true
end

------------------------------------------------------------------ named ornaments

export type Ornament = { seq: number, userId: number, name: string, itemId: string, tier: Tier }

-- Adds an ornament (creatures only) and drops the oldest past MAX_ORNAMENTS.
function KarDedeGift.addOrnament(list: { Ornament }, ornament: Ornament)
	table.insert(list, ornament)
	while #list > KarDedeGift.MAX_ORNAMENTS do
		table.remove(list, 1)
	end
end

-- Size of a hanging ornament (studs): Epic is the giant one near the top.
KarDedeGift.ORNAMENT_SIZE = { Common = 1.3, Rare = 1.9, Epic = 3 } :: { [string]: number }
-- Which tiers each rarity hangs on (Common low, Rare in the middle, Epic near the top).
local TIER_RANGE = { Common = { 1, 2 }, Rare = { 3, 4 }, Epic = { 5, 6 } }
local GOLDEN = math.rad(137.5)

-- Where ornament number `seq` of rarity `tier` hangs, relative to the tree's base point
-- (x, y, z): just under a tier's rim, spread around by the golden angle.
function KarDedeGift.ornamentSpot(seq: number, tier: string): (number, number, number)
	local range = TIER_RANGE[tier] or TIER_RANGE.Common
	local index = range[1] + (seq % (range[2] - range[1] + 1))
	local t = CommunityTree.TIERS[index]
	local angle = seq * GOLDEN + 0.4
	local size = KarDedeGift.ORNAMENT_SIZE[tier] or 1.3
	local r = t.radius + 0.2
	return math.cos(angle) * r, t.y - size / 2 + 0.3, math.sin(angle) * r
end

return KarDedeGift
