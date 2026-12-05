local fs = require("@lune/fs")
local T = require("./TestLib")
local Zones = require("../src/shared/Zones")
local MapLayout = require("../src/shared/MapLayout")
local ZoneSky = require("../src/shared/ZoneSky")
local SoundCatalog = require("../src/shared/SoundCatalog")
local SecretSpots = require("../src/shared/SecretSpots")
local Strings = require("../src/shared/Strings")
local Catalog = require("../src/shared/Catalog")

return T.describe("Zone files (8)", function()
	T.it("one file per zone, every file is loaded, in a fixed order", function()
		local files = 0
		for _, name in fs.readDir("src/shared/Zones") do
			if string.match(name, "%.luau$") and name ~= "init.luau" then
				files += 1
				local id = string.match(name, "^(.+)%.luau$")
				T.expectTrue(Zones.get(id :: string) ~= nil, name .. " not loaded (id must match the file name)")
			end
		end
		T.expectEqual(#Zones.list, files)
		-- Saved Mystery Eggs store the zone's position in this list: it must never change.
		local ids = {}
		for i, zone in Zones.list do
			table.insert(ids, zone.id)
			T.expectEqual(zone.order, i)
		end
		T.expectEqual(table.concat(ids, ","), "Volcano,Ocean,ToyMarket,SlimeLab")
	end)

	T.it("every zone file has everything a zone needs", function()
		for _, zone in Zones.list do
			local name = zone.id
			T.expectTrue(type(zone.names.en) == "string" and type(zone.names.tr) == "string", name .. " names")
			T.expectEqual(#zone.direction, 2)
			T.expectTrue(#zone.ingredients >= 1, name .. " ingredients")
			for _, id in zone.ingredients do
				T.expectTrue(Catalog.isShopIngredient(id), name .. ": " .. id)
			end
			T.expectEqual(#zone.floorColor, 3)
			T.expectTrue(type(zone.floorMaterial) == "string")
			for _, key in { "atmosphereColor", "atmosphereDecay", "density", "haze", "tint", "saturation" } do
				T.expectTrue(zone.sky[key] ~= nil, name .. " sky." .. key)
			end
			T.expectTrue(type(zone.ambience.ids) == "table", name .. " ambience")
			T.expectTrue(#zone.secrets >= 1, name .. " has no secret element")
			T.expectTrue(type(zone.model) == "string" and zone.model ~= "", name .. " model")
		end
	end)

	T.it("the map, skies, ambience, secrets and names all come from the zone files", function()
		for i, zone in Zones.list do
			T.expectEqual(MapLayout.Zones[i].id, zone.id)
			T.expectEqual(MapLayout.Zones[i].model, zone.model)
			T.expectEqual(ZoneSky.Themes[zone.id], zone.sky)
			local sound = SoundCatalog.Sounds["ambience." .. zone.id]
			T.expectTrue(sound ~= nil, zone.id .. " ambience entry")
			T.expectEqual(sound.ids, zone.ambience.ids)
			local musical = SoundCatalog.MUSICAL_AMBIENCE["ambience." .. zone.id]
			local own =
				math.min(zone.ambience.volume or SoundCatalog.AMBIENCE.maxVolume, SoundCatalog.AMBIENCE.maxVolume)
			T.expectEqual(sound.volume, own * (if musical then 0.5 else 1))
			T.expectEqual(SoundCatalog.LOOP_SPEED["ambience." .. zone.id], zone.ambience.speed)
			T.expectEqual(Strings.Tables.en["zone." .. zone.id], zone.names.en)
			T.expectEqual(Strings.Tables.tr["zone." .. zone.id], zone.names.tr)
			for _, secret in zone.secrets do
				local element = SecretSpots.get(secret.id) :: any
				T.expectEqual(element.zone, zone.id)
			end
		end
		T.expectEqual(MapLayout.Zones[MapLayout.MARKET_ZONE].id, "ToyMarket")
	end)

	T.it("no other file lists the zones by hand any more", function()
		for _, path in
			{
				"src/shared/MapLayout.luau",
				"src/shared/ZoneSky.luau",
				"src/shared/SoundCatalog.luau",
				"src/shared/SecretSpots.luau",
				"src/shared/Strings.luau",
			}
		do
			local source = fs.readFile(path)
			T.expectEqual(string.find(source, '"ambience.Ocean"', 1, true), nil, path)
			T.expectEqual(string.find(source, 'zone.SlimeLab"]', 1, true), nil, path)
			T.expectEqual(string.find(source, 'ingredients = { "Shark"', 1, true), nil, path)
			T.expectEqual(string.find(source, "Volcano = {", 1, true), nil, path)
		end
	end)
end)
