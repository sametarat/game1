--!strict
-- Player save data and every rule that changes it. Pure (no Roblox APIs), so it is tested with Lune.
-- The server validates context (distance, rate limits, data loaded) and then calls these functions.

-- In Roblox the shared modules live in ReplicatedStorage; in Lune tests they are loaded by path.
-- (The `require :: any` form keeps luau-lsp from resolving the disk path as an instance path.)
local Catalog: typeof(require(game.ReplicatedStorage.Shared.Catalog)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Catalog)
	else (require :: any)("../shared/Catalog")
local Config: typeof(require(game.ReplicatedStorage.Shared.Config)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Config)
	else (require :: any)("../shared/Config")
local Inventory: typeof(require(game.ReplicatedStorage.Shared.Inventory)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Inventory)
	else (require :: any)("../shared/Inventory")
local SoundCatalog: typeof(require(game.ReplicatedStorage.Shared.SoundCatalog)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.SoundCatalog)
	else (require :: any)("../shared/SoundCatalog")
local KarDedeGift: typeof(require(game.ReplicatedStorage.Shared.KarDedeGift)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.KarDedeGift)
	else (require :: any)("../shared/KarDedeGift")
local SnowBuddy: typeof(require(game.ReplicatedStorage.Shared.SnowBuddy)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.SnowBuddy)
	else (require :: any)("../shared/SnowBuddy")
local EventGifts: typeof(require(game.ReplicatedStorage.Shared.EventGifts)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.EventGifts)
	else (require :: any)("../shared/EventGifts")
local KarDedeGrowth: typeof(require(game.ReplicatedStorage.Shared.KarDedeGrowth)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.KarDedeGrowth)
	else (require :: any)("../shared/KarDedeGrowth")
local FriendBonus: typeof(require(game.ReplicatedStorage.Shared.FriendBonus)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.FriendBonus)
	else (require :: any)("../shared/FriendBonus")
local DailyGift: typeof(require(game.ReplicatedStorage.Shared.DailyGift)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.DailyGift)
	else (require :: any)("../shared/DailyGift")
local SecretSpots: typeof(require(game.ReplicatedStorage.Shared.SecretSpots)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.SecretSpots)
	else (require :: any)("../shared/SecretSpots")
local PetEquip: typeof(require(game.ReplicatedStorage.Shared.PetEquip)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.PetEquip)
	else (require :: any)("../shared/PetEquip")
local Slots: typeof(require(game.ReplicatedStorage.Shared.Slots)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Slots)
	else (require :: any)("../shared/Slots")
local Products: typeof(require(game.ReplicatedStorage.Shared.Products)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Products)
	else (require :: any)("../shared/Products")
local Progression: typeof(require(game.ReplicatedStorage.Shared.Progression)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Progression)
	else (require :: any)("../shared/Progression")
local RecipeBook = if script then require(script.Parent.RecipeBook) else require("./RecipeBook")
local Goals = if script then require(script.Parent.Goals) else require("./Goals")
local EggHunt = if script then require(script.Parent.EggHunt) else require("./EggHunt")

local PlayerData = {}

export type PendingBrew = { id: number, a: string, b: string }

-- Same shape as SecretSpots.CollectResult (luau-lsp cannot follow types through the conditional require).
export type SecretCollect = { key: string, firstOfType: boolean, zoneCompleted: string? }

-- Same shape as EggHunt.PendingEgg (repeated here: luau-lsp cannot follow types through the
-- script/Lune conditional require).
export type PendingEgg = {
	resultId: string,
	recipeKey: string,
	zone: number,
	spot: number,
	createdAt: number,
}

export type Stats = {
	totalMixes: number,
	discoveries: number,
	gloops: number,
	coinsEarned: number,
	eggsBroken: number,
}

-- Same shape as Goals.Goal (see the note on PendingEgg).
export type Goal = { id: string, kind: string, param: string?, target: number, have: number }

-- Progression (G16, Shared.Progression): Mixer Level, zone locks, goals, upgrades, Shiny.
export type Progress = {
	xp: number,
	level: number, -- always Progression.levelFor(xp); stored for readability
	unlockedZones: { [string]: boolean },
	goals: { Goal },
	upgrades: { fastMix: number, bigBag: number },
	shinyFound: { [string]: boolean }, -- result id -> true
}

-- A finished goal and the coins it paid (for the client's "Goal done!" moment).
export type GoalDone = { id: string, kind: string, param: string?, coins: number }

-- What one action changed in the progression, for the client's moments (level up, zone open).
export type ProgressNews = {
	xp: number,
	coins: number,
	levelUps: { number },
	zones: { string },
	goalsDone: { GoalDone },
}

export type Data = {
	coins: number,
	inventory: { string },
	collection: { [string]: number }, -- result id -> count
	wearing: { [string]: string }, -- slot (Shared.Slots) -> item id; empty slots have no key
	owned: { [string]: boolean }, -- boutique items owned (Shared.Products ids)
	purchases: { string }, -- processed Developer Product PurchaseIds, newest last (bounded)
	quickBrew: boolean, -- owns the Quick Cauldron Game Pass (also re-checked with Roblox)
	stash: { string }, -- bought ingredients waiting for room in the bag (Ingredient Pack)
	reduceEffects: boolean, -- settings: fewer auras/trails/glows
	discovered: { [string]: boolean }, -- recipe key -> true
	stats: Stats,
	pendingBrew: PendingBrew?, -- set while brewing; ingredients are already removed
	nextBrewId: number,
	volumes: { [string]: number }, -- slider (SoundCatalog.SETTINGS) -> 0-1 (settings panel)
	pendingEgg: PendingEgg?, -- a Rare/Epic discovery waiting to be found and broken
	introSeen: boolean, -- the first-visit curiosity tour has been shown (Shared.IntroTour)
	secretSpots: { [string]: boolean }, -- Hidden Discovery Spots collected ("Pearl:3" -> true)
	daily: { last: number, streak: number, weeks: number }, -- daily gift row (G18d, Shared.DailyGift)
	snowflakes: number, -- Snowflakes ever picked up (G18e; the winter reward path counts them)
	noSnowballs: boolean, -- settings: snowballs pass through me (G18e)
	friendBonusAt: number, -- os.time() of the last playing-with-a-friend bonus (G18g), 0 = never
	karGifts: { day: number, count: number }, -- gifts given to Kar Dede today (G18i, Shared.KarDedeGift)
	eventGifts: { day: number, got: { [string]: boolean } }, -- whole-server gifts got today (Shared.EventGifts)
	buddyPoints: number, -- snowballs given to the Snow Buddy, in points (G18j, Shared.SnowBuddy)
	progress: Progress,
}

export type BrewOutcome = {
	resultId: string,
	recipeKey: string?, -- nil for Gloop
	isNewDiscovery: boolean,
	reward: number,
	beginnersLuck: boolean, -- first ever brew was upgraded from Gloop to a real recipe
	egg: PendingEgg?, -- set when the result became a Mystery Egg (nothing granted yet)
	autoEquipped: boolean?, -- a pet that went into the empty Follower slot by itself
	unlocked: { string }?, -- achievement items unlocked by this result
	shiny: boolean?, -- the Shiny version (end game, Progression.isShiny)
}

local function isCount(value: unknown): boolean
	return type(value) == "number" and value == value and value >= 0 and value ~= math.huge
end

function PlayerData.newTemplate(): Data
	return {
		coins = Config.STARTING_COINS,
		inventory = {},
		collection = {},
		wearing = {},
		owned = {},
		purchases = {},
		quickBrew = false,
		stash = {},
		reduceEffects = false,
		discovered = {},
		stats = { totalMixes = 0, discoveries = 0, gloops = 0, coinsEarned = 0, eggsBroken = 0 },
		pendingBrew = nil,
		nextBrewId = 1,
		volumes = SoundCatalog.sanitizeVolumes(nil),
		introSeen = false,
		secretSpots = {},
		daily = DailyGift.new(),
		snowflakes = 0,
		noSnowballs = false,
		friendBonusAt = 0,
		karGifts = KarDedeGift.newDaily(),
		eventGifts = EventGifts.newDaily(),
		buddyPoints = 0,
		progress = PlayerData.newProgress(),
	}
end

function PlayerData.newProgress(): Progress
	return {
		xp = 0,
		level = 1,
		unlockedZones = { [Progression.START_ZONE] = true },
		goals = {},
		upgrades = { fastMix = 0, bigBag = 0 },
		shinyFound = {},
	}
end

-- The player's bag size (Big Bag upgrade).
function PlayerData.bagSize(data: Data): number
	return Progression.bagSize(data.progress.upgrades.bigBag)
end

local function countKeys(t: { [any]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- Repairs the progression part. Old saves without it (before G16): zones open by their
-- discovery count, so nobody loses a place they could already reach by that rule.
local function sanitizeProgress(data: Data)
	local raw: any = if type(data.progress) == "table" then data.progress else {}
	local p = PlayerData.newProgress()
	p.xp = if isCount(raw.xp) then math.floor(raw.xp) else 0
	p.level = Progression.levelFor(p.xp)
	if type(raw.unlockedZones) == "table" then
		for zone, value in raw.unlockedZones do
			if value == true and Progression.ZONE_UNLOCKS[zone] then
				p.unlockedZones[zone] = true
			end
		end
	end
	Progression.unlockReached(p.unlockedZones, countKeys(data.discovered), p.level)
	p.goals = Goals.sanitize(raw.goals)
	if type(raw.upgrades) == "table" then
		for _, kind in { "fastMix", "bigBag" } do
			local tier = raw.upgrades[kind]
			if isCount(tier) then
				(p.upgrades :: any)[kind] = math.min(math.floor(tier), Progression.maxTier(kind))
			end
		end
	end
	if type(raw.shinyFound) == "table" then
		for id, value in raw.shinyFound do
			if value == true and Catalog.isResult(id) and id ~= Catalog.GLOOP then
				p.shinyFound[id] = true
			end
		end
	end
	data.progress = p
end

-- True if the player has this item: a boutique item they own, or a result in their collection.
function PlayerData.owns(data: Data, itemId: unknown): boolean
	if type(itemId) ~= "string" then
		return false
	end
	if Products.get(itemId) then
		return data.owned[itemId] == true
	end
	return (data.collection[itemId] or 0) > 0
end

-- Repairs loaded data in place so later code can trust its shape (old versions, bugs, manual edits).
function PlayerData.sanitize(data: Data)
	data.coins = if isCount(data.coins) then math.floor(data.coins) else Config.STARTING_COINS

	local collection = {}
	if type(data.collection) == "table" then
		for id, count in data.collection do
			if Catalog.isResult(id) and isCount(count) and math.floor(count) > 0 then
				collection[id] = math.floor(count)
			end
		end
	end
	data.collection = collection

	local discovered = {}
	if type(data.discovered) == "table" then
		for key, value in data.discovered do
			if value == true and RecipeBook.isRecipeKey(key) then
				discovered[key] = true
			end
		end
	end
	data.discovered = discovered
	sanitizeProgress(data)
	data.inventory = Inventory.sanitize(data.inventory, PlayerData.bagSize(data))

	local owned = {}
	if type(data.owned) == "table" then
		for id, value in data.owned do
			if value == true and Products.get(id) then
				owned[id] = true
			end
		end
	end
	data.owned = owned

	-- Older saves had one `equipped` result: it moves into its slot (Follower or Hand).
	local legacy = (data :: any).equipped
	local wearing: { [string]: string } = if type(data.wearing) == "table" then data.wearing else {}
	if type(legacy) == "string" and legacy ~= "" and next(wearing) == nil then
		local slot = Slots.slotOf(legacy)
		if slot then
			wearing[slot] = legacy
		end
	end
	(data :: any).equipped = nil
	data.wearing = {}
	for slot, item in wearing do
		if Slots.fits(item, slot) and PlayerData.owns(data, item) then
			data.wearing[slot] = item
		end
	end

	local purchases = {}
	if type(data.purchases) == "table" then
		for _, id in data.purchases do
			if type(id) == "string" and id ~= "" then
				table.insert(purchases, id)
			end
		end
	end
	while #purchases > Config.PURCHASE_HISTORY do
		table.remove(purchases, 1)
	end
	data.purchases = purchases
	data.quickBrew = data.quickBrew == true
	data.reduceEffects = data.reduceEffects == true
	local stash = {}
	if type(data.stash) == "table" then
		for _, id in data.stash do
			-- Shop ingredients (Ingredient Pack) and event ones (Snowflakes from a full bag).
			-- Hard cap: a profile never grows without end (30 paid packs' worth).
			if (Catalog.isShopIngredient(id) or Catalog.isEventIngredient(id)) and #stash < 300 then
				table.insert(stash, id)
			end
		end
	end
	data.stash = stash

	local stats = if type(data.stats) == "table" then data.stats else {} :: any
	for _, name in { "totalMixes", "discoveries", "gloops", "coinsEarned", "eggsBroken" } do
		if not isCount(stats[name]) then
			stats[name] = 0
		end
	end
	data.stats = stats

	local pending = data.pendingBrew
	if
		pending ~= nil
		and (
			type(pending) ~= "table"
			or not Catalog.isIngredient(pending.a)
			or not Catalog.isIngredient(pending.b)
			or type(pending.id) ~= "number"
		)
	then
		data.pendingBrew = nil
	end

	if not isCount(data.nextBrewId) or data.nextBrewId < 1 then
		data.nextBrewId = 1
	end
	data.volumes = SoundCatalog.sanitizeVolumes(data.volumes)
	data.introSeen = data.introSeen == true
	data.secretSpots = SecretSpots.sanitize(data.secretSpots)
	data.daily = DailyGift.sanitize(data.daily)
	data.snowflakes = if isCount(data.snowflakes) then math.floor(data.snowflakes) else 0
	data.noSnowballs = data.noSnowballs == true
	data.friendBonusAt = if isCount(data.friendBonusAt) then data.friendBonusAt else 0
	data.karGifts = KarDedeGift.sanitize(data.karGifts)
	data.eventGifts = EventGifts.sanitize(data.eventGifts)
	data.buddyPoints = if isCount(data.buddyPoints) then math.floor(data.buddyPoints) else 0

	-- A pending egg must still point at a real recipe that is not discovered yet.
	local egg = data.pendingEgg
	if egg ~= nil then
		if
			not EggHunt.isValid(egg)
			or RecipeBook.getResultForKey(egg.recipeKey) ~= egg.resultId
			or data.discovered[egg.recipeKey]
		then
			data.pendingEgg = nil
		end
	end
end

-- Changes one sound group's volume from the settings panel (client input, validated here).
-- The player finished or skipped the first-visit tour. Only ever turns the flag on.
function PlayerData.markIntroSeen(data: Data): boolean
	local changed = data.introSeen ~= true
	data.introSeen = true
	return changed
end

function PlayerData.setVolume(data: Data, group: unknown, value: unknown): (boolean, string?)
	if type(group) ~= "string" or data.volumes[group] == nil then
		return false, "InvalidSetting"
	end
	if type(value) ~= "number" or value ~= value then
		return false, "InvalidSetting"
	end
	data.volumes[group] = math.clamp(math.floor(value * 100 + 0.5) / 100, 0, 1) -- slider: 1 % steps
	return true, nil
end

local function addCoins(data: Data, amount: number)
	data.coins += amount
	data.stats.coinsEarned += amount
end

-- Picking up a free ingredient from a spawn point.
function PlayerData.collectIngredient(data: Data, ingredientId: unknown): (boolean, string?)
	if not Catalog.isIngredient(ingredientId) then
		return false, "InvalidIngredient"
	end
	if not Progression.isIngredientOpen(ingredientId :: string, data.progress.unlockedZones) then
		return false, "ZoneLocked"
	end
	if Inventory.isFull(data.inventory, PlayerData.bagSize(data)) then
		return false, "InventoryFull"
	end
	Inventory.add(data.inventory, ingredientId, PlayerData.bagSize(data))
	return true, nil
end

-- Picking up a special element at a Hidden Discovery Spot. `index` is the candidate the server
-- has the element on right now (never from the client). Personal: only this player's record
-- changes. Returns the collect result (first of its type, zone completed) or an error code.
function PlayerData.collectSecret(data: Data, elementId: unknown, index: unknown): (SecretCollect?, string?)
	if not Catalog.isElement(elementId) then
		return nil, "InvalidSecret"
	end
	if not Progression.isIngredientOpen(elementId :: string, data.progress.unlockedZones) then
		return nil, "ZoneLocked"
	end
	if Inventory.isFull(data.inventory, PlayerData.bagSize(data)) then
		return nil, "InventoryFull"
	end
	local result, err = SecretSpots.collect(data.secretSpots, elementId, index)
	if not result then
		return nil, err
	end
	Inventory.add(data.inventory, elementId, PlayerData.bagSize(data))
	return result, nil
end

-- Buying an ingredient with coins at the shop.
function PlayerData.buyIngredient(data: Data, ingredientId: unknown): (boolean, string?)
	if not Catalog.isShopIngredient(ingredientId) then
		return false, "InvalidIngredient"
	end
	if not Progression.isIngredientOpen(ingredientId :: string, data.progress.unlockedZones) then
		return false, "ZoneLocked"
	end
	if Inventory.isFull(data.inventory, PlayerData.bagSize(data)) then
		return false, "InventoryFull"
	end
	local price = Catalog.IngredientInfo[ingredientId :: string].price
	if data.coins < price then
		return false, "NotEnoughCoins"
	end
	data.coins -= price
	Inventory.add(data.inventory, ingredientId, PlayerData.bagSize(data))
	return true, nil
end

-- Seconds a brew takes. speedMultiplier > 1 brews faster (reserved for a future Game Pass).
function PlayerData.getBrewDuration(speedMultiplier: number?): number
	local mult = speedMultiplier or 1
	if type(mult) ~= "number" or mult ~= mult or mult < 1 then
		mult = 1
	end
	return Config.BREW_SECONDS / mult
end

-- Seconds this player's brew takes: Fast Mix upgrade and Quick Cauldron pass, together at
-- most halved (Progression.brewFactor).
function PlayerData.brewSeconds(data: Data, hasPass: boolean): number
	return Config.BREW_SECONDS * Progression.brewFactor(data.progress.upgrades.fastMix, hasPass)
end

-- Starts a brew: removes both ingredients and records the pending brew in the same step,
-- so a save at any moment contains either the ingredients or the pending brew, never neither.
function PlayerData.startBrew(data: Data, slotA: unknown, slotB: unknown): (PendingBrew?, string?)
	if data.pendingBrew then
		return nil, "AlreadyBrewing"
	end
	if data.pendingEgg then
		return nil, "EggPending" -- at most one egg: break it first
	end
	local a, b = Inventory.takePair(data.inventory, slotA, slotB)
	if not a or not b then
		return nil, "InvalidSlot"
	end
	local pending: PendingBrew = { id = data.nextBrewId, a = a, b = b }
	data.nextBrewId += 1
	data.pendingBrew = pending
	return pending, nil
end

-- Finishes the pending brew (if any): adds the result, records discoveries and pays the first-discovery reward.
-- Safe to call at any time: on timer, on leave, on shutdown, or on load after a crash.
-- `now` (os.time) and `rolls` (two numbers in [0, 1)) are only used when the result becomes a
-- Mystery Egg; they default to 0 and fixed rolls so tests stay deterministic.
-- `occupied` lists hide spots where other players' eggs lie (EggHunt.spotKey).
-- The random numbers finishBrew needs in production: egg spot, egg kind and the Shiny roll
-- (G16b: callers passed only two, so a Shiny never came up).
function PlayerData.newRolls(): { number }
	return { math.random(), math.random(), math.random() }
end

function PlayerData.finishBrew(
	data: Data,
	now: number?,
	rolls: { number }?,
	occupied: { [string]: boolean }?
): BrewOutcome?
	local pending = data.pendingBrew
	if not pending then
		return nil
	end
	data.pendingBrew = nil

	local resultId, recipeKey = RecipeBook.mix(pending.a, pending.b)
	if not resultId then
		-- Cannot happen after sanitize, but never crash or lose data over it: refund.
		Inventory.add(data.inventory, pending.a, PlayerData.bagSize(data))
		Inventory.add(data.inventory, pending.b, PlayerData.bagSize(data))
		return nil
	end

	-- The very first brew is never Gloop: it becomes a real recipe containing the first ingredient.
	-- The Discovery Book records that recipe's real ingredients, so it never shows wrong info.
	-- The very first brew is always helped (as before G16); then, until the first zone lock opens,
	-- a Gloop or an already known result also becomes a new
	-- recipe with one of the two ingredients (open ingredients only), so the first lock always
	-- opens within a few brews.
	local beginnersLuck = false
	local helping = data.stats.totalMixes == 0 or not data.progress.unlockedZones[Progression.FIRST_LOCK]
	if helping and (recipeKey == nil or data.discovered[recipeKey]) then
		local open = data.progress.unlockedZones
		local luckyId, luckyKey = RecipeBook.getHelpRecipe(pending.a, pending.b, function(key)
			local x, y = Catalog.parseKey(key)
			return not data.discovered[key]
				and x ~= nil
				and y ~= nil
				and Progression.isIngredientOpen(x, open)
				and Progression.isIngredientOpen(y, open)
				and not Catalog.isElement(x)
				and not Catalog.isElement(y)
		end)
		if luckyId and luckyKey then
			resultId, recipeKey = luckyId, luckyKey
			beginnersLuck = true
		end
	end

	-- A first-time Rare/Epic discovery becomes a Mystery Egg: nothing is granted until it breaks.
	local mixesBefore = data.stats.totalMixes
	if
		recipeKey
		and not data.discovered[recipeKey]
		and not data.pendingEgg
		and EggHunt.isEligible(resultId, true, mixesBefore)
	then
		local r = rolls or { 0.5, 0.5 }
		local zone, spot = EggHunt.pickSpot(recipeKey, r[1], r[2], occupied, PlayerData.openZoneIndexes(data))
		local egg: PendingEgg = {
			resultId = resultId,
			recipeKey = recipeKey,
			zone = zone,
			spot = spot,
			createdAt = now or 0,
		}
		data.pendingEgg = egg
		data.stats.totalMixes += 1
		return {
			resultId = resultId,
			recipeKey = recipeKey,
			isNewDiscovery = true,
			reward = 0,
			beginnersLuck = false,
			egg = egg,
		}
	end

	-- End game: once every recipe is found, a recipe can come out Shiny (free play only).
	local shiny = false
	if recipeKey and data.discovered[recipeKey] then
		local roll = if rolls and rolls[3] then rolls[3] else 1
		shiny = Progression.isShiny(PlayerData.allFound(data), true, roll)
		if shiny then
			data.progress.shinyFound[resultId] = true
		end
	end

	data.collection[resultId] = (data.collection[resultId] or 0) + 1
	data.stats.totalMixes += 1
	local autoEquipped = PetEquip.shouldAutoEquip(resultId, data.wearing.Follower == nil)
	if autoEquipped then
		data.wearing.Follower = resultId
	end

	local isNew = false
	local reward = 0
	if recipeKey then
		if not data.discovered[recipeKey] then
			isNew = true
			data.discovered[recipeKey] = true
			data.stats.discoveries += 1
			reward = Catalog.getDiscoveryReward(resultId)
			addCoins(data, reward)
		end
	else
		data.stats.gloops += 1
	end

	return {
		resultId = resultId,
		recipeKey = recipeKey,
		isNewDiscovery = isNew,
		reward = reward,
		beginnersLuck = beginnersLuck,
		autoEquipped = autoEquipped,
		unlocked = PlayerData.unlockAchievements(data),
		shiny = shiny,
	}
end

-- Breaks the pending Mystery Egg: grants the result, the discovery and its reward, exactly once.
function PlayerData.breakEgg(data: Data): BrewOutcome?
	local egg = data.pendingEgg
	if not egg then
		return nil
	end
	data.pendingEgg = nil
	local resultId = egg.resultId
	data.collection[resultId] = (data.collection[resultId] or 0) + 1
	data.stats.eggsBroken += 1
	local autoEquipped = PetEquip.shouldAutoEquip(resultId, data.wearing.Follower == nil)
	if autoEquipped then
		data.wearing.Follower = resultId
	end
	local reward = 0
	local isNew = not data.discovered[egg.recipeKey]
	if isNew then
		data.discovered[egg.recipeKey] = true
		data.stats.discoveries += 1
		reward = Catalog.getDiscoveryReward(resultId)
		addCoins(data, reward)
	end
	return {
		resultId = resultId,
		recipeKey = egg.recipeKey,
		isNewDiscovery = isNew,
		reward = reward,
		beginnersLuck = false,
		autoEquipped = autoEquipped,
		unlocked = PlayerData.unlockAchievements(data),
	}
end

-- Sells one of a result. Returns the coins earned.
function PlayerData.sellResult(data: Data, resultId: unknown): (number?, string?)
	if not Catalog.isResult(resultId) then
		return nil, "InvalidResult"
	end
	local id = resultId :: string
	local count = data.collection[id] or 0
	if count <= 0 then
		return nil, "NotOwned"
	end
	if count == 1 then
		data.collection[id] = nil
		for slot, worn in data.wearing do
			if worn == id then
				data.wearing[slot] = nil
			end
		end
	else
		data.collection[id] = count - 1
	end
	local value = RecipeBook.getSellValue(id)
	addCoins(data, value)
	return value, nil
end

-- Puts an owned item into its slot, or empties the slot with "". The server calls this for the
-- Equip remote: both values come from the client, so both are checked here.
function PlayerData.wear(data: Data, slot: unknown, itemId: unknown): (boolean, string?)
	if not Slots.isSlot(slot) then
		return false, "WrongSlot"
	end
	local s = slot :: string
	if itemId == "" then
		data.wearing[s] = nil
		return true, nil
	end
	if not Slots.slotOf(itemId) then
		return false, "InvalidResult"
	end
	if not Slots.fits(itemId, s) then
		return false, "WrongSlot"
	end
	if not PlayerData.owns(data, itemId) then
		return false, "NotOwned"
	end
	data.wearing[s] = itemId :: string
	return true, nil
end

-- Buys a coin-priced boutique item. Robux and achievement items are refused here.
function PlayerData.buyWithCoins(data: Data, itemId: unknown): (boolean, string?)
	local item = Products.get(itemId)
	if not item then
		return false, "InvalidResult"
	end
	if item.priceType ~= "coin" or not item.active then
		return false, "NotForSale"
	end
	if data.owned[item.id] then
		return false, "AlreadyOwned"
	end
	if data.progress.level < Progression.itemLevel(item.id) then
		return false, "LevelLocked"
	end
	if data.coins < item.price then
		return false, "NotEnoughCoins"
	end
	data.coins -= item.price
	data.owned[item.id] = true
	return true, nil
end

-- Moves stashed ingredients into the bag while there is room. Returns how many moved.
function PlayerData.drainStash(data: Data): number
	local moved = 0
	local capacity = PlayerData.bagSize(data)
	while #data.stash > 0 and not Inventory.isFull(data.inventory, capacity) do
		Inventory.add(data.inventory, table.remove(data.stash, 1) :: string, capacity)
		moved += 1
	end
	return moved
end

-- Grants a paid Developer Product by its Config.ProductIds key: a set piece, a whole set or the
-- Ingredient Pack. Called once per receipt (the caller checks the PurchaseId first).
function PlayerData.grantProduct(data: Data, key: unknown): (boolean, string?)
	if type(key) ~= "string" then
		return false, "InvalidResult"
	end
	if key == Products.INGREDIENT_PACK.id then
		for _, id in Catalog.allIngredients() do
			if Catalog.isShopIngredient(id) then
				table.insert(data.stash, id)
			end
		end
		PlayerData.drainStash(data)
		return true, nil
	end
	for _, set in Products.SETS do
		if key == Products.setProductKey(set) then
			for _, item in Products.setItems(set) do
				data.owned[item.id] = true
			end
			return true, nil
		end
	end
	local item = Products.get(key)
	if item and item.priceType == "robux" then
		data.owned[item.id] = true
		return true, nil
	end
	return false, "InvalidResult"
end

-- Receipt idempotency: was this PurchaseId already granted (and saved with the profile)?
function PlayerData.isPurchaseProcessed(data: Data, purchaseId: string): boolean
	return table.find(data.purchases, purchaseId) ~= nil
end

function PlayerData.recordPurchase(data: Data, purchaseId: string)
	if PlayerData.isPurchaseProcessed(data, purchaseId) then
		return
	end
	table.insert(data.purchases, purchaseId)
	while #data.purchases > Config.PURCHASE_HISTORY do
		table.remove(data.purchases, 1)
	end
end

-- Whether the whole-set offer may be shown: only to players owning none of its pieces.
function PlayerData.canBuySet(data: Data, set: string): boolean
	for _, item in Products.setItems(set) do
		if data.owned[item.id] then
			return false
		end
	end
	return #Products.setItems(set) > 0
end

-- Progress towards each achievement: { [achievement] = { have, need } }.
function PlayerData.achievementProgress(data: Data): { [string]: { have: number, need: number } }
	local epicsNeed, epicsHave = 0, 0
	local found: { [string]: boolean } = {}
	for key in data.discovered do
		local id = RecipeBook.getResultForKey(key)
		if id then
			found[id] = true
		end
	end
	for id, info in Catalog.Results do
		if info.rarity == "Epic" and not Catalog.isEventResult(id) then
			epicsNeed += 1
			if found[id] then
				epicsHave += 1
			end
		end
	end
	-- Event recipes (winter) are a bonus: "every recipe" means every permanent one.
	return {
		AllRecipes = { have = RecipeBook.countPermanent(data.discovered), need = RecipeBook.getPermanentCount() },
		AllEpics = { have = epicsHave, need = epicsNeed },
		EggHunter = { have = data.stats.eggsBroken, need = Products.ACHIEVEMENTS.EggHunter.eggs },
		DailyWeek = { have = DailyGift.weekProgress(data.daily), need = Products.ACHIEVEMENTS.DailyWeek.days },
		-- Winter reward path (G18f).
		Snow10 = { have = data.snowflakes, need = Products.ACHIEVEMENTS.Snow10.snowflakes },
		Snow25 = { have = data.snowflakes, need = Products.ACHIEVEMENTS.Snow25.snowflakes },
		Snow100 = { have = data.snowflakes, need = Products.ACHIEVEMENTS.Snow100.snowflakes },
		-- Given by the server when Kar Dede becomes a giant (no progress of your own to show).
		KarDedeGiant = { have = if data.owned.KarDedeScarf then 1 else 0, need = 1 },
	}
end

-- Unlocks every achievement reward the player has earned and not yet got. Returns the new item
-- ids (for the "New reward unlocked" notice).
function PlayerData.unlockAchievements(data: Data): { string }
	local new = {}
	for name, progress in PlayerData.achievementProgress(data) do
		local item = (Products.ACHIEVEMENTS :: any)[name].item
		if progress.need > 0 and progress.have >= progress.need and not data.owned[item] then
			data.owned[item] = true
			table.insert(new, item)
		end
	end
	table.sort(new)
	return new
end

function PlayerData.setReduceEffects(data: Data, value: unknown): (boolean, string?)
	if type(value) ~= "boolean" then
		return false, "InvalidSetting"
	end
	data.reduceEffects = value
	return true, nil
end

-- Snapshot sent to the client. Copies tables so the client message never aliases save data.
-- Reveals only what this player already knows: their own discoveries (key -> result), sell
-- values of results they own, and the total recipe count. The recipe table stays on the server.
-- The shape matches Shared.ClientState (the client-side type).
-------------------------------------------------------------------------------- progression (G16)

-- True once every recipe is in the Discovery Book (Shiny results become possible).
function PlayerData.allFound(data: Data): boolean
	-- Every permanent recipe (event recipes are a bonus, see RecipeBook.isEventKey).
	return RecipeBook.countPermanent(data.discovered) >= RecipeBook.getPermanentCount()
end

-- Map zone indexes (MapLayout.Zones order) the player has open, for Mystery Egg spots.
function PlayerData.openZoneIndexes(data: Data): { [number]: boolean }
	local open = {}
	for index, zone in EggHunt.zoneList() do
		if Progression.isZoneOpen(data.progress.unlockedZones, zone.id) then
			open[index] = true
		end
	end
	return open
end

function PlayerData.isZoneIndexOpen(data: Data, index: number): boolean
	local zone = EggHunt.zoneList()[index]
	return zone ~= nil and Progression.isZoneOpen(data.progress.unlockedZones, zone.id)
end

function PlayerData.newNews(): ProgressNews
	return { xp = 0, coins = 0, levelUps = {}, zones = {}, goalsDone = {} }
end

local ACTION_XP: { [string]: number } = {
	mix = Progression.XP.mix,
	discover = Progression.XP.discovery,
	egg = Progression.XP.egg,
}

local function addXp(data: Data, news: ProgressNews, amount: number)
	if amount <= 0 then
		return
	end
	local p = data.progress
	local before = p.level
	p.xp += amount
	news.xp += amount
	p.level = Progression.levelFor(p.xp)
	for level = before + 1, p.level do
		table.insert(news.levelUps, level)
		local coins = Progression.levelCoins(level)
		addCoins(data, coins)
		news.coins += coins
	end
end

-- Counts one action: its XP and the goals it moves. Completed goals pay coins and XP.
-- Kinds: mix, discover (param rarity), rarity (param rarity), egg, collect, sell, unlock (param zone).
function PlayerData.record(data: Data, news: ProgressNews, kind: string, param: string?, amount: number?)
	addXp(data, news, (ACTION_XP[kind] or 0) * (amount or 1))
	for _, goal in Goals.record(data.progress.goals :: any, kind, param, amount) do
		local coins = Goals.coinsFor(goal.id)
		table.insert(news.goalsDone, { id = goal.id, kind = goal.kind, param = goal.param, coins = coins })
		addCoins(data, coins)
		news.coins += coins
		addXp(data, news, Progression.XP.goal)
	end
end

-- A gift from the game (community tree, daily gift): fixed coins and XP, never bought.
function PlayerData.grantGift(data: Data, news: ProgressNews, coins: number, xp: number)
	if coins > 0 then
		addCoins(data, math.floor(coins))
		news.coins += math.floor(coins)
	end
	addXp(data, news, math.floor(xp))
end

local MAX_STASH = 30 -- snowflakes waiting for bag room are capped (no endless pile)

-- A Snowflake from a snow pile (G18e). Counted for the reward path even when the bag is full:
-- then it waits in the stash (up to MAX_STASH). Returns false only when the stash is full too.
-- One of each shop ingredient for free (daily gift, Kar Dede's 4th height): what does not fit
-- in the bag waits in the stash, which free gifts never fill past MAX_STASH (the paid Ingredient
-- Pack is not capped).
local function addFreePack(data: Data)
	PlayerData.drainStash(data)
	for _, id in Catalog.allIngredients() do
		if Catalog.isShopIngredient(id) and #data.stash < MAX_STASH then
			table.insert(data.stash, id)
		end
	end
	PlayerData.drainStash(data)
end

-- A whole-server event gift (Kar Dede's heights, the tree's star): at most once per UTC day per
-- player, across servers. True when it may be given now (and marks it).
function PlayerData.takeEventGift(data: Data, key: string, today: number): boolean
	return EventGifts.take(data.eventGifts, key, today)
end

function PlayerData.collectSnowflake(data: Data): boolean
	data.snowflakes += 1
	local capacity = PlayerData.bagSize(data)
	if not Inventory.isFull(data.inventory, capacity) then
		Inventory.add(data.inventory, "Snowflake", capacity)
		return true
	end
	if #data.stash < MAX_STASH then
		table.insert(data.stash, "Snowflake")
		return true
	end
	return false
end

export type KarGift = {
	tier: string, -- Shared.KarDedeGift tier: ingredient, Gloop, Common, Rare, Epic
	itemId: string,
	snowflakes: number,
	xp: number,
	tree: number, -- community tree steps
	left: number, -- gifts left today
}

-- Gives Kar Dede one thing (G18i). `source` "bag" gives the ingredient in bag slot `value`;
-- "result" gives one spare copy of the creature/gear `value` (never the last one, never worn).
-- Pays Snowflakes (bag or stash, counted for the reward path) and XP. Returns the gift or nil
-- and a notice code.
function PlayerData.giveToKarDede(
	data: Data,
	news: ProgressNews,
	source: unknown,
	value: unknown,
	today: number
): (KarGift?, string?)
	local itemId: string
	if source == "bag" then
		if type(value) ~= "number" or value % 1 ~= 0 then
			return nil, "InvalidSlot"
		end
		local id = data.inventory[value]
		if id == nil or KarDedeGift.tierOf(id) ~= "ingredient" then
			return nil, "InvalidSlot"
		end
		itemId = id
	elseif source == "result" then
		if not Catalog.isResult(value) then
			return nil, "NotOwned"
		end
		itemId = value :: string
		local worn = false
		for _, w in data.wearing do
			if w == itemId then
				worn = true
			end
		end
		local problem = KarDedeGift.resultProblem(data.collection[itemId] or 0, worn)
		if problem then
			return nil, problem
		end
	else
		return nil, "InvalidSlot"
	end
	local tier = KarDedeGift.tierOf(itemId)
	if not tier then
		return nil, "InvalidSlot"
	end
	if not KarDedeGift.use(data.karGifts, today) then
		return nil, "GiftLimit"
	end
	if source == "bag" then
		table.remove(data.inventory, value :: number)
	else
		data.collection[itemId] -= 1
	end
	local reward = KarDedeGift.REWARDS[tier]
	for _ = 1, reward.snowflakes do
		PlayerData.collectSnowflake(data)
	end
	addXp(data, news, reward.xp)
	return {
		tier = tier,
		itemId = itemId,
		snowflakes = reward.snowflakes,
		xp = reward.xp,
		tree = reward.tree,
		left = KarDedeGift.left(data.karGifts, today),
	},
		nil
end

-- Kar Dede reached a new height (G18j): that height's fixed gift. Returns what was given, for
-- the notice ({coins, xp, snowflakes, pack, item}).
function PlayerData.grantKarDedeGift(data: Data, news: ProgressNews, step: number): { [string]: any }?
	local gift = KarDedeGrowth.GIFTS[step]
	if not gift then
		return nil
	end
	local given: { [string]: any } = {}
	local coins, xp = gift.coins or 0, gift.xp or 0
	if gift.item then
		if data.owned[gift.item] then
			coins += KarDedeGrowth.ITEM_FALLBACK_COINS
		else
			data.owned[gift.item] = true
			given.item = gift.item
		end
	end
	PlayerData.grantGift(data, news, coins, xp)
	given.coins = coins
	given.xp = xp
	for _ = 1, gift.snowflakes or 0 do
		PlayerData.collectSnowflake(data)
	end
	given.snowflakes = gift.snowflakes or 0
	if gift.pack then
		addFreePack(data)
		given.pack = true
	end
	return given
end

-- The Snow Buddy's level (G18j), 1-5.
function PlayerData.buddyLevel(data: Data): number
	return SnowBuddy.levelFor(data.buddyPoints)
end

-- Gives the following Snow Buddy a snowball worth `points` (G18j). Returns the new level, or
-- nil and a notice code when no Snow Buddy follows the player.
function PlayerData.canFeedBuddy(data: Data): boolean
	return (data.collection[SnowBuddy.ID] or 0) > 0 and data.wearing.Follower == SnowBuddy.ID
end

function PlayerData.feedBuddy(data: Data, points: number): (number?, string?)
	if not PlayerData.canFeedBuddy(data) then
		return nil, "BuddyNotOut"
	end
	data.buddyPoints += math.max(0, math.floor(points))
	return SnowBuddy.levelFor(data.buddyPoints), nil
end

-- Playing with a friend (G18g): records the bonus if it is due. The caller then gives the XP.
function PlayerData.takeFriendBonus(data: Data, since: { [number]: number }, now: number): boolean
	if not FriendBonus.isDue(since, data.friendBonusAt, now) then
		return false
	end
	data.friendBonusAt = now
	return true
end

-- The title shown under the level badge (G18f), or nil.
function PlayerData.titleOf(data: Data): string?
	return Products.titleFor(data.snowflakes)
end

function PlayerData.setNoSnowballs(data: Data, value: unknown): boolean
	data.noSnowballs = value == true
	return data.noSnowballs
end

export type DailyClaim = { day: number, kind: string, amount: number?, item: string? }

-- Claims today's daily gift (G18d). `today` is the UTC day number of the server clock. Returns
-- what was given (coins/XP go through `news`), or nil and an error code ("AlreadyClaimed").
function PlayerData.claimDaily(data: Data, news: ProgressNews, today: number): (DailyClaim?, string?)
	local day, err = DailyGift.claim(data.daily, today)
	if not day then
		return nil, err
	end
	local reward = DailyGift.REWARDS[day]
	if reward.kind == "coins" then
		PlayerData.grantGift(data, news, reward.amount or 0, 0)
		return { day = day, kind = "coins", amount = reward.amount }, nil
	elseif reward.kind == "xp" then
		PlayerData.grantGift(data, news, 0, reward.amount or 0)
		return { day = day, kind = "xp", amount = reward.amount }, nil
	elseif reward.kind == "pack" then
		-- Like the Ingredient Pack: what does not fit waits in the stash (capped).
		addFreePack(data)
		return { day = day, kind = "pack" }, nil
	end
	local item = reward.item :: string
	if data.owned[item] then
		PlayerData.grantGift(data, news, reward.fallbackCoins or 0, 0)
		return { day = day, kind = "coins", amount = reward.fallbackCoins }, nil
	end
	data.owned[item] = true
	return { day = day, kind = "item", item = item }, nil
end

-- The daily gift for the client: the next row day, whether it is ready, seconds to the next day.
function PlayerData.dailyState(data: Data, now: number): { day: number, ready: boolean, wait: number }
	local day, ready = DailyGift.next(data.daily, DailyGift.dayOf(now))
	return { day = day, ready = ready, wait = DailyGift.secondsToNextDay(now) }
end

-- Opens the zones the discovery count now reaches (counting "unlock" goals), drops goals that
-- can no longer be done and refills the goal list. `roll` in [0, 1) varies the new goals.
function PlayerData.settle(data: Data, news: ProgressNews, roll: number?)
	local p = data.progress
	for _, zone in Progression.unlockReached(p.unlockedZones, countKeys(data.discovered), Progression.levelFor(p.xp)) do
		table.insert(news.zones, zone)
		PlayerData.record(data, news, "unlock", zone)
	end
	local context = Goals.context(data.discovered, p.unlockedZones, data.stats.totalMixes)
	Goals.prune(p.goals :: any, context)
	Goals.fill(p.goals :: any, context, roll or 0)
end

-- Records what a finished brew or a broken egg did. `fromEgg`: the result came out of an egg
-- (the brew itself was counted when it ended).
function PlayerData.recordOutcome(data: Data, news: ProgressNews, outcome: BrewOutcome, fromEgg: boolean)
	if fromEgg then
		PlayerData.record(data, news, "egg")
	else
		PlayerData.record(data, news, "mix")
	end
	if outcome.egg then
		return -- nothing found yet: the egg still has to be broken
	end
	local info = Catalog.Results[outcome.resultId]
	local rarity = if info then info.rarity else nil
	if outcome.isNewDiscovery then
		PlayerData.record(data, news, "discover", rarity)
	end
	if rarity and outcome.recipeKey then
		PlayerData.record(data, news, "rarity", rarity)
	end
end

-- Buys the next tier of a cauldron upgrade with coins (client input, validated here).
function PlayerData.buyUpgrade(data: Data, kind: unknown, hasPass: boolean?): (boolean, string?)
	if not Progression.isUpgrade(kind) then
		return false, "NotForSale"
	end
	-- The Quick Cauldron pass already gives the shortest brew: Fast Mix would change nothing (G16b).
	if kind == "fastMix" and (hasPass or data.quickBrew) then
		return false, "PassCovers"
	end
	local upgrades = data.progress.upgrades :: any
	local tier = upgrades[kind :: string]
	local price = Progression.upgradePrice(kind :: string, tier)
	if not price then
		return false, "AlreadyOwned"
	end
	if data.coins < price then
		return false, "NotEnoughCoins"
	end
	data.coins -= price
	upgrades[kind :: string] = tier + 1
	return true, nil
end

-- What the client shows about progression.
function PlayerData.progressState(data: Data)
	local p = data.progress
	local level, into, need = Progression.levelProgress(p.xp)
	local goals = {}
	for _, g in p.goals do
		table.insert(goals, { id = g.id, kind = g.kind, param = g.param, target = g.target, have = g.have })
	end
	return {
		xp = p.xp,
		level = level,
		into = into,
		need = need,
		unlockedZones = table.clone(p.unlockedZones),
		goals = goals,
		upgrades = table.clone(p.upgrades),
		shinyFound = table.clone(p.shinyFound),
		bagSize = PlayerData.bagSize(data),
		allFound = PlayerData.allFound(data),
		discoveries = countKeys(data.discovered),
		hint = PlayerData.discoveryHint(data),
	}
end

-- The lock gate's hint (G16b): one ingredient, open to this player, that still has an
-- undiscovered permanent recipe ("try something with Kitten"). Only one ingredient is told,
-- never the pair: the recipe table stays on the server. Nil when nothing is left to find.
function PlayerData.discoveryHint(data: Data): string?
	local keys = RecipeBook.getRecipeKeys()
	table.sort(keys)
	local open = data.progress.unlockedZones
	for _, key in keys do
		local a, b = Catalog.parseKey(key)
		if
			a
			and b
			and not data.discovered[key]
			and not RecipeBook.isEventKey(key)
			and not Catalog.isElement(a)
			and not Catalog.isElement(b)
			and Progression.isIngredientOpen(a, open)
			and Progression.isIngredientOpen(b, open)
		then
			-- The less obvious half changes with how many were found (not always the same one).
			return if countKeys(data.discovered) % 2 == 0 then a else b
		end
	end
	return nil
end

function PlayerData.toClientState(data: Data, brewSecondsLeft: number?)
	local discovered: { [string]: string } = {}
	for key in data.discovered do
		local resultId = RecipeBook.getResultForKey(key)
		if resultId then
			discovered[key] = resultId
		end
	end
	local sellValues: { [string]: number } = {}
	for resultId in data.collection do
		sellValues[resultId] = RecipeBook.getSellValue(resultId)
	end
	-- First-minute guide hint only: which ingredients go with the first one in the bag.
	-- Sent only before the first brew, so it reveals very little.
	local guidePartners: { string } = {}
	if data.stats.totalMixes == 0 and #data.inventory >= 1 then
		-- Only partners from open zones: the guide must never lead to a lock fence (G16).
		for _, id in RecipeBook.getPartners(data.inventory[1]) do
			if Progression.isIngredientOpen(id, data.progress.unlockedZones) then
				table.insert(guidePartners, id)
			end
		end
	end
	return {
		coins = data.coins,
		inventory = table.clone(data.inventory),
		collection = table.clone(data.collection),
		sellValues = sellValues,
		wearing = table.clone(data.wearing),
		owned = table.clone(data.owned),
		stashCount = #data.stash,
		quickBrew = data.quickBrew,
		reduceEffects = data.reduceEffects,
		achievements = PlayerData.achievementProgress(data),
		discovered = discovered,
		recipeCount = RecipeBook.getRecipeCount(),
		completion = RecipeBook.getCompletionPercent(data.discovered),
		totalMixes = data.stats.totalMixes,
		guidePartners = guidePartners,
		isBrewing = data.pendingBrew ~= nil,
		brewSecondsLeft = if data.pendingBrew then math.max(0, brewSecondsLeft or 0) else 0,
		volumes = table.clone(data.volumes),
		hasEgg = data.pendingEgg ~= nil,
		introSeen = data.introSeen,
		secretSpots = table.clone(data.secretSpots),
		progress = PlayerData.progressState(data),
		daily = PlayerData.dailyState(data, os.time()),
		snowflakes = data.snowflakes,
		noSnowballs = data.noSnowballs,
		karGiftsLeft = KarDedeGift.left(data.karGifts, DailyGift.dayOf(os.time())),
		buddyLevel = SnowBuddy.levelFor(data.buddyPoints),
		buddyToNext = SnowBuddy.toNext(data.buddyPoints),
	}
end

return PlayerData
