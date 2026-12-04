--!strict
-- First-minute guide: which step the player is on, where the guide trail points,
-- and which two bag slots to pre-select at the cauldron. Pure.

local Recipes = if script then require(script.Parent.Recipes) else require("./Recipes")

local Tutorial = {}

Tutorial.STEP_TEXT = {
	"1/3  Grab 2 ingredients",
	"2/3  Go to the cauldron",
	"3/3  Mix!",
}

-- 0 = guide finished (after the first brew started), otherwise 1..3.
function Tutorial.getStep(bagCount: number, totalMixes: number, isBrewing: boolean, nearCauldron: boolean): number
	if totalMixes > 0 or isBrewing then
		return 0
	end
	if bagCount < 2 then
		return 1
	end
	if not nearCauldron then
		return 2
	end
	return 3
end

export type Candidate = { id: any, ingredient: string, distance: number }

-- Picks the spawn the guide trail should point at. With one ingredient in the bag it prefers
-- the nearest ingredient that makes a recipe with it; otherwise the nearest one.
function Tutorial.pickTarget(bag: { string }, candidates: { Candidate }): any
	local partners: { [string]: boolean } = {}
	if #bag == 1 then
		for _, p in Recipes.getPartners(bag[1]) do
			partners[p] = true
		end
	end
	local best, bestDistance = nil, math.huge
	local bestPartner, bestPartnerDistance = nil, math.huge
	for _, c in candidates do
		if c.distance < bestDistance then
			best, bestDistance = c.id, c.distance
		end
		if partners[c.ingredient] and c.distance < bestPartnerDistance then
			bestPartner, bestPartnerDistance = c.id, c.distance
		end
	end
	return if bestPartner ~= nil then bestPartner else best
end

-- Two slots to pre-select when the player reaches the cauldron with nothing picked.
-- Prefers a pair that is a recipe the player has not discovered yet, then any recipe,
-- then simply the first two slots. Returns nil if the bag has fewer than two items.
function Tutorial.suggestPair(bag: { string }, discovered: { [string]: boolean }): { number }?
	if #bag < 2 then
		return nil
	end
	local anyRecipe: { number }? = nil
	for i = 1, #bag - 1 do
		for j = i + 1, #bag do
			local key = Recipes.makeKey(bag[i], bag[j])
			if key and Recipes.isRecipeKey(key) then
				if not discovered[key] then
					return { i, j }
				end
				anyRecipe = anyRecipe or { i, j }
			end
		end
	end
	return anyRecipe or { 1, 2 }
end

return Tutorial
