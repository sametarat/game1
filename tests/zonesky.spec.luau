local T = require("./TestLib")
local ZoneSky = require("../src/shared/ZoneSky")
local MapLayout = require("../src/shared/MapLayout")

local function total(weights: { [string]: number }): number
	local sum = 0
	for _, w in weights do
		sum += w
	end
	return sum
end

return T.describe("ZoneSky", function()
	T.it("every zone has a theme with all fields", function()
		local fields = 0
		for _ in ZoneSky.Themes.Plaza :: any do
			fields += 1
		end
		for _, zone in MapLayout.Zones do
			local theme = ZoneSky.Themes[zone.id] :: any
			T.expectTrue(theme ~= nil, "no theme for " .. zone.id)
			local count = 0
			for _ in theme do
				count += 1
			end
			T.expectEqual(count, fields)
		end
	end)

	T.it("each zone centre gives its own theme", function()
		for i, zone in MapLayout.Zones do
			local x, z = MapLayout.getZoneCenter(i)
			local w = ZoneSky.weightsAt(x, z)
			T.expectEqual(w[zone.id], 1)
			T.expectTrue(math.abs(total(w) - 1) < 1e-9)
			local theme = ZoneSky.blend(w)
			T.expectTrue(math.abs(theme.clockTime - ZoneSky.Themes[zone.id].clockTime) < 1e-9)
		end
	end)

	T.it("the plaza is neutral", function()
		-- (The spawn moved to the market edge in the intro-tour task, so it now has the market sky.)
		for _, p in { { 0, 0 }, { 15, -10 } } do
			local w = ZoneSky.weightsAt(p[1], p[2])
			T.expectEqual(w.Plaza, 1)
		end
	end)

	T.it("weights always sum to 1 and change smoothly across a border", function()
		local last
		for step = 0, 130 do
			for i = 1, #MapLayout.Zones do
				local cx, cz = MapLayout.getZoneCenter(i)
				local len = math.sqrt(cx * cx + cz * cz)
				local x, z = cx / len * step, cz / len * step
				local w = ZoneSky.weightsAt(x, z)
				T.expectTrue(math.abs(total(w) - 1) < 1e-9, "sum at " .. step)
				if i == 1 then
					local v = w[MapLayout.Zones[1].id] or 0
					if last then
						T.expectTrue(math.abs(v - last) < 0.12, "jump at " .. step)
					end
					last = v
				end
			end
		end
		-- Diagonal between two zones also sums to 1.
		local w = ZoneSky.weightsAt(60, 60)
		T.expectTrue(math.abs(total(w) - 1) < 1e-9)
	end)

	T.it("blending half-way gives values in between", function()
		local theme = ZoneSky.blend({ Plaza = 0.5, Volcano = 0.5 })
		T.expectTrue(math.abs(theme.clockTime - (14 + 17.4) / 2) < 1e-9)
		T.expectTrue(math.abs(theme.atmosphereColor[1] - (200 + 255) / 2) < 1e-9)
	end)

	T.it("hysteresis: small changes do not retrigger, large ones do", function()
		T.expectTrue(ZoneSky.changed(nil, { Plaza = 1 }))
		T.expectTrue(not ZoneSky.changed({ Plaza = 1 }, { Plaza = 0.95, Ocean = 0.05 }))
		T.expectTrue(ZoneSky.changed({ Plaza = 1 }, { Plaza = 0.8, Ocean = 0.2 }))
		T.expectTrue(ZoneSky.changed({ Plaza = 0.5, Ocean = 0.5 }, { Plaza = 1 }))
	end)

	T.it("themes stay within the readability limits", function()
		for id, theme in ZoneSky.Themes do
			T.expectTrue(theme.density <= 0.4, id .. " too foggy")
			T.expectTrue(theme.haze <= 2.5, id .. " too hazy")
			T.expectTrue(theme.saturation <= 0.25, id .. " too saturated")
			T.expectTrue(theme.clockTime >= 12 and theme.clockTime <= 17.9, id .. " too dark")
		end
	end)
end)
