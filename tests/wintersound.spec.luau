local T = require("./TestLib")
local SoundCatalog = require("../src/shared/SoundCatalog")
local WinterLook = require("../src/shared/WinterLook")

local function winterOrAmbience(key: string): boolean
	return string.sub(key, 1, 4) == "kis." or string.sub(key, 1, 9) == "ambience."
end

return T.describe("Winter and ambience recordings (G18l)", function()
	T.it("every kis.* and ambience.* key has numeric asset ids (or is a known empty one)", function()
		local bad = {}
		for key, e in SoundCatalog.Sounds do
			if winterOrAmbience(key) then
				if #e.ids == 0 then
					if not SoundCatalog.OPTIONAL[key] then
						table.insert(bad, key .. " (empty)")
					end
				end
				for _, id in e.ids do
					if not string.match(id, "^rbxassetid://%d+$") then
						table.insert(bad, key .. " " .. id)
					end
				end
			end
		end
		T.expectEqual(table.concat(bad, ", "), "")
	end)

	T.it("one-shots wait between plays; loops loop", function()
		for key, e in SoundCatalog.Sounds do
			if winterOrAmbience(key) then
				T.expectEqual(type(e.cooldown), "number", key)
				if not e.loop then
					T.expectTrue(e.cooldown > 0, key .. " needs a cooldown")
				end
			end
		end
		T.expectTrue(SoundCatalog.Sounds["kis.roll"].loop)
		T.expectTrue(SoundCatalog.Sounds["kis.sleigh"].loop)
		T.expectTrue(SoundCatalog.Sounds["kis.jingle"].cooldown >= 12, "a jingle at most every 12 s")
	end)

	T.it("ambience stays at least 6 dB under the music", function()
		local music = SoundCatalog.MUSIC.volume
		for key, e in SoundCatalog.Sounds do
			if string.sub(key, 1, 9) == "ambience." then
				T.expectEqual(e.group, "Ambience", key)
				local db = 20 * math.log10(e.volume / music)
				T.expectTrue(db <= -6, key .. string.format(" is %.1f dB", db))
			end
		end
	end)

	T.it("the Winter group: effects slider, the glue and a low cut; every kis.* sound in it", function()
		T.expectTrue(table.find(SoundCatalog.GROUPS, "Winter") ~= nil)
		T.expectEqual(SoundCatalog.SETTING_FOR_GROUP.Winter, "Effects")
		T.expectTrue(SoundCatalog.GLUE.groups.Winter == true)
		T.expectTrue(SoundCatalog.LOW_CUT.groups.Winter == true and SoundCatalog.LOW_CUT.groups.Ambience == true)
		T.expectTrue(SoundCatalog.LOW_CUT.eq.LowGain <= -6)
		for key, e in SoundCatalog.Sounds do
			if string.sub(key, 1, 4) == "kis." then
				T.expectEqual(e.group, "Winter", key)
			end
		end
	end)

	T.it("no synth motif any more; Kar Dede's voice keys are silent until recorded", function()
		T.expectEqual(SoundCatalog.Sounds["kis.motif"], nil)
		for _, key in { "kis.laugh", "kis.sneeze", "kis.shiver" } do
			T.expectTrue(SoundCatalog.Sounds[key] ~= nil, key)
			T.expectEqual((SoundCatalog.choose(key, 0.5, 0.5)), nil, key .. " plays nothing")
		end
	end)

	T.it("the rolling loop: deeper as the ball grows, as loud as you push", function()
		local maxSize = #WinterLook.ROLL
		local small, quiet = SoundCatalog.rollSound(1, maxSize, 0)
		local giant, loud = SoundCatalog.rollSound(maxSize, maxSize, 2)
		T.expectTrue(math.abs(small - 1.1) < 1e-6 and math.abs(giant - 0.8) < 1e-6)
		T.expectEqual(quiet, 0)
		T.expectEqual(loud, 1)
	end)
end)
