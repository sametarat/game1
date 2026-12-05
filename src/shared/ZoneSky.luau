--!strict
-- Zone skies (G10i): every zone has its own sky/light theme, and the plaza is neutral. Pure data
-- and maths, tested with Lune; the client (SkyController) tweens Lighting towards blend().
-- Colours are {r, g, b} 0-255. All themes stay within the G8 brightness rules: only colour,
-- haze and time of day change, never Lighting.Brightness or Bloom.

local MapLayout = if script then require(script.Parent.MapLayout) else require("./MapLayout")
local Zones = if script then require(script.Parent.Zones) else require("./Zones")

local ZoneSky = {}

export type Theme = {
	atmosphereColor: { number },
	atmosphereDecay: { number },
	density: number,
	haze: number,
	tint: { number },
	saturation: number,
	cloudCover: number,
	cloudColor: { number },
	clockTime: number,
}

ZoneSky.PLAZA = "Plaza"
-- Inside ZONE_RADIUS a zone is fully its theme; it fades out over BLEND_WIDTH studs outside it.
ZoneSky.BLEND_WIDTH = 14
-- The client only starts a new tween when some weight moved by more than this (no flicker).
ZoneSky.HYSTERESIS = 0.08

ZoneSky.Themes = {
	-- Neutral, bright afternoon (the Lighting values in default.project.json).
	Plaza = {
		atmosphereColor = { 200, 186, 238 },
		atmosphereDecay = { 158, 140, 217 },
		density = 0.25,
		haze = 1.2,
		tint = { 255, 250, 255 },
		saturation = 0.15,
		cloudCover = 0.45,
		cloudColor = { 255, 255, 255 },
		clockTime = 14,
	},
	-- Winter Mix (G18b): the plaza becomes a pink-purple winter evening. Still inside the G8
	-- limits (the sun stays up); only used while the event is on (ZoneSky.withWinter).
	WinterPlaza = {
		atmosphereColor = { 226, 196, 246 },
		atmosphereDecay = { 170, 120, 220 },
		density = 0.3,
		haze = 1.6,
		tint = { 250, 240, 255 },
		saturation = 0.1,
		cloudCover = 0.6,
		cloudColor = { 255, 236, 250 },
		clockTime = 17.2,
	},
} :: { [string]: Theme }
ZoneSky.WINTER = "WinterPlaza"
-- Every zone's own theme comes from its zone file (Shared.Zones).
for _, zone in Zones.list do
	ZoneSky.Themes[zone.id] = zone.sky :: any
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Theme weights at a world position: { [themeId] = weight }, always summing to 1.
-- Zones do not overlap, so at most one zone and the plaza share a position.
function ZoneSky.weightsAt(x: number, z: number): { [string]: number }
	local weights: { [string]: number } = {}
	local zoneTotal = 0
	for i, zone in MapLayout.Zones do
		local cx, cz = MapLayout.getZoneCenter(i)
		local distance = math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
		local w = 1 - smooth((distance - MapLayout.ZONE_RADIUS) / ZoneSky.BLEND_WIDTH)
		if w > 0 then
			weights[zone.id] = w
			zoneTotal += w
		end
	end
	if zoneTotal > 1 then
		for id, w in weights do
			weights[id] = w / zoneTotal
		end
		zoneTotal = 1
	end
	if zoneTotal < 1 then
		weights[ZoneSky.PLAZA] = 1 - zoneTotal
	end
	return weights
end

-- During Winter Mix the plaza's share of the weights uses the winter theme instead.
function ZoneSky.withWinter(weights: { [string]: number }, winter: boolean): { [string]: number }
	if not winter or not weights[ZoneSky.PLAZA] then
		return weights
	end
	local out = table.clone(weights)
	out[ZoneSky.WINTER] = out[ZoneSky.PLAZA]
	out[ZoneSky.PLAZA] = nil
	return out
end

-- Blends the themes by weight (colours and numbers mix linearly).
function ZoneSky.blend(weights: { [string]: number }): Theme
	local out: any = {}
	local plaza = ZoneSky.Themes.Plaza
	for key, value in plaza :: any do
		if type(value) == "table" then
			out[key] = { 0, 0, 0 }
		else
			out[key] = 0
		end
	end
	for id, w in weights do
		local theme = ZoneSky.Themes[id] :: any
		for key, value in theme do
			if type(value) == "table" then
				for c = 1, 3 do
					out[key][c] += value[c] * w
				end
			else
				out[key] += value * w
			end
		end
	end
	return out :: Theme
end

-- True when the new weights differ enough from the applied ones to start a new tween.
function ZoneSky.changed(applied: { [string]: number }?, new: { [string]: number }): boolean
	if not applied then
		return true
	end
	for id, w in new do
		if math.abs(w - (applied[id] or 0)) > ZoneSky.HYSTERESIS then
			return true
		end
	end
	for id, w in applied do
		if new[id] == nil and w > ZoneSky.HYSTERESIS then
			return true
		end
	end
	return false
end

return ZoneSky
