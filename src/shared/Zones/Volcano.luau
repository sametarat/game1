--!strict
-- Zone "Volcano": everything that makes this zone, in one file (docs/TASARIM.md, "Bölge dosyaları").
-- A new zone is a new file like this one in src/shared/Zones; nothing else needs to list it.

return {
	id = "Volcano",
	order = 1, -- position in the zone list; saved Mystery Eggs refer to it, never change it
	names = { en = "Volcano", tr = "Volkan" },
	-- Where it lies: unit direction from the plaza (north is -Z), ZONE_DISTANCE away.
	direction = { 0, -1 },
	ingredients = { "DinoEgg", "Rocket" },
	floorColor = { 110, 45, 40 },
	floorMaterial = "Basalt", -- Enum.Material name
	-- Sky and light theme while standing in the zone (Shared.ZoneSky). Orange-pink sunset, a little hazy.
	sky = {
		atmosphereColor = { 255, 170, 140 },
		atmosphereDecay = { 230, 110, 120 },
		density = 0.34,
		haze = 2,
		tint = { 255, 225, 210 },
		saturation = 0.2,
		cloudCover = 0.5,
		cloudColor = { 255, 190, 170 },
		clockTime = 17.4,
	},
	-- Natural ambience: 3D at the zone centre, at most AMBIENCE.maxVolume (Shared.SoundCatalog). bubbling, lower than the lab.
	ambience = { ids = { "rbxassetid://318794788" }, speed = 0.85, volume = 0.08 },
	-- Hidden Discovery Spots: special elements of this zone and their zone-local (s, f) candidates
	-- (Shared.SecretSpots; s = sideways, f = outwards).
	secrets = {
		{
			-- Never near the lava pool in the centre: at least 8 studs from it.
			id = "LavaCrystal",
			spots = { { -6, -20 }, { 6, -20 }, { -17, -3 }, { 17, -3 }, { -16, 10 }, { 16, 10 }, { -7, 21 }, { 7, 21 } },
		},
	},
	-- A Studio model at ReplicatedStorage.Assets.Models[model] replaces the coded centre piece.
	model = "Zone_Volcano",
}
