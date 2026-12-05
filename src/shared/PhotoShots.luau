--!strict
-- The photo studio's shot list (G17b): store images taken from the game's own models and light.
-- Pure data, tested with Lune; Client.PhotoStudio (Studio only) builds the scene and walks the
-- list with F9. Positions are offsets from the studio origin, or world points for covers.

local Products = if script then require(script.Parent.Products) else require("./Products")

local PhotoShots = {}

-- Under the island, far from the play area; the studio exists only on the tester's client.
PhotoShots.ORIGIN = { 0, -300, 0 }
PhotoShots.ICON = { 512, 512 }
PhotoShots.COVER = { 1920, 1080 }

export type Shot = {
	id: string, -- file name for assets/magaza/ham/ ("urun_GalaxyHat")
	kind: "product" | "icon" | "cover",
	size: { number },
	world: boolean, -- camera in the real map (covers) instead of the studio
	camera: { number }, -- position (offset from ORIGIN, or world)
	lookAt: { number },
	wearing: { [string]: string }?, -- slot -> item id on the studio avatar
	prop: string?, -- "pack" (ingredients), "cauldron" (quick brew), "burst" (icon)
	glow: { number }?, -- background glow colour (the product's colour)
	pose: string?, -- "cheer" | "wave" | "point"
}

local function product(key: string): Shot
	local item = Products.get(key)
	local shot: Shot = {
		id = "urun_" .. key,
		kind = "product",
		size = PhotoShots.ICON,
		world = false,
		camera = { 5.5, 4.6, -7 },
		lookAt = { 0, 3, 0 },
		pose = "cheer",
	}
	if item then
		shot.wearing = { [item.slot] = item.id }
		shot.glow = item.look.colors[1]
		if item.slot == "Hat" then
			-- Close on the head, 3/4.
			shot.camera = { 3, 5.6, -4 }
			shot.lookAt = { 0, 4.6, 0 }
		end
	elseif string.match(key, "Set$") then
		local set = string.match(key, "^(%a+)Set$") :: string
		local wearing = {}
		for _, piece in Products.setItems(set) do
			wearing[piece.slot] = piece.id
		end
		shot.wearing = wearing
		shot.glow = Products.setItems(set)[1].look.colors[2]
	elseif key == Products.INGREDIENT_PACK.id then
		shot.prop = "pack"
		shot.pose = nil
		shot.camera = { 0, 4, -8 }
		shot.lookAt = { 0, 1.5, 0 }
		shot.glow = { 255, 200, 61 }
	elseif key == Products.QUICK_BREW.id then
		shot.prop = "cauldron"
		shot.glow = { 76, 255, 138 }
	end
	return shot
end

-- Every shot, in F9 order: products, the game icon, three covers.
function PhotoShots.list(): { Shot }
	local list = {}
	for _, key in Products.activeRobuxKeys() do
		table.insert(list, product(key))
	end
	table.insert(list, {
		id = "oyun_ikonu",
		kind = "icon",
		size = PhotoShots.ICON,
		world = false,
		camera = { 0, 5, -10 },
		lookAt = { 0, 3.5, 0 },
		prop = "burst",
		glow = { 155, 92, 255 },
		pose = "cheer",
	})
	-- Covers in the real map: the cauldron mix, the billboard with the book, the winter plaza
	-- (turn Winter Mix on with the ForceEvent attribute first).
	table.insert(list, {
		id = "kapak_1_mix",
		kind = "cover",
		size = PhotoShots.COVER,
		world = true,
		camera = { 16, 9, 22 },
		lookAt = { 0, 4, 0 },
	})
	table.insert(list, {
		id = "kapak_2_defter",
		kind = "cover",
		size = PhotoShots.COVER,
		world = true,
		camera = { 10, 14, -4 },
		lookAt = { 0, 18, -32 },
	})
	table.insert(list, {
		id = "kapak_3_kis",
		kind = "cover",
		size = PhotoShots.COVER,
		world = true,
		camera = { 40, 32, 70 },
		lookAt = { 0, 10, -5 },
	})
	return list
end

-- The corner label ("urun_GalaxyHat 1/12").
function PhotoShots.label(index: number, total: number, shot: Shot): string
	return string.format("%s %d/%d", shot.id, index, total)
end

return PhotoShots
