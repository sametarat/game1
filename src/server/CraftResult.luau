--!strict
-- The payload the client gets after a mix or a broken Mystery Egg (docs/mix-efektleri-tasarim.md
-- section 5, M2 / Ö1). The server decides every flag; the client only plays effects with them.
-- Pure, tested with Lune.

local Catalog: typeof(require(game.ReplicatedStorage.Shared.Catalog)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Catalog)
	else (require :: any)("../shared/Catalog")
local RecipeBook = if script then require(script.Parent.RecipeBook) else require("./RecipeBook")

local CraftResult = {}

export type Payload = {
	itemId: string,
	rarity: string, -- Common | Rare | Epic
	category: string, -- Pet | Gear (Ingredient and Wear later)
	isNewForPlayer: boolean, -- first time this player made it
	isFirstInServer: boolean, -- first time anyone on this server made it
	bookPercent: number, -- the player's Discovery Book percentage after this result
	reward: number, -- one-time discovery coins
	isGloop: boolean, -- the friendly "not a recipe" result
	-- Kept for the existing client code:
	resultId: string,
	recipeKey: string?,
	isNewDiscovery: boolean,
	beginnersLuck: boolean,
	autoEquipped: boolean, -- the player's first pet, equipped by itself (no Equip button)
}

-- Recipes someone on this server already discovered (one per server instance).
export type ServerFirsts = { [string]: boolean }

function CraftResult.newServerFirsts(): ServerFirsts
	return {}
end

-- True the first time `recipeKey` is discovered on this server (and records it).
function CraftResult.claimServerFirst(firsts: ServerFirsts, recipeKey: string?, isNew: boolean): boolean
	if not recipeKey or not isNew or firsts[recipeKey] then
		return false
	end
	firsts[recipeKey] = true
	return true
end

-- Builds the payload from a brew/egg outcome and the player's data after it was applied.
function CraftResult.build(
	outcome: {
		resultId: string,
		recipeKey: string?,
		isNewDiscovery: boolean,
		reward: number,
		beginnersLuck: boolean,
		autoEquipped: boolean?,
	},
	discovered: { [string]: boolean },
	firsts: ServerFirsts
): Payload
	local info = Catalog.Results[outcome.resultId]
	return {
		itemId = outcome.resultId,
		rarity = if info then info.rarity else "Common",
		category = if info then info.kind else "Pet",
		isNewForPlayer = outcome.isNewDiscovery,
		isFirstInServer = CraftResult.claimServerFirst(firsts, outcome.recipeKey, outcome.isNewDiscovery),
		bookPercent = RecipeBook.getCompletionPercent(discovered),
		reward = outcome.reward,
		isGloop = outcome.resultId == Catalog.GLOOP,
		resultId = outcome.resultId,
		recipeKey = outcome.recipeKey,
		isNewDiscovery = outcome.isNewDiscovery,
		beginnersLuck = outcome.beginnersLuck,
		autoEquipped = outcome.autoEquipped == true,
	}
end

return CraftResult
