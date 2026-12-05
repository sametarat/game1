--!strict
-- Effect budget by the player's graphics quality (7d). Pure, tested with Lune; Client.QualityView
-- reads UserGameSettings.SavedQualityLevel and applies it.
--   * Every particle emitter is capped (MAX_RATE per second, MAX_BURST per Emit).
--   * On low quality (levels 1-3) particle rates and bursts drop to LOW_FACTOR, the old-style
--     Sparkles/Fire/Smoke effects are switched off, and lights are dimmer and never cast shadows.
-- "Automatic" (0) counts as normal: Roblox already lowers detail by itself there.

local Quality = {}

Quality.LOW_MAX_LEVEL = 3
Quality.MAX_RATE = 20
Quality.MAX_BURST = 30
Quality.LOW_FACTOR = 0.4
Quality.LOW_LIGHT = 0.5

-- `savedLevel`: 0 = Automatic, 1-10 = the quality slider.
function Quality.isLow(savedLevel: number?): boolean
	return type(savedLevel) == "number" and savedLevel >= 1 and savedLevel <= Quality.LOW_MAX_LEVEL
end

function Quality.rate(rate: number, low: boolean): number
	local capped = math.clamp(rate, 0, Quality.MAX_RATE)
	return if low then capped * Quality.LOW_FACTOR else capped
end

-- Particles for one Emit() call; at least 1 when anything was asked for.
function Quality.burst(count: number, low: boolean): number
	if count <= 0 then
		return 0
	end
	local capped = math.min(count, Quality.MAX_BURST)
	return math.max(1, math.floor((if low then capped * Quality.LOW_FACTOR else capped) + 0.5))
end

function Quality.lightBrightness(brightness: number, low: boolean): number
	return if low then brightness * Quality.LOW_LIGHT else brightness
end

return Quality
