--!strict
-- First-minute guide: which step the player is on, where the guide trail points,
-- and which two bag slots to pre-select at the cauldron. Pure.
-- The client does not know the recipe table; during the tutorial the server sends `partners`:
-- the ingredients that make a recipe with the first ingredient in the bag.

local Tutorial = {}

-- Text keys in Shared.Strings, per step.
Tutorial.STEP_KEYS = { "guide.step1", "guide.step2", "guide.step3" }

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
-- the nearest partner ingredient (from the server hint); otherwise the nearest one.
function Tutorial.pickTarget(bag: { string }, candidates: { Candidate }, partners: { string }?): any
	local partnerSet: { [string]: boolean } = {}
	if #bag == 1 and partners then
		for _, p in partners do
			partnerSet[p] = true
		end
	end
	local best, bestDistance = nil, math.huge
	local bestPartner, bestPartnerDistance = nil, math.huge
	for _, c in candidates do
		if c.distance < bestDistance then
			best, bestDistance = c.id, c.distance
		end
		if partnerSet[c.ingredient] and c.distance < bestPartnerDistance then
			bestPartner, bestPartnerDistance = c.id, c.distance
		end
	end
	return if bestPartner ~= nil then bestPartner else best
end

-- Two slots to pre-select when the player reaches the cauldron with nothing picked.
-- With a server hint, pairs slot 1 with a partner of it; otherwise the first two slots.
-- Returns nil if the bag has fewer than two items.
function Tutorial.suggestPair(bag: { string }, partners: { string }?): { number }?
	if #bag < 2 then
		return nil
	end
	if partners then
		for j = 2, #bag do
			if table.find(partners, bag[j]) then
				return { 1, j }
			end
		end
	end
	return { 1, 2 }
end

return Tutorial
