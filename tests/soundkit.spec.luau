local T = require("./TestLib")
local fs = require("@lune/fs")
local SoundCatalog = require("../src/shared/SoundCatalog")

-- G16c replaced the synthetic tonal kit (G14d) with studio library recordings.
return T.describe("Studio recordings (G16c)", function()
	T.it("all 24 keys play their 1st candidate; only clicks, pops and cracks get +/-4 % pitch", function()
		local count = 0
		for key, studio in SoundCatalog.STUDIO do
			count += 1
			local e = SoundCatalog.Sounds[key]
			T.expectTrue(e ~= nil, key)
			T.expectEqual(#e.ids, 1, key)
			T.expectEqual(e.ids[1], "rbxassetid://" .. tostring(studio.ids[1]))
			T.expectTrue(#studio.ids >= 2, key .. " has candidates to choose from")
			for _, id in studio.ids do
				T.expectTrue(math.floor(id) == id and id > 1e6, key .. " id " .. tostring(id))
			end
			local jitter = studio.jitter == true
			local head = string.match(key, "^[^%.]+") :: string
			T.expectEqual(
				jitter,
				key == "ui.click" or key == "ui.pop" or head == "egg" and string.find(key, "crack") ~= nil
			)
			T.expectEqual(e.tonal, not jitter)
			T.expectEqual(e.pitchJitter, if jitter then 0.04 else 0)
			for i = 0, 9 do
				local _, pitch = SoundCatalog.choose(key, i / 10, i / 10)
				T.expectTrue(math.abs(pitch - 1) <= e.pitchJitter + 1e-9, key)
			end
		end
		T.expectEqual(count, 24)
		T.expectEqual(SoundCatalog.KIT_PEAK, nil)
	end)

	T.it("long recordings are cut to their region and fade out in 80 ms", function()
		T.expectEqual(SoundCatalog.region("rarity.Rare"), 2.5)
		T.expectEqual(SoundCatalog.region("ui.open"), 0.6)
		T.expectEqual(SoundCatalog.region("ui.click"), nil)
		T.expectEqual(SoundCatalog.FADE_OUT, 0.08)
	end)

	T.it("the warning when coins run short is the soft ui.boop", function()
		local source = fs.readFile("src/client/init.client.luau") .. fs.readFile("src/client/Hud.luau")
		T.expectTrue(string.find(source, '"ui.boop"', 1, true) ~= nil)
		local boop = SoundCatalog.STUDIO["ui.boop"]
		T.expectTrue(boop.jitter == nil and boop.region == nil)
	end)

	T.it("ses-idleri.json binds only the music now (the kit ids are archived)", function()
		local home = require("@lune/process").env.HOME
		local path = tostring(home) .. "/oyunlar/ses-idleri.json"
		if not fs.isFile(path) then
			return
		end
		local serde = require("@lune/serde")
		for key, id in serde.decode("json", fs.readFile(path)) do
			if string.match(key, "^music%.") then
				T.expectEqual(SoundCatalog.Sounds[key].ids[1], "rbxassetid://" .. tostring(id), key)
			end
		end
	end)

	T.it("no code passes a pitch to a fixed-pitch sound", function()
		for _, name in fs.readDir("src/client") do
			if string.match(name, "%.luau$") then
				local source = fs.readFile("src/client/" .. name)
				for key, opts in string.gmatch(source, 'Sfx%.play%("([^"]+)",%s*(%b{})') do
					local e = SoundCatalog.Sounds[key]
					if e and e.tonal then
						T.expectEqual(string.find(opts, "pitch", 1, true), nil, name .. " " .. key)
					end
				end
			end
		end
	end)

	T.it("the glue (reverb + EQ) is on effects and UI only, reverb -20 dB for real recordings", function()
		T.expectTrue(SoundCatalog.GLUE.groups.SFX and SoundCatalog.GLUE.groups.UI)
		T.expectEqual(SoundCatalog.GLUE.groups.Ambience, nil)
		T.expectEqual(SoundCatalog.GLUE.reverb.WetLevel, -20)
		T.expectTrue(SoundCatalog.GLUE.eq.HighGain < 0, "highs softened")
	end)
end)
