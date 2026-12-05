--!strict
-- Spreads players who arrive together over a small area around the spawn point, so nobody lands
-- inside someone else (pure, tested with Lune; Server.SpawnService moves the characters).

local SpawnSpread = {}

-- Offsets (x, z) from the spawn centre: the centre and a ring around it.
SpawnSpread.SLOTS = {
	{ 0, 0 },
	{ 3.5, 0 },
	{ -3.5, 0 },
	{ 1.75, 3 },
	{ -1.75, 3 },
	{ 1.75, -3 },
	{ -1.75, -3 },
} :: { { number } }

SpawnSpread.AREA_RADIUS = 4 -- every slot lies within this many studs of the centre

-- Picks the slot farthest from the other players near the spawn (offsets relative to the
-- centre). Ties go to the earlier slot, so a lone player lands in the middle.
function SpawnSpread.choose(others: { { number } }): { number }
	local best, bestGap = SpawnSpread.SLOTS[1], -1
	for _, slot in SpawnSpread.SLOTS do
		local gap = math.huge
		for _, o in others do
			local dx, dz = slot[1] - o[1], slot[2] - o[2]
			gap = math.min(gap, math.sqrt(dx * dx + dz * dz))
		end
		if gap > bestGap + 1e-6 then
			best, bestGap = slot, gap
		end
	end
	return best
end

return SpawnSpread
