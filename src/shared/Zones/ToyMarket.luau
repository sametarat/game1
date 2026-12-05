--!strict
-- Zone "ToyMarket": everything that makes this zone, in one file (docs/TASARIM.md, "Bölge dosyaları").
-- A new zone is a new file like this one in src/shared/Zones; nothing else needs to list it.

return {
	id = "ToyMarket",
	order = 3, -- position in the zone list; saved Mystery Eggs refer to it, never change it
	names = { en = "Toy Market", tr = "Oyuncak Pazarı" },
	-- Where it lies: unit direction from the plaza (north is -Z), ZONE_DISTANCE away.
	direction = { 0, 1 },
	ingredients = { "Plushie", "BubbleTea", "Kitten" },
	floorColor = { 222, 150, 150 },
	floorMaterial = "Pavement", -- Enum.Material name
	market = true, -- the shop stands here (its back half belongs to the shop)
	-- Sky and light theme while standing in the zone (Shared.ZoneSky). Cotton-candy pink and peach pastel.
	sky = {
		atmosphereColor = { 255, 205, 220 },
		atmosphereDecay = { 255, 180, 170 },
		density = 0.27,
		haze = 1.4,
		tint = { 255, 245, 245 },
		saturation = 0.18,
		cloudCover = 0.55,
		cloudColor = { 255, 230, 240 },
		clockTime = 15.5,
	},
	-- Natural ambience (Shared.SoundCatalog, docs/SES.md): distant children playing, very quiet.
	ambience = { ids = { "rbxassetid://9116180838" }, volume = 0.05 },
	-- Hidden Discovery Spots: special elements of this zone and their zone-local (s, f) candidates
	-- (Shared.SecretSpots; s = sideways, f = outwards).
	secrets = {
		{
			-- On top of the Cloud Steps behind the shop (MapLayout.CLOUD_STEPS).
			id = "CloudPuff",
			onCloudSteps = true,
		},
	},
	-- A Studio model at ReplicatedStorage.Assets.Models[model] replaces the coded centre piece.
	model = "Zone_ToyMarket",
}
