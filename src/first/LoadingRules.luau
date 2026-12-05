--!strict
-- Rules of the loading screen (Client loading screen in ReplicatedFirst). Pure, tested with Lune.
-- The screen stays until the map is built and the key assets are preloaded, at most MAX_SECONDS;
-- after that the game opens anyway.

local LoadingRules = {}

LoadingRules.MAX_SECONDS = 12
LoadingRules.FADE_SECONDS = 0.6
LoadingRules.READY_ATTRIBUTE = "Ready" -- set on workspace.MixWorld by the server once it is built
LoadingRules.DONE_ATTRIBUTE = "LoadingDone" -- set on the local player when the screen is gone

-- Stages, in order, with the share of the bar each one fills.
LoadingRules.STAGES = {
	{ id = "game", share = 0.2 }, -- game:IsLoaded()
	{ id = "map", share = 0.3 }, -- MixWorld built and marked Ready
	{ id = "assets", share = 0.5 }, -- ContentProvider:PreloadAsync, per asset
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
