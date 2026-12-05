--!strict
-- Zone "Ocean": everything that makes this zone, in one file (docs/TASARIM.md, "Bölge dosyaları").
-- A new zone is a new file like this one in src/shared/Zones; nothing else needs to list it.

return {
	id = "Ocean",
	order = 2, -- position in the zone list; saved Mystery Eggs refer to it, never change it
	names = { en = "Ocean & Rainbow", tr = "Okyanus ve Gökkuşağı" },
	-- Where it lies: unit direction from the plaza (north is -Z), ZONE_DISTANCE away.
	direction = { 1, 0 },
	ingredients = { "Shark", "Rainbow" },
	floorColor = { 205, 190, 145 },
	floorMaterial = "Sand", -- Enum.Material name
	-- Sky and light theme while standing in the zone (Shared.ZoneSky). Clear bright blue with white puffy clouds.
	sky = {
		atmosphereColor = { 190, 225, 255 },
		atmosphereDecay = { 110, 170, 240 },
		density = 0.22,
		haze = 0.6,
		tint = { 245, 252, 255 },
		saturation = 0.2,
		cloudCover = 0.6,
		cloudColor = { 255, 255, 255 },
		clockTime = 13,
	},
	-- Natural ambience: 3D at the zone centre, at most AMBIENCE.maxVolume (Shared.SoundCatalog). waves.
	ambience = { ids = { "rbxassetid://137826155053556" }, volume = 0.08 },
	-- Hidden Discovery Spots: special elements of this zone and their zone-local (s, f) candidates
	-- (Shared.SecretSpots; s = sideways, f = outwards).
	secrets = {
		{
			-- The sandy front and the far sides, by the water.
			id = "Pearl",
			spots = { { -6, -20 }, { 6, -20 }, { -4, -8 }, { 4, -8 }, { -24, 0 }, { 24, 0 }, { -17, -3 } },
		},
		{
			-- The back half, under the rainbow arch.
			id = "RainbowDust",
			spots = { { -8, 6 }, { 8, 6 }, { 0, 12 }, { -16, 10 }, { 16, 10 }, { -7, 21 }, { 7, 21 } },
		},
	},
	-- A Studio model at ReplicatedStorage.Assets.Models[model] replaces the coded centre piece.
	model = "Zone_Ocean",
}
