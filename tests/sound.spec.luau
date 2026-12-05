local fs = require("@lune/fs")
local T = require("./TestLib")
local SoundCatalog = require("../src/shared/SoundCatalog")
local Catalog = require("../src/shared/Catalog")

local function luaFiles(dir: string, out: { string }): { string }
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			luaFiles(path, out)
		elseif string.match(name, "%.luau$") then
			table.insert(out, path)
		end
	end
	return out
end

-- Keys in the first column of the table in docs/SES.md.
local function sesKeys(): { [string]: boolean }
	local keys = {}
	for line in string.gmatch(fs.readFile("docs/SES.md"), "[^\n]+") do
		-- The key cell may carry a note ("`unlock` (bölge kilidi açılır)"), and "egg.crack1/2/3"
		-- stands for three keys.
		local key = string.match(line, "^| `([^`]+)`[^|]*|")
		if key then
			local stem, first, rest = string.match(key, "^(.-)(%d)(/[%d/]+)$")
			if stem then
				keys[stem .. first] = true
				for n in string.gmatch(rest :: string, "%d") do
					keys[(stem :: string) .. n] = true
				end
			else
				keys[key] = true
			end
		end
	end
	return keys
end

return T.describe("SoundCatalog", function()
	T.it("every entry is valid", function()
		local groups = {}
		for _, g in SoundCatalog.GROUPS do
			groups[g] = true
		end
		for key, e in SoundCatalog.Sounds do
			T.expectTrue(groups[e.group], key .. " has an unknown group")
			T.expectTrue(e.volume > 0 and e.volume <= 1, key .. " volume")
			T.expectTrue(e.cooldown >= 0, key .. " cooldown")
			for _, id in e.ids do
				T.expectTrue(
					string.match(id, "^rbxassetid://%d+$") ~= nil or string.match(id, "^rbxasset://") ~= nil,
					key .. " has a bad id " .. id
				)
			end
		end
	end)

	T.it("picks a variation and a pitch within +/-5 %", function()
		local key = "ingredient.Kitten"
		local saved = SoundCatalog.Sounds[key].ids
		SoundCatalog.Sounds[key].ids = { "rbxassetid://1", "", "rbxassetid://2", "rbxassetid://3" }
		local seen = {}
		for i = 0, 99 do
			local id, pitch = SoundCatalog.choose(key, i / 100, i / 100)
			T.expectTrue(id ~= nil and id ~= "", "empty id picked")
			seen[id :: string] = true
			T.expectTrue(pitch >= 0.95 - 1e-9 and pitch <= 1.05 + 1e-9, "pitch " .. pitch)
		end
		T.expectTrue(seen["rbxassetid://1"] and seen["rbxassetid://2"] and seen["rbxassetid://3"])
		local _, low = SoundCatalog.choose(key, 0, 0)
		local _, high = SoundCatalog.choose(key, 0, 0.99999)
		T.expectTrue(low < 0.951 and high > 1.049)
		SoundCatalog.Sounds[key].ids = saved
	end)

	T.it("skips keys without an id and unknown keys", function()
		local key = "ui.boop"
		local saved = SoundCatalog.Sounds[key].ids
		SoundCatalog.Sounds[key].ids = { "" }
		T.expectEqual((SoundCatalog.choose(key, 0.5, 0.5)), nil)
		SoundCatalog.Sounds[key].ids = {}
		T.expectEqual((SoundCatalog.choose(key, 0.5, 0.5)), nil)
		T.expectTrue(table.find(SoundCatalog.missing(), key) ~= nil)
		SoundCatalog.Sounds[key].ids = saved
		T.expectEqual((SoundCatalog.choose("no.such.key", 0.5, 0.5)), nil)
	end)

	T.it("loops keep their pitch", function()
		local _, pitch = SoundCatalog.choose("ambience.Plaza", 0, 0)
		if SoundCatalog.Sounds["ambience.Plaza"].ids[1] then
			T.expectEqual(pitch, 1)
		end
		T.expectEqual(SoundCatalog.Sounds["ambience.Ocean"].pitchJitter, 0)
	end)

	T.it("cooldown stops spam of the same key only", function()
		local c = SoundCatalog.newCooldowns()
		local cd = SoundCatalog.Sounds["coin.big"].cooldown
		T.expectTrue(SoundCatalog.canPlay(c, "coin.big", 10))
		T.expectTrue(not SoundCatalog.canPlay(c, "coin.big", 10 + cd / 2))
		T.expectTrue(SoundCatalog.canPlay(c, "coin.small", 10 + cd / 2))
		T.expectTrue(SoundCatalog.canPlay(c, "coin.big", 10 + cd + 0.01))
		T.expectTrue(not SoundCatalog.canPlay(c, "no.such.key", 0))
	end)

	T.it("coin sound grows with the amount", function()
		T.expectEqual(SoundCatalog.coinKey(5), "coin.small")
		T.expectEqual(SoundCatalog.coinKey(200), "coin.big")
	end)

	T.it("sanitizes saved sliders; old per-group saves start from the new defaults", function()
		local v = SoundCatalog.sanitizeVolumes({ Ambience = 2, Effects = -1, Bogus = 1 })
		T.expectEqual(v.Ambience, 1)
		T.expectEqual(v.Effects, 0)
		T.expectEqual(v.Bogus, nil)
		local nan = SoundCatalog.sanitizeVolumes({ Ambience = 0 / 0, Effects = 0.3 })
		T.expectEqual(nan.Ambience, SoundCatalog.DEFAULT_SETTINGS.Ambience)
		local old = SoundCatalog.sanitizeVolumes({ Music = 0.2, SFX = 0.1, UI = 0.1, Ambience = 0.1 })
		T.expectEqual(old.Ambience, 0.6)
		T.expectEqual(old.Effects, 1)
		T.expectEqual(SoundCatalog.sanitizeVolumes("x").Effects, 1)
	end)

	T.it("levels: ambience quiet and >= 6 dB under the music, mix and discovery 0.4-0.5, UI 0.25", function()
		for key, e in SoundCatalog.Sounds do
			if e.group == "Ambience" then
				-- Zone beds at most maxVolume; a small 3D point source (the cauldron) a bit more.
				local cap = if e.spatial then 0.15 else SoundCatalog.AMBIENCE.maxVolume
				T.expectTrue(e.volume <= cap, key .. " too loud")
				T.expectTrue(e.volume <= SoundCatalog.MUSIC.volume / 2, key .. " not 6 dB under the music")
				T.expectTrue(e.loop, key .. " should loop")
			end
		end
		T.expectEqual(SoundCatalog.AMBIENCE.maxVolume, 0.1)
		for _, key in { "mix.drumroll", "mix.riser", "crowd.wow", "jingle.discover" } do
			local v = SoundCatalog.Sounds[key].volume
			T.expectTrue(v >= 0.4 and v <= 0.5, key .. " " .. v)
		end
		for _, key in { "ui.boop", "ui.open", "ui.close", "mix.beep" } do
			T.expectEqual(SoundCatalog.Sounds[key].volume, 0.25)
		end
		-- Background music only from the main theme versions (G16a).
		for key, e in SoundCatalog.Sounds do
			if e.group == "Music" and e.loop and key ~= "music.event" then
				T.expectTrue(string.match(key, "^music%.%a+$") ~= nil, key .. " is unexpected background music")
				T.expectEqual(e.volume, SoundCatalog.MUSIC.volume)
			end
		end
		T.expectEqual(SoundCatalog.LOOP_SPEED["ambience.Volcano"], 0.85)
		T.expectEqual(SoundCatalog.AMBIENCE.rollOffMax, 60)
		T.expectEqual(SoundCatalog.AMBIENCE.fadeSeconds, 1.5)
	end)

	T.it("three sliders: Music, Ambience, Effects (G16a)", function()
		local settings = { Music = 0.3, Ambience = 0.5, Effects = 0.8 }
		T.expectEqual(SoundCatalog.groupVolume("Ambience", settings, false), 0.5)
		T.expectEqual(SoundCatalog.groupVolume("SFX", settings, false), 0.8)
		T.expectEqual(SoundCatalog.groupVolume("UI", settings, false), 0.8)
		T.expectEqual(SoundCatalog.groupVolume("Music", settings, false), 0.3)
		T.expectEqual(table.concat(SoundCatalog.SETTINGS, ","), "Music,Ambience,Effects")
		T.expectEqual(SoundCatalog.DEFAULT_SETTINGS.Music, 0.6)
		-- Saves from before G16a get the Music default and keep their other sliders.
		local older = SoundCatalog.sanitizeVolumes({ Ambience = 0.2, Effects = 0.7 })
		T.expectEqual(older.Music, 0.6)
		T.expectEqual(older.Ambience, 0.2)
		T.expectEqual(SoundCatalog.DEFAULT_SETTINGS.Ambience, 0.6)
		T.expectEqual(SoundCatalog.DEFAULT_SETTINGS.Effects, 1)
	end)

	T.it("ducking: ambience and music drop to 40 % during the show, effects do not", function()
		local settings = { Music = 1, Ambience = 1, Effects = 1 }
		T.expectTrue(math.abs(SoundCatalog.groupVolume("Ambience", settings, true) - 0.4) < 1e-9)
		T.expectTrue(math.abs(SoundCatalog.groupVolume("Music", settings, true) - 0.4) < 1e-9)
		T.expectEqual(SoundCatalog.groupVolume("SFX", settings, true), 1)
		T.expectEqual(SoundCatalog.groupVolume("UI", settings, true), 1)
		T.expectEqual(SoundCatalog.DUCK.downSeconds, 0.4)
		T.expectEqual(SoundCatalog.DUCK.upSeconds, 1)
		-- The duck is a deadline: overlapping shows extend it, it never gets shorter.
		local untilTime = SoundCatalog.extendDuck(0, 10, 5)
		T.expectEqual(untilTime, 15)
		T.expectEqual(SoundCatalog.extendDuck(untilTime, 11, 2), 15)
		T.expectEqual(SoundCatalog.extendDuck(untilTime, 12, 6), 18)
		T.expectTrue(SoundCatalog.isDucked(15, 14.9))
		T.expectTrue(not SoundCatalog.isDucked(15, 15))
	end)

	T.it("every ingredient, rarity and zone has its sounds", function()
		for _, id in Catalog.allIngredients() do
			T.expectTrue(SoundCatalog.Sounds["ingredient." .. id] ~= nil, "no signature for " .. id)
		end
		for _, rarity in { "Common", "Rare", "Epic" } do
			T.expectTrue(SoundCatalog.Sounds["rarity." .. rarity] ~= nil)
		end
		for _, zone in { "Plaza", "Volcano", "Ocean", "SlimeLab", "ToyMarket" } do
			T.expectTrue(SoundCatalog.Sounds["ambience." .. zone] ~= nil, "no ambience for " .. zone)
		end
	end)

	T.it("only the optional keys may stay empty; fallbacks are valid ids of real keys", function()
		T.expectEqual(table.concat(SoundCatalog.missing(), ", "), "")
		for key in SoundCatalog.OPTIONAL do
			T.expectTrue(SoundCatalog.Sounds[key] ~= nil, key)
		end
		for key, id in SoundCatalog.FALLBACK do
			T.expectTrue(SoundCatalog.Sounds[key] ~= nil, key)
			T.expectTrue(string.match(id, "^rbxassetid://%d+$") ~= nil, key .. " fallback " .. id)
		end
	end)

	T.it("docs/SES.md and the catalogue list the same keys", function()
		local doc = sesKeys()
		local missing, extra = {}, {}
		for key in doc do
			if not SoundCatalog.Sounds[key] then
				table.insert(missing, key)
			end
		end
		for key in SoundCatalog.Sounds do
			if not doc[key] then
				table.insert(extra, key)
			end
		end
		T.expectEqual(table.concat(missing, ", "), "")
		T.expectEqual(table.concat(extra, ", "), "")
	end)

	T.it("every play call in the code uses a catalogue key", function()
		local bad = {}
		for _, path in luaFiles("src", {}) do
			local source = fs.readFile(path)
			for _, pattern in { 'Sfx%.play%("([^"]+)"', 'Sfx%.play, "([^"]+)"', 'Sfx%.loop%("([^"]+)"' } do
				for key in string.gmatch(source, pattern) do
					-- "ingredient." .. id style prefixes are covered by the test above.
					if string.sub(key, -1) ~= "." and not SoundCatalog.Sounds[key] then
						table.insert(bad, path .. ": " .. key)
					end
				end
			end
		end
		T.expectEqual(table.concat(bad, ", "), "")
	end)

	T.it("no sound ids outside the catalogue", function()
		local bad = {}
		for _, path in luaFiles("src", {}) do
			-- The Studio audition panel plays SoundCatalog.STUDIO candidates only (G16c).
			if not string.find(path, "SoundCatalog", 1, true) and not string.find(path, "SoundAudition", 1, true) then
				local source = fs.readFile(path)
				if string.find(source, "rbxasset://sounds", 1, true) or string.find(source, 'SoundId = "', 1, true) then
					table.insert(bad, path)
				end
			end
		end
		T.expectEqual(table.concat(bad, ", "), "")
	end)
	T.it("egg.land uses 17208204604; the broken 132948338000932 is gone everywhere", function()
		T.expectEqual(SoundCatalog.Sounds["egg.land"].ids[1], "rbxassetid://17208204604")
		local function scan(dir: string)
			for _, name in fs.readDir(dir) do
				local path = dir .. "/" .. name
				if fs.isDir(path) then
					scan(path)
				elseif string.match(name, "%.luau$") then
					T.expectEqual(string.find(fs.readFile(path), "132948338000932", 1, true), nil, path)
				end
			end
		end
		scan("src")
	end)
end)
