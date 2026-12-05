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
local RecipeBook = if script then require(script.Parent.RecipeBook) else require("./RecipeBook")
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
}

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
	}
end

local function isCount(value: unknown): boolean
	return type(value) == "number" and value == value and value >= 0 and value ~= math.huge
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
	data.inventory = Inventory.sanitize(data.inventory)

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
			if Catalog.isShopIngredient(id) then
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
	if Inventory.isFull(data.inventory) then
		return false, "InventoryFull"
	end
	Inventory.add(data.inventory, ingredientId)
	return true, nil
end

-- Picking up a special element at a Hidden Discovery Spot. `index` is the candidate the server
-- has the element on right now (never from the client). Personal: only this player's record
-- changes. Returns the collect result (first of its type, zone completed) or an error code.
function PlayerData.collectSecret(data: Data, elementId: unknown, index: unknown): (SecretCollect?, string?)
	if not Catalog.isElement(elementId) then
		return nil, "InvalidSecret"
	end
	if Inventory.isFull(data.inventory) then
		return nil, "InventoryFull"
	end
	local result, err = SecretSpots.collect(data.secretSpots, elementId, index)
	if not result then
		return nil, err
	end
	Inventory.add(data.inventory, elementId)
	return result, nil
end

-- Buying an ingredient with coins at the shop.
function PlayerData.buyIngredient(data: Data, ingredientId: unknown): (boolean, string?)
	if not Catalog.isShopIngredient(ingredientId) then
		return false, "InvalidIngredient"
	end
	if Inventory.isFull(data.inventory) then
		return false, "InventoryFull"
	end
	local price = Catalog.IngredientInfo[ingredientId :: string].price
	if data.coins < price then
		return false, "NotEnoughCoins"
	end
	data.coins -= price
	Inventory.add(data.inventory, ingredientId)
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
		Inventory.add(data.inventory, pending.a)
		Inventory.add(data.inventory, pending.b)
		return nil
	end

	-- The very first brew is never Gloop: it becomes a real recipe containing the first ingredient.
	-- The Discovery Book records that recipe's real ingredients, so it never shows wrong info.
	local beginnersLuck = false
	if data.stats.totalMixes == 0 and recipeKey == nil then
		local luckyId, luckyKey = RecipeBook.getBeginnerRecipe(pending.a, pending.b)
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
		local zone, spot = EggHunt.pickSpot(recipeKey, r[1], r[2], occupied)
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
	while #data.stash > 0 and not Inventory.isFull(data.inventory) do
		Inventory.add(data.inventory, table.remove(data.stash, 1) :: string)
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
		if info.rarity == "Epic" then
			epicsNeed += 1
			if found[id] then
				epicsHave += 1
			end
		end
	end
	local recipesHave = 0
	for _ in data.discovered do
		recipesHave += 1
	end
	return {
		AllRecipes = { have = recipesHave, need = RecipeBook.getRecipeCount() },
		AllEpics = { have = epicsHave, need = epicsNeed },
		EggHunter = { have = data.stats.eggsBroken, need = Products.ACHIEVEMENTS.EggHunter.eggs },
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
		guidePartners = RecipeBook.getPartners(data.inventory[1])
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
	}
end

return PlayerData
