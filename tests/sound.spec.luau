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
		local key = string.match(line, "^| `([^`]+)` |")
		if key then
			keys[key] = true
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
		T.expectEqual(SoundCatalog.Sounds["music.plaza"].pitchJitter, 0)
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

	T.it("sanitizes saved volumes", function()
		local v = SoundCatalog.sanitizeVolumes({ Music = 2, SFX = -1, UI = 0 / 0, Bogus = 1 })
		T.expectEqual(v.Music, 1)
		T.expectEqual(v.SFX, 0)
		T.expectEqual(v.UI, SoundCatalog.DEFAULT_VOLUMES.UI)
		T.expectEqual(v.Ambience, SoundCatalog.DEFAULT_VOLUMES.Ambience)
		T.expectEqual(v.Bogus, nil)
		T.expectEqual(SoundCatalog.sanitizeVolumes("x").Music, SoundCatalog.DEFAULT_VOLUMES.Music)
	end)

	T.it("every ingredient, rarity and zone has its sounds", function()
		for _, id in Catalog.Ingredients do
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
			if not string.find(path, "SoundCatalog", 1, true) then
				local source = fs.readFile(path)
				if string.find(source, "rbxasset://sounds", 1, true) or string.find(source, 'SoundId = "', 1, true) then
					table.insert(bad, path)
				end
			end
		end
		T.expectEqual(table.concat(bad, ", "), "")
	end)
end)
