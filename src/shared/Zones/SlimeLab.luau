--!strict
-- Zone "SlimeLab": everything that makes this zone, in one file (docs/TASARIM.md, "Bölge dosyaları").
-- A new zone is a new file like this one in src/shared/Zones; nothing else needs to list it.

return {
	id = "SlimeLab",
	order = 4, -- position in the zone list; saved Mystery Eggs refer to it, never change it
	names = { en = "Slime Lab", tr = "Slime Laboratuvarı" },
	-- Where it lies: unit direction from the plaza (north is -Z), ZONE_DISTANCE away.
	direction = { -1, 0 },
	ingredients = { "Slime", "Squishy", "Glitter" },
	floorColor = { 105, 90, 135 },
	floorMaterial = "Slate", -- Enum.Material name
	-- Sky and light theme while standing in the zone (Shared.ZoneSky). Purple-green dusk where the stars show.
	sky = {
		atmosphereColor = { 170, 150, 215 },
		atmosphereDecay = { 110, 170, 130 },
		density = 0.32,
		haze = 1.6,
		tint = { 235, 245, 255 },
		saturation = 0.1,
		cloudCover = 0.35,
		cloudColor = { 190, 170, 230 },
		clockTime = 17.8, -- dusk, but the sun is still up so the dark floor stays readable
	},
	-- Natural ambience (Shared.SoundCatalog, docs/SES.md): a jiggly jelly mass (the lava loop
	-- belongs to the volcano only). The small-bloops layer (9112752575) waits for a layer slot.
	ambience = { ids = { "rbxassetid://9114887802" }, volume = 0.1 },
	-- Hidden Discovery Spots: special elements of this zone and their zone-local (s, f) candidates
	-- (Shared.SecretSpots; s = sideways, f = outwards).
	secrets = {
		{
			id = "SlimeCore",
			spots = { { -6, -20 }, { 6, -20 }, { -8, 6 }, { 8, 6 }, { 0, 12 }, { -24, 0 }, { 24, 0 }, { -4, -8 } },
		},
	},
	-- A Studio model at ReplicatedStorage.Assets.Models[model] replaces the coded centre piece.
	model = "Zone_SlimeLab",
}
