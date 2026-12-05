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
}

export type Data = {
	coins: number,
	inventory: { string },
	collection: { [string]: number }, -- result id -> count
	equipped: string, -- result id, or "" for nothing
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
	autoEquipped: boolean?, -- the player's first pet: equipped by itself
}

function PlayerData.newTemplate(): Data
	return {
		coins = Config.STARTING_COINS,
		inventory = {},
		collection = {},
		equipped = "",
		discovered = {},
		stats = { totalMixes = 0, discoveries = 0, gloops = 0, coinsEarned = 0 },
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

	if type(data.equipped) ~= "string" or (data.collection[data.equipped] or 0) <= 0 then
		data.equipped = ""
	end

	local stats = if type(data.stats) == "table" then data.stats else {} :: any
	for _, name in { "totalMixes", "discoveries", "gloops", "coinsEarned" } do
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

	local hadPet = PetEquip.ownsPet(data.collection)
	data.collection[resultId] = (data.collection[resultId] or 0) + 1
	data.stats.totalMixes += 1
	local autoEquipped = PetEquip.shouldAutoEquip(resultId, hadPet)
	if autoEquipped then
		data.equipped = resultId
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
	local hadPet = PetEquip.ownsPet(data.collection)
	data.collection[resultId] = (data.collection[resultId] or 0) + 1
	local autoEquipped = PetEquip.shouldAutoEquip(resultId, hadPet)
	if autoEquipped then
		data.equipped = resultId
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
		if data.equipped == id then
			data.equipped = ""
		end
	else
		data.collection[id] = count - 1
	end
	local value = RecipeBook.getSellValue(id)
	addCoins(data, value)
	return value, nil
end

-- Equips an owned result, or unequips with "".
function PlayerData.equip(data: Data, resultId: unknown): (boolean, string?)
	if resultId == "" then
		data.equipped = ""
		return true, nil
	end
	if not Catalog.isResult(resultId) then
		return false, "InvalidResult"
	end
	local id = resultId :: string
	if (data.collection[id] or 0) <= 0 then
		return false, "NotOwned"
	end
	data.equipped = id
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
		equipped = data.equipped,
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
