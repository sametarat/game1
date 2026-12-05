local T = require("./TestLib")
local fs = require("@lune/fs")
local SoundCatalog = require("../src/shared/SoundCatalog")
local SoundMixer = require("../src/shared/SoundMixer")

return T.describe("Tonal sound kit (G14d)", function()
	T.it("every kit sound is bound to its single uploaded id and never changes pitch", function()
		local count = 0
		for key in SoundCatalog.KIT_PEAK do
			count += 1
			local e = SoundCatalog.Sounds[key]
			T.expectTrue(e ~= nil, key)
			T.expectEqual(#e.ids, 1, key .. " keeps old library sounds")
			T.expectTrue(string.match(e.ids[1], "^rbxassetid://%d+$") ~= nil, key)
			T.expectTrue(e.tonal, key)
			T.expectEqual(e.pitchJitter, 0)
			for i = 0, 9 do
				local _, pitch = SoundCatalog.choose(key, i / 10, i / 10)
				T.expectEqual(pitch, 1)
			end
		end
		T.expectEqual(count, 22)
		T.expectEqual(SoundCatalog.Sounds["egg.crack"], nil)
	end)

	T.it("the ids match ~/oyunlar/ses-idleri.json when it is there", function()
		local home = require("@lune/process").env.HOME
		local path = tostring(home) .. "/oyunlar/ses-idleri.json"
		if not fs.isFile(path) then
			return
		end
		local serde = require("@lune/serde")
		for key, id in serde.decode("json", fs.readFile(path)) do
			T.expectEqual(SoundCatalog.Sounds[key].ids[1], "rbxassetid://" .. tostring(id), key)
		end
	end)

	T.it("no code passes a pitch to a tonal sound", function()
		for _, name in fs.readDir("src/client") do
			if string.match(name, "%.luau$") then
				local source = fs.readFile("src/client/" .. name)
				for key, opts in string.gmatch(source, 'Sfx%.play%("([^"]+)",%s*(%b{})') do
					if SoundCatalog.KIT_PEAK[key] then
						T.expectEqual(string.find(opts, "pitch", 1, true), nil, name .. " " .. key)
					end
				end
			end
		end
	end)

	T.it("levels: rarity > reward/coin > mix > equipment > UI (kit peak x volume, per category)", function()
		local sum, n = {}, {}
		for key, peak in SoundCatalog.KIT_PEAK do
			local c = SoundMixer.category(key)
			sum[c] = (sum[c] or 0) + peak * SoundCatalog.Sounds[key].volume
			n[c] = (n[c] or 0) + 1
		end
		local function avg(c: string): number
			return sum[c] / n[c]
		end
		T.expectTrue(avg("rarity") > avg("reward"), "rarity > reward")
		T.expectTrue(avg("reward") > avg("mix"), "reward > mix")
		T.expectTrue(avg("mix") > avg("equipment"), "mix > equipment")
		T.expectTrue(avg("equipment") > avg("ui"), "equipment > ui")
	end)

	T.it("the glue (reverb + EQ) is on effects and UI only, never on ambience", function()
		T.expectTrue(SoundCatalog.GLUE.groups.SFX and SoundCatalog.GLUE.groups.UI)
		T.expectEqual(SoundCatalog.GLUE.groups.Ambience, nil)
		T.expectTrue(SoundCatalog.GLUE.reverb.WetLevel < -10, "light reverb")
		T.expectTrue(SoundCatalog.GLUE.eq.HighGain < 0, "highs softened")
	end)
end)
