--!strict
-- Rules of the loading screen (Client loading screen in ReplicatedFirst). Pure, tested with Lune.
-- The screen stays only until the map is built and the character is there (at most MAX_SECONDS);
-- asset preloading runs afterwards in the background, while the tour already plays.
-- Target: Play -> first tour frame within TARGET_SECONDS on a good connection.

local LoadingRules = {}

LoadingRules.MAX_SECONDS = 12
LoadingRules.FADE_SECONDS = 0.35
LoadingRules.TARGET_SECONDS = 3
LoadingRules.START_ATTRIBUTE = "LoadStartClock" -- os.clock() when the screen started (LoadTiming)
LoadingRules.READY_ATTRIBUTE = "Ready" -- set on workspace.MixWorld by the server once it is built
LoadingRules.DONE_ATTRIBUTE = "LoadingDone" -- set on the local player when the screen is gone

-- Stages, in order, with the share of the bar each one fills.
LoadingRules.STAGES = {
	{ id = "map", share = 0.5 }, -- MixWorld built and marked Ready
	{ id = "character", share = 0.5 }, -- the character with its HumanoidRootPart
}

-- Bar fill 0-1: all stages before `stage` are full, `stage` is filled by `part` (0-1).
function LoadingRules.progress(stage: string, part: number): number
	local total = 0
	for _, s in LoadingRules.STAGES do
		if s.id == stage then
			return math.clamp(total + s.share * math.clamp(part, 0, 1), 0, 1)
		end
		total += s.share
	end
	return 1
end

-- True once the screen should go: everything loaded, or the time limit passed.
function LoadingRules.shouldClose(elapsed: number, done: boolean): boolean
	return done or elapsed >= LoadingRules.MAX_SECONDS
end

-- Turkish players see Turkish (the rest of the strings are not loaded this early).
function LoadingRules.text(localeId: string?): string
	if type(localeId) == "string" and string.sub(string.lower(localeId), 1, 2) == "tr" then
		return "Karıştırılıyor..."
	end
	return "Mixing..."
end

return LoadingRules
