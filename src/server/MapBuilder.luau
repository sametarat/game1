--!strict
-- Builds the "Wizard Meadow" floating island in code (docs/GORSEL.md, layout in Shared.MapLayout).
-- Simple but colourful Parts for now. Wherever a Studio model exists in
-- ReplicatedStorage.Assets.Models[ID], it is placed at the same spot instead of the Parts.
-- Part count is kept low for mobile (about 170 static parts).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local CosmeticLooks = require(ReplicatedStorage.Shared.CosmeticLooks)
local MapLayout = require(ReplicatedStorage.Shared.MapLayout)
local ZoneGates = require(ReplicatedStorage.Shared.ZoneGates)
local Shapes3D = require(ReplicatedStorage.Shared.Shapes3D)
local Models = require(ReplicatedStorage.Shared.Models)
local PartRules = require(ReplicatedStorage.Shared.PartRules)
local Products = require(ReplicatedStorage.Shared.Products)

local MapBuilder = {}

export type BuiltMap = {
	root: Instance,
	cauldronBody: Part,
	cauldronPosition: Vector3,
	shopPosition: Vector3,
	spawnFolder: Folder,
	billboardScreen: Part,
	computer: Part,
}

local CAULDRON_HEIGHT = 6
local CAULDRON_DIAMETER = 12
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- cylinders lie along X; this stands them up

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	local round = props.Shape == Enum.PartType.Ball
	for key, value in props do
		if not (round and (key == "Shape" or key == "Size")) then
			(p :: any)[key] = value
		end
	end
	if round then
		-- Balls with an uneven size become stretched spheres (a Ball is always a sphere).
		Shapes3D.makeRound(p, props.Size or Vector3.one)
	end
	p.Parent = parent
	return p
end

-- Flat disc lying on the ground with its top at `topY`.
local function disc(
	parent: Instance,
	name: string,
	x: number,
	z: number,
	radius: number,
	thickness: number,
	topY: number,
	color: Color3,
	material: Enum.Material
): Part
	return part(parent, {
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(thickness, radius * 2, radius * 2),
		CFrame = CFrame.new(x, topY - thickness / 2, z) * UPRIGHT,
		Color = color,
		Material = material,
	})
end

-- textKey is a Shared.Strings key; each client fills in the text in its own language.
local function billboard(
	parent: Instance,
	textKey: string,
	size: UDim2,
	offsetY: number,
	maxDistance: number
): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = maxDistance
	gui.LightInfluence = 0
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = ""
	label:SetAttribute("TextKey", textKey)
	label.Parent = gui
	return label
end

-- Places model `id` if it exists, otherwise runs `fallback` to build simple parts.
local function placeOr(
	id: string,
	parent: Instance,
	cframe: CFrame,
	maxSize: number,
	collide: boolean,
	fallback: () -> ()
)
	if not Models.place(id, cframe, maxSize, parent, collide) then
		fallback()
	end
end

local function lantern(parent: Instance, x: number, z: number)
	placeOr("Lantern", parent, CFrame.new(x, 0, z), 7, false, function()
		part(parent, {
			Name = "LanternPole",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(6, 0.5, 0.5),
			CFrame = CFrame.new(x, 3, z) * UPRIGHT,
			Color = Color3.fromRGB(60, 50, 70),
		})
		local head = part(parent, {
			Name = "LanternHead",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.6, 1.6, 1.6),
			Position = Vector3.new(x, 6.6, z),
			Color = Color3.fromRGB(240, 190, 110),
			Material = Enum.Material.Neon, -- small accent only
			CanCollide = false,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 200, 120)
		light.Range = 12
		light.Brightness = 1.2
		light.Parent = head
	end)
end

local function mushroomLamp(parent: Instance, x: number, z: number)
	placeOr("MushroomLamp", parent, CFrame.new(x, 0, z), 5, false, function()
		part(parent, {
			Name = "MushroomStem",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3, 0.9, 0.9),
			CFrame = CFrame.new(x, 1.5, z) * UPRIGHT,
			Color = Color3.fromRGB(240, 230, 210),
		})
		local cap = part(parent, {
			Name = "MushroomCap",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(3, 1.6, 3),
			Position = Vector3.new(x, 3.2, z),
			Color = Color3.fromRGB(140, 85, 225),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(170, 110, 255)
		light.Range = 10
		light.Brightness = 1
		light.Parent = cap
	end)
end

local function tree(parent: Instance, x: number, z: number)
	placeOr("Tree", parent, CFrame.new(x, 0, z), 14, true, function()
		part(parent, {
			Name = "TreeTrunk",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(6, 1.6, 1.6),
			CFrame = CFrame.new(x, 3, z) * UPRIGHT,
			Color = Color3.fromRGB(120, 80, 50),
			Material = Enum.Material.Wood,
		})
		part(parent, {
			Name = "TreeTop",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(8, 8, 8),
			Position = Vector3.new(x, 9, z),
			Color = Color3.fromRGB(110, 200, 90),
			Material = Enum.Material.Grass,
		})
	end)
end

local function rock(parent: Instance, x: number, z: number, angle: number)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, angle, 0)
	placeOr("Rock", parent, base, 5, true, function()
		part(parent, {
			Name = "Rock",
			Size = Vector3.new(4.5, 3, 4),
			CFrame = base * CFrame.new(0, 1.2, 0) * CFrame.Angles(0.2, 0, 0.15),
			Color = Color3.fromRGB(150, 140, 160),
			Material = Enum.Material.Slate,
		})
	end)
end

-- A decoration piece that makes each zone recognisable.
local function zoneDecor(parent: Instance, zoneId: string, x: number, z: number, angle: number)
	local base = CFrame.new(x, MapLayout.ZONE_FLOOR_TOP, z) * CFrame.Angles(0, angle, 0)
	if zoneId == "Volcano" then
		placeOr("LavaRock", parent, base, 6, true, function()
			part(parent, {
				Name = "LavaRock",
				Size = Vector3.new(5, 4, 4),
				CFrame = base * CFrame.new(0, 2, 0) * CFrame.Angles(0.3, 0, 0.2),
				Color = Color3.fromRGB(150, 50, 40),
				Material = Enum.Material.Rock,
			})
		end)
	elseif zoneId == "Ocean" then
		placeOr("Coral", parent, base, 7, true, function()
			for i, tilt in { -0.35, 0.1, 0.45 } do
				part(parent, {
					Name = "Coral",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(3 + i * 1.2, 1, 1),
					CFrame = base * CFrame.Angles(tilt, 0, 0) * CFrame.new(0, 1.5 + i * 0.6, 0) * UPRIGHT,
					Color = Color3.fromRGB(240, 110 + i * 20, 140),
				})
			end
		end)
	elseif zoneId == "ToyMarket" then
		placeOr("ToyBlocks", parent, base, 5, true, function()
			local colors = { { 240, 90, 90 }, { 90, 170, 240 }, { 250, 200, 70 } }
			for i, c in colors do
				part(parent, {
					Name = "ToyBlock",
					Size = Vector3.new(2.4, 2.4, 2.4),
					CFrame = base
						* CFrame.new((i - 2) * 1.3, 1.2 + (if i == 2 then 2.4 else 0), 0)
						* CFrame.Angles(0, i * 0.3, 0),
					Color = rgb(c),
				})
			end
		end)
	elseif zoneId == "SlimeLab" then
		placeOr("SlimeVat", parent, base, 7, true, function()
			part(parent, {
				Name = "SlimeVat",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(5, 3.4, 3.4),
				CFrame = base * CFrame.new(0, 2.5, 0) * UPRIGHT,
				Color = Color3.fromRGB(120, 220, 100),
				Material = Enum.Material.Glass,
				Transparency = 0.25,
			})
			part(parent, {
				Name = "SlimeVatLid",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.6, 3.8, 3.8),
				CFrame = base * CFrame.new(0, 5.2, 0) * UPRIGHT,
				Color = Color3.fromRGB(90, 80, 110),
				Material = Enum.Material.Metal,
			})
		end)
	else
		-- A zone without its own coded pieces (a new zone file): a simple glowing marker stone
		-- until its Studio model arrives.
		part(parent, {
			Name = "ZoneStone",
			Size = Vector3.new(3, 4, 3),
			CFrame = base * CFrame.new(0, 2, 0) * CFrame.Angles(0, math.rad(45), 0),
			Color = Color3.fromRGB(200, 190, 240),
			Material = Enum.Material.Rock,
		})
	end
end

-- The centre piece of a zone, recognisable from far away. The zone file's Studio model
-- (ReplicatedStorage.Assets.Models[zone.model]) replaces the coded one when it exists.
local function zoneCentre(parent: Instance, zoneId: string, x: number, z: number)
	for _, zone in MapLayout.Zones do
		if zone.id == zoneId then
			local at = CFrame.new(x, MapLayout.ZONE_FLOOR_TOP, z)
			-- Capped so a square model's corners never cross a zone lock wall (Shared.ZoneGates).
			local size = math.min(MapLayout.ZONE_RADIUS * 2, ZoneGates.maxCentreModel())
			if Models.place(zone.model, at, size, parent, true) then
				return
			end
		end
	end
	if zoneId == "Volcano" then
		local pool =
			disc(parent, "LavaPool", x, z, 4, 0.3, 0.35, Color3.fromRGB(230, 100, 30), Enum.Material.SmoothPlastic)
		pool.CanCollide = false
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 130, 40)
		light.Range = 16
		light.Brightness = 1.5
		light.Parent = pool
		local sparks = Instance.new("Sparkles")
		sparks.SparkleColor = Color3.fromRGB(255, 160, 60)
		sparks.Parent = pool
	else
		zoneDecor(parent, zoneId, x, z, 0)
	end
end

-- Places every decoration from MapLayout.getDecor() (torches belong to the plaza).
local function buildDecor(root: Instance)
	local zoneIds = {}
	for _, zone in MapLayout.Zones do
		zoneIds[zone.id .. "Centre"] = zone.id
		zoneIds[zone.id .. "Decor"] = zone.id
	end
	for i, d in MapLayout.getDecor() do
		local angle = i * 1.7
		if d.name == "Lantern" then
			lantern(root, d.x, d.z)
		elseif d.name == "MushroomLamp" then
			mushroomLamp(root, d.x, d.z)
		elseif d.name == "Tree" then
			tree(root, d.x, d.z)
		elseif d.name == "Rock" then
			rock(root, d.x, d.z, angle)
		elseif string.sub(d.name, -6) == "Centre" then
			zoneCentre(root, zoneIds[d.name], d.x, d.z)
		elseif zoneIds[d.name] then
			zoneDecor(root, zoneIds[d.name], d.x, d.z, angle)
		end
	end
end

-- Low railing along the island edge so nobody walks off by accident.
local function buildFence(root: Instance)
	local segments = 40
	local r = MapLayout.FENCE_RADIUS
	local length = 2 * math.pi * r / segments
	for i = 1, segments do
		local a = (i - 0.5) / segments * 2 * math.pi
		local position = Vector3.new(math.cos(a) * r, 1.25, math.sin(a) * r)
		part(root, {
			Name = "Fence",
			Size = Vector3.new(length + 0.3, 2.5, 0.6),
			CFrame = CFrame.lookAt(position, Vector3.new(0, 1.25, 0)),
			Color = Color3.fromRGB(150, 105, 75),
			Material = Enum.Material.Wood,
		})
	end
	-- Invisible guard above the low fence: a jump (7.2 studs) must not carry anyone off the island.
	-- One guard per two fence segments (a straight chord just inside the fence) halves the parts.
	local guards = segments / 2
	local chord = 2 * r * math.sin(math.pi / guards)
	for i = 1, guards do
		local a = (i - 0.5) / guards * 2 * math.pi
		local inner = r * math.cos(math.pi / guards) -- the chord's middle lies a bit inside the circle
		local position = Vector3.new(math.cos(a) * inner, 8.5, math.sin(a) * inner)
		part(root, {
			Name = "FenceGuard",
			Size = Vector3.new(chord + 0.6, 12, 0.6),
			CFrame = CFrame.lookAt(position, Vector3.new(0, 8.5, 0)),
			Transparency = 1,
			CastShadow = false,
		})
	end
end

local function buildIsland(root: Instance)
	local grass = Color3.fromRGB(123, 214, 107)
	disc(root, "IslandTop", 0, 0, MapLayout.ISLAND_RADIUS, 10, 0, grass, Enum.Material.Grass)
	placeOr("FloatingIslandRock", root, CFrame.new(0, -70, 0), 220, false, function()
		disc(
			root,
			"IslandRock1",
			0,
			0,
			MapLayout.ISLAND_RADIUS - 18,
			18,
			-10,
			Color3.fromRGB(140, 115, 150),
			Enum.Material.Rock
		)
		disc(
			root,
			"IslandRock2",
			0,
			0,
			MapLayout.ISLAND_RADIUS - 60,
			24,
			-28,
			Color3.fromRGB(120, 95, 135),
			Enum.Material.Rock
		)
	end)
	-- Waterfalls pouring off the edge.
	for _, angle in MapLayout.WATERFALL_ANGLES do
		local r = MapLayout.ISLAND_RADIUS + 0.6
		local x, z = math.cos(angle) * r, math.sin(angle) * r
		part(root, {
			Name = "Waterfall",
			Size = Vector3.new(10, 50, 1),
			CFrame = CFrame.lookAt(Vector3.new(x, -25, z), Vector3.new(0, -25, 0)),
			Color = Color3.fromRGB(120, 185, 235),
			Material = Enum.Material.Glass,
			Transparency = 0.3,
			CanCollide = false,
		})
	end
	-- Small floating islets far away give a sense of scale without adding walking distance.
	for _, islet in MapLayout.ISLETS do
		local x, y, z, radius = islet[1], islet[2], islet[3], islet[4]
		local top = disc(root, "Islet", x, z, radius, 3, y, Color3.fromRGB(123, 214, 107), Enum.Material.Grass)
		top.CanCollide = false
		part(root, {
			Name = "IsletRock",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(radius * 1.6, radius * 1.4, radius * 1.6),
			Position = Vector3.new(x, y - 3 - radius * 0.5, z),
			Color = Color3.fromRGB(140, 115, 150),
			Material = Enum.Material.Rock,
			CanCollide = false,
			CastShadow = false,
		})
	end
	-- Clouds around the island (static; cheap).
	for _, cloud in MapLayout.CLOUDS do
		local r = MapLayout.ISLAND_RADIUS + 70
		part(root, {
			Name = "Cloud",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(34, 12, 24),
			Position = Vector3.new(math.cos(cloud[1]) * r, cloud[2], math.sin(cloud[1]) * r),
			Color = Color3.fromRGB(232, 230, 242),
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.15,
			CanCollide = false,
			CastShadow = false,
		})
	end
	buildFence(root)
end

local function buildPlaza(root: Instance): (Part, Vector3)
	local stone = Color3.fromRGB(205, 190, 165)
	local top = MapLayout.PLAZA_HEIGHT
	disc(root, "Plaza", 0, 0, MapLayout.PLAZA_RADIUS, top + 1, top, stone, Enum.Material.Slate)

	-- Glowing purple runes in a ring.
	for i = 1, 8 do
		local angle = i / 8 * 2 * math.pi
		local rune = CFrame.new(math.cos(angle) * 15, top, math.sin(angle) * 15)
		placeOr("RuneStone", root, rune, 3, false, function()
			local r = disc(
				root,
				"Rune",
				rune.X,
				rune.Z,
				1.4,
				0.1,
				top + 0.05,
				Color3.fromRGB(155, 92, 255),
				-- Bright purple, not Neon: 8 floor discs would break the Neon budget (G8, <= 20).
				Enum.Material.SmoothPlastic
			)
			r.CanCollide = false
		end)
	end

	-- Torches on the diagonals (positions from the layout).
	for _, d in MapLayout.getDecor() do
		if d.name ~= "Torch" then
			continue
		end
		local x, z = d.x, d.z
		part(root, {
			Name = "TorchPost",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(5, 0.8, 0.8),
			CFrame = CFrame.new(x, top + 2.5, z) * UPRIGHT,
			Color = Color3.fromRGB(90, 70, 60),
			Material = Enum.Material.Wood,
		})
		local head = part(root, {
			Name = "TorchHead",
			Size = Vector3.new(1.2, 0.8, 1.2),
			Position = Vector3.new(x, top + 5.3, z),
			Color = Color3.fromRGB(60, 50, 50),
			CanCollide = false,
		})
		local fire = Instance.new("Fire")
		fire.Size = 3
		fire.Heat = 6
		fire.Parent = head
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 170, 90)
		light.Range = 12
		light.Brightness = 1.2
		light.Parent = head
	end

	-- The cauldron: the star of the scene. Body + glowing liquid; bubbles and light are client-side.
	local position = Vector3.new(0, top + CAULDRON_HEIGHT / 2, 0)
	local body = part(root, {
		Name = "Cauldron",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(CAULDRON_HEIGHT, CAULDRON_DIAMETER, CAULDRON_DIAMETER),
		CFrame = CFrame.new(position) * UPRIGHT,
		Color = Color3.fromRGB(40, 40, 52),
		Material = Enum.Material.Metal,
	})
	body:SetAttribute("Active", false)
	part(root, {
		Name = "CauldronLiquid",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, CAULDRON_DIAMETER - 1.5, CAULDRON_DIAMETER - 1.5),
		CFrame = CFrame.new(position + Vector3.new(0, CAULDRON_HEIGHT / 2, 0)) * UPRIGHT,
		Color = Color3.fromRGB(80, 210, 100),
		Material = Enum.Material.Glass,
		CanCollide = false,
	})
	-- The Mega Mixer model (G18q) replaces the iron body, else a Cauldron Studio model does.
	-- The body stays as the invisible hitbox ("Cauldron", what scripts look up) and the liquid
	-- as the invisible anchor for the client effects, moved to the top of the model. Placed
	-- models get their own names: a Model called "Cauldron" next to the Part broke clients.
	local liquid = root:FindFirstChild("CauldronLiquid") :: BasePart
	local look = if Models.get("MegaMixer")
		then Models.place("MegaMixer", CFrame.new(position.X, top, position.Z), MapLayout.MIXER_HEIGHT, root, false)
		else Models.place("Cauldron", CFrame.new(position.X, top, position.Z), CAULDRON_DIAMETER + 2, root, true)
	if look then
		look.Name = if look.Name == "Cauldron" then "CauldronModel" else "MegaMixerModel"
		body.Transparency = 1
		if look.Name == "MegaMixerModel" then
			local box, size = look:GetBoundingBox()
			liquid.Transparency = 1
			liquid.CFrame = CFrame.new(box.Position.X, box.Position.Y + size.Y / 2 + 0.2, box.Position.Z) * UPRIGHT
		end
	end
	-- Low enough not to cover the giant billboard behind it (seen from the spawn).
	local sign = billboard(body, "world.cauldron", UDim2.fromScale(10, 2.4), 3.6, 300)
	sign.TextColor3 = Color3.fromRGB(150, 255, 150)
	return body, position
end

local function buildZonesAndPaths(root: Instance)
	for zoneIndex, zone in MapLayout.Zones do
		local cx, cz = MapLayout.getZoneCenter(zoneIndex)
		disc(
			root,
			zone.id .. "Floor",
			cx,
			cz,
			MapLayout.ZONE_RADIUS,
			0.4,
			MapLayout.ZONE_FLOOR_TOP,
			rgb(zone.floorColor),
			(Enum.Material :: any)[zone.floorMaterial]
		)
		local sign = part(root, {
			Name = zone.id .. "Sign",
			Size = Vector3.new(0.5, 0.5, 0.5),
			Position = Vector3.new(cx, 12, cz),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
		})
		billboard(sign, "zone." .. zone.id, UDim2.fromScale(18, 3), 0, 300)

		-- Stone path from the plaza to the zone, with a lantern on each side.
		local dx, dz = zone.direction[1], zone.direction[2]
		local from, to = MapLayout.getPath(zoneIndex)
		local mid = (from + to) / 2
		part(root, {
			Name = zone.id .. "Path",
			Size = Vector3.new(MapLayout.PATH_WIDTH, 0.3, to - from + 2),
			CFrame = CFrame.lookAt(Vector3.new(dx * mid, 0.15, dz * mid), Vector3.new(dx * to, 0.15, dz * to)),
			Color = Color3.fromRGB(196, 180, 155),
			Material = Enum.Material.Cobblestone,
		})
	end
end

-- Ingredient Market (G10d): a small wizard shop in the Toy Market with its door facing the plaza,
-- display tables with every ingredient and a price tag left and right of the door, a counter
-- with a shopkeeper inside. The counter is the "Shop" part the prompt and the server distance
-- check use. A "ShopStall" Studio model replaces the building (counter and displays stay).
-- About 110 parts including the ten display models and the shopkeeper rig.
local SHOP_STONE = Color3.fromRGB(205, 190, 170)
local SHOP_WOOD = Color3.fromRGB(150, 105, 75)
local SHOP_ROOF = Color3.fromRGB(140, 85, 225)

local function buildShopBuilding(root: Instance, base: CFrame)
	local w, d = MapLayout.SHOP_SIZE[1], MapLayout.SHOP_SIZE[2]
	local wallH = 8
	local door = MapLayout.SHOP_DOOR_WIDTH
	local function wall(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material)
		part(root, {
			Name = name,
			Size = size,
			CFrame = base * CFrame.new(offset),
			Color = color,
			Material = material,
		})
	end
	wall("ShopFloor", Vector3.new(w, 0.4, d), Vector3.new(0, 0.2, 0), SHOP_WOOD, Enum.Material.WoodPlanks)
	wall(
		"ShopWallBack",
		Vector3.new(w, wallH, 1),
		Vector3.new(0, wallH / 2, d / 2 - 0.5),
		SHOP_STONE,
		Enum.Material.Slate
	)
	for _, side in { -1, 1 } do
		wall(
			"ShopWallSide",
			Vector3.new(1, wallH, d),
			Vector3.new(side * (w / 2 - 0.5), wallH / 2, 0),
			SHOP_STONE,
			Enum.Material.Slate
		)
		-- Front wall left/right of the door, each with a big shop window.
		local sideWidth = (w - door) / 2
		local cx = side * (door / 2 + sideWidth / 2)
		wall(
			"ShopWallFront",
			Vector3.new(sideWidth, wallH, 1),
			Vector3.new(cx, wallH / 2, -d / 2 + 0.5),
			SHOP_STONE,
			Enum.Material.Slate
		)
		part(root, {
			Name = "ShopWindow",
			Size = Vector3.new(sideWidth - 2, 3.5, 0.3),
			CFrame = base * CFrame.new(cx, 4, -d / 2 - 0.05),
			Color = Color3.fromRGB(170, 215, 240),
			Material = Enum.Material.Glass,
			Transparency = 0.35,
		})
		-- Interior shelves along the side walls.
		wall(
			"ShopShelf",
			Vector3.new(1.4, 4, d - 4),
			Vector3.new(side * (w / 2 - 1.7), 2, 1),
			SHOP_WOOD,
			Enum.Material.WoodPlanks
		)
		-- Barrels and flower pots outside, next to the windows.
		local outside = base * CFrame.new(side * (w / 2 + 1.5), 0, -d / 2 + 1.5)
		part(root, {
			Name = "ShopBarrel",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2.6, 2, 2),
			CFrame = outside * CFrame.new(0, 1.3, 0) * UPRIGHT,
			Color = Color3.fromRGB(135, 90, 60),
			Material = Enum.Material.Wood,
		})
		part(root, {
			Name = "FlowerPot",
			Size = Vector3.new(1.4, 1.2, 1.4),
			CFrame = outside * CFrame.new(0, 0.6, -2.6),
			Color = Color3.fromRGB(190, 100, 70),
		})
		part(root, {
			Name = "Flowers",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.6, 1.3, 1.6),
			CFrame = outside * CFrame.new(0, 1.7, -2.6),
			Color = if side < 0 then Color3.fromRGB(255, 120, 170) else Color3.fromRGB(255, 200, 80),
			CanCollide = false,
		})
		local lanternSpot = base * CFrame.new(side * (door / 2 + 1), 0, -d / 2 - 1.2)
		lantern(root, lanternSpot.X, lanternSpot.Z)
	end
	wall(
		"ShopWallTop",
		Vector3.new(door, wallH - 6, 1),
		Vector3.new(0, 6 + (wallH - 6) / 2, -d / 2 + 0.5),
		SHOP_STONE,
		Enum.Material.Slate
	)
	-- Pointed roof: two slopes and a ridge.
	for _, side in { -1, 1 } do
		part(root, {
			Name = "ShopRoof",
			Size = Vector3.new(w / 2 + 1.6, 0.6, d + 2),
			CFrame = base
				* CFrame.new(side * (w / 4 + 0.2), wallH + 2.2, 0)
				* CFrame.Angles(0, 0, side * -math.rad(25)),
			Color = SHOP_ROOF,
		})
	end
	part(root, {
		Name = "ShopRoofRidge",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(d + 2.2, 0.8, 0.8),
		CFrame = base * CFrame.new(0, wallH + 4.4, 0) * CFrame.Angles(0, math.rad(90), 0),
		Color = Color3.fromRGB(255, 200, 60),
	})
	-- Striped awning over the front.
	for i = 0, 5 do
		part(root, {
			Name = "ShopAwning",
			Size = Vector3.new(w / 6, 0.3, 3),
			CFrame = base
				* CFrame.new(-w / 2 + w / 12 + i * w / 6, 6.6, -d / 2 - 1.3)
				* CFrame.Angles(math.rad(20), 0, 0),
			Color = if i % 2 == 0 then SHOP_ROOF else Color3.fromRGB(235, 230, 240),
			CanCollide = false,
		})
	end
	-- Big sign above the door, readable from the plaza (localized on each client).
	local signBoard = part(root, {
		Name = "ShopSign",
		Size = Vector3.new(12, 2.4, 0.4),
		CFrame = base * CFrame.new(0, wallH + 0.4, -d / 2 - 0.3) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(70, 50, 105),
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = signBoard
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 220, 90)
	label.Text = ""
	label:SetAttribute("TextKey", "world.shop")
	label.Parent = gui
	-- Small hanging sign by the door that swings gently.
	local hanger = part(root, {
		Name = "ShopHangingSign",
		Size = Vector3.new(2.4, 1.4, 0.2),
		CFrame = base * CFrame.new(door / 2 + 2.5, 5.2, -d / 2 - 2),
		Color = Color3.fromRGB(255, 200, 60),
		CanCollide = false,
	})
	local hangerBase = hanger.CFrame
	local swing = TweenService:Create(
		hanger,
		TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ CFrame = hangerBase * CFrame.Angles(math.rad(12), 0, 0) }
	)
	hanger.CFrame = hangerBase * CFrame.Angles(math.rad(-12), 0, 0)
	swing:Play()
	-- Warm light inside (G8: brightness <= 2).
	local lamp = part(root, {
		Name = "ShopLamp",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1, 1, 1),
		CFrame = base * CFrame.new(0, wallH - 1, 0),
		Color = Color3.fromRGB(240, 190, 110),
		Material = Enum.Material.Neon, -- small accent only
		CanCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 200, 130)
	light.Range = 16
	light.Brightness = 1.5
	light.Parent = lamp
end

-- Shopkeeper: a simple R15 rig in a wizard hat behind the counter, waving now and then.
local function buildShopkeeper(root: Instance, cframe: CFrame)
	local ok, rig = pcall(function()
		local description = Instance.new("HumanoidDescription")
		description.HeadColor = Color3.fromRGB(240, 200, 170)
		description.TorsoColor = Color3.fromRGB(110, 70, 170)
		description.LeftArmColor = Color3.fromRGB(110, 70, 170)
		description.RightArmColor = Color3.fromRGB(110, 70, 170)
		description.LeftLegColor = Color3.fromRGB(70, 50, 105)
		description.RightLegColor = Color3.fromRGB(70, 50, 105)
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	end)
	if not ok or not rig then
		warn("[MapBuilder] shopkeeper rig failed: " .. tostring(rig))
		return
	end
	local model = rig :: Model
	model.Name = "Shopkeeper"
	model:PivotTo(cframe)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d.Name == "HumanoidRootPart"
			d.CanCollide = false
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local head = model:FindFirstChild("Head") :: BasePart?
	if head then
		part(model, {
			Name = "HatBrim",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.2, 2.4, 2.4),
			CFrame = head.CFrame * CFrame.new(0, 0.65, 0) * UPRIGHT,
			Color = SHOP_ROOF,
			CanCollide = false,
			Anchored = false,
		})
		part(model, {
			Name = "HatTop",
			Size = Vector3.new(1.2, 1.6, 1.2),
			CFrame = head.CFrame * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, math.rad(45), math.rad(8)),
			Color = SHOP_ROOF,
			CanCollide = false,
			Anchored = false,
		})
		for _, name in { "HatBrim", "HatTop" } do
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = head
			weld.Part1 = model:FindFirstChild(name) :: BasePart
			weld.Parent = head
		end
		billboard(head, "world.shopkeeper", UDim2.fromScale(6, 1.4), 3.2, 60)
	end
	model.Parent = root
	-- Friendly wave every few seconds (Roblox's built-in R15 wave emote).
	if humanoid then
		task.spawn(function()
			local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
			local animation = Instance.new("Animation")
			animation.AnimationId = "rbxassetid://507770239"
			local loaded, track = pcall(function()
				return (animator :: Animator):LoadAnimation(animation)
			end)
			if not loaded then
				return
			end
			while model.Parent do
				track:Play()
				task.wait(6)
			end
		end)
	end
end

-- Display tables left and right of the door; every ingredient stands on one with a price tag.
local function buildShopDisplays(root: Instance, facing: CFrame)
	local displays = Instance.new("Folder")
	displays.Name = "ShopDisplays"
	displays.Parent = root
	local perTable = math.ceil(#Catalog.Ingredients / #MapLayout.SHOP_DISPLAY_LOCAL)
	for t, spot in MapLayout.SHOP_DISPLAY_LOCAL do
		local x, z = MapLayout.toWorld(MapLayout.MARKET_ZONE, spot[1], spot[2])
		local tableCFrame = CFrame.new(x, 0, z) * facing.Rotation
		part(displays, {
			Name = "DisplayTable",
			Size = Vector3.new(4.5, 2.4, 4.5),
			CFrame = tableCFrame * CFrame.new(0, 1.2, 0),
			Color = SHOP_WOOD,
			Material = Enum.Material.WoodPlanks,
		})
		for k = 1, perTable do
			local id = Catalog.Ingredients[(t - 1) * perTable + k]
			if not id then
				break
			end
			-- Five spots on the table: four corners and the middle.
			local spots = { { -1.3, -1.3 }, { 1.3, -1.3 }, { -1.3, 1.3 }, { 1.3, 1.3 }, { 0, 0 } }
			local s = spots[k]
			local item = Models.place(id, tableCFrame * CFrame.new(s[1], 2.4, s[2]), 1.4, displays, false)
			if item then
				item.Name = "Display_" .. id
				-- Anchor part for the client "Buy" prompt and the price tag.
				local anchor = part(item, {
					Name = "DisplayAnchor",
					Size = Vector3.new(1, 1, 1),
					CFrame = tableCFrame * CFrame.new(s[1], 3.1, s[2]),
					Transparency = 1,
					CanCollide = false,
					CanQuery = true, -- carries the "Buy" prompt
					CanTouch = true,
				})
				anchor:SetAttribute("DisplayIngredient", id)
				local tag = Instance.new("BillboardGui")
				tag.Name = "PriceTag"
				tag.Size = UDim2.fromScale(2.4, 0.9)
				-- Back rows float higher so the tags do not hide each other.
				tag.StudsOffset = Vector3.new(0, if s[2] < 0 then 1.3 elseif s[2] == 0 then 2.3 else 3.3, 0)
				tag.MaxDistance = 40
				tag.LightInfluence = 0
				tag.Parent = anchor
				local text = Instance.new("TextLabel")
				text.Size = UDim2.fromScale(1, 1)
				text.BackgroundColor3 = Color3.fromRGB(34, 32, 52)
				text.BackgroundTransparency = 0.2
				text.Font = Enum.Font.FredokaOne
				text.TextScaled = true
				text.TextColor3 = Color3.fromRGB(255, 205, 60)
				text.Text =
					string.format("%s %d 🪙", Catalog.IngredientInfo[id].icon, Catalog.IngredientInfo[id].price)
				text.Parent = tag
			end
		end
	end
end

local function buildShop(root: Instance): Vector3
	local x, z = MapLayout.getShop()
	-- The door (local -Z) faces the plaza.
	local facing = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(0, 0, 0))
	local d = MapLayout.SHOP_SIZE[2]
	-- The counter is always created: it is the "Shop" part the client prompt and the server
	-- distance check use.
	local counter = part(root, {
		Name = "Shop",
		Size = Vector3.new(8, 3.2, MapLayout.SHOP_COUNTER_DEPTH),
		CFrame = facing * CFrame.new(0, 2, -d / 2 + MapLayout.SHOP_COUNTER_INSET),
		Color = SHOP_WOOD,
		Material = Enum.Material.WoodPlanks,
	})
	if not Models.place("ShopStall", facing, 22, root, true) then
		buildShopBuilding(root, facing)
	end
	buildShopkeeper(root, facing * CFrame.new(0, 3, -d / 2 + MapLayout.SHOPKEEPER_INSET) * CFrame.Angles(0, math.pi, 0))
	buildShopDisplays(root, facing)
	return counter.Position
end

-- Boutique (G12): an open pastel stall beside the market path. Three mannequins wear the
-- three Robux sets (set price tag, green), two racks hold coin items (gold tags), and a mirror
-- carries the "Try on" prompt (client Prompts). Everything opens the Boutique panel; nothing
-- here sells by itself. Simple parts only, at most MapLayout.BOUTIQUE_MAX_PARTS.
local BOUTIQUE_WALL = Color3.fromRGB(255, 214, 230)
local BOUTIQUE_TRIM = Color3.fromRGB(190, 120, 210)
local MANNEQUIN = Color3.fromRGB(240, 236, 230)
local ROBUX_TAG = Color3.fromRGB(70, 200, 120)
local COIN_TAG = Color3.fromRGB(255, 205, 60)

local function priceTag(
	parent: BasePart,
	textKey: string,
	params: { [string]: any },
	color: Color3,
	offsetY: number,
	width: number?
): TextLabel
	local tag = Instance.new("BillboardGui")
	tag.Name = "PriceTag"
	tag.Size = UDim2.fromScale(width or 2.6, 0.9)
	tag.StudsOffset = Vector3.new(0, offsetY, 0)
	tag.MaxDistance = 45
	tag.LightInfluence = 0
	tag.Parent = parent
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromRGB(34, 32, 52)
	text.BackgroundTransparency = 0.15
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = color
	text.Text = ""
	text:SetAttribute("TextKey", textKey)
	local parts = {}
	for k, v in params do
		table.insert(
			parts,
			string.format("%q:%s", k, if type(v) == "number" then tostring(v) else string.format("%q", v))
		)
	end
	text:SetAttribute("TextParams", "{" .. table.concat(parts, ",") .. "}")
	text.Parent = tag
	return text
end

-- Places the parts of a boutique look (Shared.CosmeticLooks) on a mannequin body part.
local function dress(parent: Instance, anchor: BasePart, itemId: string, onTop: boolean)
	local look = CosmeticLooks.get(itemId)
	if not look then
		return
	end
	local top = if onTop then anchor.Size.Y / 2 else 0
	for _, spec in look.parts do
		local r = spec.rotation or { 0, 0, 0 }
		part(parent, {
			Name = itemId .. spec.name,
			Shape = (Enum.PartType :: any)[spec.shape],
			Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3]),
			CFrame = anchor.CFrame
				* CFrame.new(spec.offset[1], top + spec.offset[2], spec.offset[3])
				* CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3])),
			Color = rgb(spec.color),
			Material = (Enum.Material :: any)[spec.material or "SmoothPlastic"],
			CanCollide = false,
		})
	end
	if look.emitter then
		local attachment = Instance.new("Attachment")
		attachment.Parent = anchor
		local e = Instance.new("ParticleEmitter")
		e.Texture = look.emitter.texture
		e.Color = ColorSequence.new(rgb(look.emitter.colors[1]), rgb(look.emitter.colors[#look.emitter.colors]))
		e.Rate = 2
		e.Lifetime = NumberRange.new(look.emitter.lifetime[1], look.emitter.lifetime[2])
		e.Speed = NumberRange.new(look.emitter.speed[1], look.emitter.speed[2])
		e.SpreadAngle = Vector2.new(180, 180)
		e.Size = NumberSequence.new(look.emitter.size, 0)
		e.LightEmission = math.min(look.emitter.lightEmission, CosmeticLooks.MAX_EMISSION)
		e.Parent = attachment
	end
end

-- A mannequin wears either a Robux set on sale (`set`) or a coin outfit (`outfit`, item ids):
-- free players see a goal on the stand too (G12e).
local function mannequin(parent: Instance, base: CFrame, set: string?, outfit: { string }?, index: number)
	local model = Instance.new("Model")
	model.Name = "Mannequin_" .. (set or ("Coin" .. index))
	model.Parent = parent
	disc(model, "Stand", base.X, base.Z, 1.1, 0.3, 0.7, BOUTIQUE_TRIM, Enum.Material.SmoothPlastic)
	for _, side in { -0.5, 0.5 } do
		part(model, {
			Name = "Leg",
			Size = Vector3.new(0.9, 2, 0.9),
			CFrame = base * CFrame.new(side, 1.7, 0),
			Color = MANNEQUIN,
		})
		part(model, {
			Name = "Arm",
			Size = Vector3.new(0.8, 2, 0.8),
			CFrame = base * CFrame.new(side * 2.8, 3.7, 0),
			Color = MANNEQUIN,
		})
	end
	local torso = part(model, {
		Name = "UpperTorso",
		Size = Vector3.new(2, 2, 1),
		CFrame = base * CFrame.new(0, 3.7, 0),
		Color = MANNEQUIN,
	})
	torso:SetAttribute("MannequinSet", set or "Coin") -- the client "Boutique" prompt
	local head = part(model, {
		Name = "Head",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.3, 1.3, 1.3),
		CFrame = base * CFrame.new(0, 5.35, 0),
		Color = MANNEQUIN,
	})
	local ids: { string } = {}
	if set then
		for _, item in Products.setItems(set) do
			table.insert(ids, item.id)
		end
	else
		ids = outfit or {}
	end
	local cheapest = math.huge
	for _, id in ids do
		local item = Products.get(id)
		if item then
			cheapest = math.min(cheapest, item.price)
			if item.slot == "Hat" then
				dress(model, head, item.id, true)
			elseif item.slot == "Back" or item.slot == "Aura" then
				dress(model, torso, item.id, false)
			end
		end
	end
	if not set then
		-- Coin outfit: each piece is bought on its own with coins; the tag says the cheapest.
		billboard(head, "boutique.coinOutfit", UDim2.fromScale(4, 0.9), 2.4, 45)
		priceTag(torso, "boutique.coinsFrom", { price = cheapest }, COIN_TAG, 1.4)
		return
	end
	billboard(head, "set." .. set, UDim2.fromScale(4, 0.9), 2.4, 45)
	-- Over the chest, under the name. A set that is not on sale yet says "coming soon"; each
	-- client then shows what is true for that player (Client.BoutiqueView: owned / piece by piece).
	local onSale = (Config.ProductIds[Products.setProductKey(set)] or 0) ~= 0
	local tag = priceTag(
		torso,
		if onSale then "boutique.robux" else "boutique.soon",
		if onSale then { price = Products.SET_PRICE } else {},
		ROBUX_TAG,
		1.4
	)
	tag:SetAttribute("SetTag", set)
end

local function rack(parent: Instance, base: CFrame, items: { string })
	local model = Instance.new("Model")
	model.Name = "Rack"
	model.Parent = parent
	for _, z in { -1.5, 1.5 } do
		part(model, {
			Name = "Post",
			Size = Vector3.new(0.3, 4.4, 0.3),
			CFrame = base * CFrame.new(0, 2.6, z),
			Color = BOUTIQUE_TRIM,
		})
	end
	part(model, {
		Name = "Bar",
		Size = Vector3.new(0.25, 0.25, 3.3),
		CFrame = base * CFrame.new(0, 4.6, 0),
		Color = BOUTIQUE_TRIM,
	})
	for i, id in items do
		local item = Products.get(id)
		if item then
			local cloth = part(model, {
				Name = "Cloth_" .. id,
				Size = Vector3.new(0.2, 2.2, 0.85),
				CFrame = base * CFrame.new(0, 3.4, (i - 2) * 1),
				Color = rgb(item.look.colors[1]),
				Material = Enum.Material.Fabric,
				CanCollide = false,
			})
			-- Narrow tags on three heights, so none hides another from any side.
			priceTag(cloth, "boutique.coins", { price = item.price }, COIN_TAG, 0.8 + i, 1.6)
		end
	end
end

local function buildBoutique(root: Instance)
	local x, z = MapLayout.getBoutique()
	local fx, fz = MapLayout.getBoutiqueFacing()
	-- Local -Z (the open front) faces the market path.
	local base = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(fx, 0, fz))
	local w, d = MapLayout.BOUTIQUE_SIZE[1], MapLayout.BOUTIQUE_SIZE[2]
	local inner = d - 1.5 -- the mirror stands on the front strip
	local folder = Instance.new("Model")
	folder.Name = "Boutique"
	folder.Parent = root
	local back = d / 2 - 0.3
	-- Tall enough inside (roof underside above 9 studs) for pathfinding's coarse grid and for
	-- the camera; a lower roof left no walkable room under it in the engine test.
	local wallH = 9.4
	part(folder, {
		Name = "Floor",
		Size = Vector3.new(w - 1, 0.4, inner),
		CFrame = base * CFrame.new(0, 0.2, 0.75),
		Color = Color3.fromRGB(250, 236, 220),
		Material = Enum.Material.WoodPlanks,
	})
	part(folder, {
		Name = "BackWall",
		Size = Vector3.new(w - 1, wallH, 0.6),
		CFrame = base * CFrame.new(0, wallH / 2, back),
		Color = BOUTIQUE_WALL,
	})
	for _, side in { -1, 1 } do
		part(folder, {
			Name = "SideWall",
			Size = Vector3.new(0.6, wallH, inner / 2),
			CFrame = base * CFrame.new(side * (w / 2 - 0.8), wallH / 2, back - inner / 4),
			Color = BOUTIQUE_WALL,
		})
	end
	part(folder, {
		Name = "Roof",
		Size = Vector3.new(w, 0.5, inner + 0.5),
		CFrame = base * CFrame.new(0, wallH + 0.25, 0.75),
		Color = BOUTIQUE_TRIM,
		-- Out of jump reach (9.6 > 7.2 studs) and not solid: a solid roof left the inside
		-- unreachable for pathfinding (engine test) and pushes the camera in.
		CanCollide = false,
	})
	-- Striped awning over the open front.
	local stripes = 4
	for i = 1, stripes do
		part(folder, {
			Name = "Awning",
			Size = Vector3.new(w / stripes, 0.25, 2.2),
			CFrame = base
				* CFrame.new(-w / 2 + (i - 0.5) * w / stripes, wallH - 0.2, -inner / 2 - 0.1)
				* CFrame.Angles(math.rad(-18), 0, 0), -- the outer edge slopes down
			Color = if i % 2 == 0 then Color3.new(1, 1, 1) else Color3.fromRGB(255, 140, 190),
			-- Overhead decor: not solid. (Solid, the engine test found no path under the roof.)
			CanCollide = false,
		})
	end
	local sign = part(folder, {
		Name = "Sign",
		Size = Vector3.new(7, 1.6, 0.3),
		CFrame = base * CFrame.new(0, wallH + 1.3, -inner / 2 + 0.6),
		Color = BOUTIQUE_TRIM,
		CanCollide = false,
	})
	billboard(sign, "world.boutique", UDim2.fromScale(9, 2), 1.2, 140)

	-- Middle: the Robux set on sale; the sides: two coin outfits (MapLayout.BOUTIQUE_OUTFITS).
	local onSale = {}
	for _, set in Products.SETS do
		if Products.ACTIVE_SETS[set] then
			table.insert(onSale, set)
		end
	end
	local stands = { -4.5, 0, 4.5 }
	mannequin(folder, base * CFrame.new(stands[2], 0, back - 2), onSale[1], MapLayout.BOUTIQUE_OUTFITS[3], 2)
	mannequin(folder, base * CFrame.new(stands[1], 0, back - 2), nil, MapLayout.BOUTIQUE_OUTFITS[1], 1)
	mannequin(folder, base * CFrame.new(stands[3], 0, back - 2), nil, MapLayout.BOUTIQUE_OUTFITS[2], 3)
	rack(folder, base * CFrame.new(-(w / 2 - 1.8), 0, -1), { "PlainCap", "RedCape", "WhiteTrail" })
	rack(folder, base * CFrame.new(w / 2 - 1.8, 0, -1), { "StrawHat", "SkyCape", "PinkTrail" })

	-- Try-on mirror at the front corner (on the right when seen from the path), turned to the path.
	local mirrorAt = base * CFrame.new(-(w / 2 - 1), 0, -d / 2 + 0.6) * CFrame.Angles(0, math.rad(-30), 0)
	part(folder, {
		Name = "MirrorFrame",
		Size = Vector3.new(2.6, 5.4, 0.3),
		CFrame = mirrorAt * CFrame.new(0, 2.9, 0.1),
		Color = COIN_TAG,
	})
	local glass = part(folder, {
		Name = "Mirror",
		Size = Vector3.new(2.1, 4.8, 0.1),
		CFrame = mirrorAt * CFrame.new(0, 2.9, -0.1),
		Color = Color3.fromRGB(200, 230, 255),
		Material = Enum.Material.Glass,
		Reflectance = 0.4,
		CanCollide = false,
	})
	glass:SetAttribute("BoutiqueMirror", true) -- the client "Try on" prompt
	billboard(glass, "prompt.mirror", UDim2.fromScale(3, 0.8), 3, 30)
end

-- Mix Computer (G10f): a cute wizard-science console in front of the cauldron, facing the
-- spawn, wired to the cauldron with two pipes. The "MixComputer" part is what the client prompt
-- and the server distance check use. A "MixComputer" Studio model replaces the look.
-- The daily gift box (G18d): a ribboned present on the plaza. The model carries DailyGiver;
-- each client puts its "Get your gift" prompt on it. Server.DailyGiftService hides it while
-- Kar Dede gives the gift (Winter Mix).
local function buildGiftBox(root: Instance)
	local x, z = MapLayout.GIFT_BOX[1], MapLayout.GIFT_BOX[2]
	local size = MapLayout.GIFT_BOX_SIZE
	local model = Instance.new("Model")
	model.Name = "GiftBox"
	model:SetAttribute("DailyGiver", true)
	local base = CFrame.new(x, MapLayout.PLAZA_HEIGHT + size / 2, z) * CFrame.Angles(0, math.rad(30), 0)
	local box = part(model, {
		Name = "Box",
		Size = Vector3.new(size, size, size),
		CFrame = base,
		Color = Color3.fromRGB(255, 143, 199),
	})
	model.PrimaryPart = box
	for _, yaw in { 0, 90 } do
		part(model, {
			Name = "Ribbon",
			Size = Vector3.new(size + 0.12, size + 0.12, 0.5),
			CFrame = base * CFrame.Angles(0, math.rad(yaw), 0),
			Color = Color3.fromRGB(255, 200, 61),
			CanCollide = false,
		})
	end
	part(model, {
		Name = "Bow",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.4, 0.8, 1.4),
		CFrame = base * CFrame.new(0, size / 2 + 0.3, 0),
		Color = Color3.fromRGB(255, 200, 61),
		CanCollide = false,
	})
	model.Parent = root
end

local function buildComputer(root: Instance): Part
	local top = MapLayout.PLAZA_HEIGHT
	local cx, cz = MapLayout.COMPUTER[1], MapLayout.COMPUTER[2]
	-- Faces +Z (towards the spawn); local -Z points back at the cauldron.
	local base = CFrame.lookAt(Vector3.new(cx, top, cz), Vector3.new(cx, top, cz + 1))
	local desk = part(root, {
		Name = "MixComputer",
		Size = Vector3.new(5, 3, 2.6),
		CFrame = base * CFrame.new(0, 1.5, 0),
		Color = Color3.fromRGB(90, 70, 140),
		Material = Enum.Material.SmoothPlastic,
	})
	local computerLook = Models.place("MixComputer", base, 6, root, true)
	if computerLook then
		computerLook.Name = "MixComputerModel" -- the Part keeps the name scripts look up
		desk.Transparency = 1
	else
		local screen = part(root, {
			Name = "MixScreen",
			Size = Vector3.new(4.2, 2.6, 0.4),
			-- Tilted back a little, facing the player.
			CFrame = base * CFrame.new(0, 4.1, -0.6) * CFrame.Angles(math.rad(-12), math.pi, 0),
			Color = Color3.fromRGB(30, 60, 50),
			Material = Enum.Material.SmoothPlastic,
		})
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = screen
		local label = Instance.new("TextLabel")
		label.Name = "ScreenText"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(120, 255, 150)
		label.Text = "MIX"
		label.Parent = gui
		-- Blinking buttons (small neon accents only).
		local colors = { { 255, 90, 110 }, { 255, 210, 80 }, { 90, 170, 255 } }
		for i, c in colors do
			local button = part(root, {
				Name = "MixButton",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.5, 0.5, 0.5),
				CFrame = base * CFrame.new(-1.4 + (i - 1) * 1.4, 3.05, 0.7),
				Color = rgb(c),
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
			TweenService:Create(
				button,
				TweenInfo.new(0.6 + i * 0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Transparency = 0.6 }
			):Play()
		end
		-- Little antenna with a ball on top.
		part(root, {
			Name = "MixAntenna",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2, 0.2, 0.2),
			CFrame = base * CFrame.new(1.8, 6, -0.9) * UPRIGHT,
			Color = Color3.fromRGB(200, 200, 210),
			Material = Enum.Material.Metal,
			CanCollide = false,
		})
		part(root, {
			Name = "MixAntennaTip",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.5, 0.5, 0.5),
			CFrame = base * CFrame.new(1.8, 7.1, -0.9),
			Color = Color3.fromRGB(255, 90, 110),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
	-- Two pipes from the back of the computer into the cauldron side.
	local cauldronSide = Vector3.new(0, top + 2, MapLayout.CAULDRON_RADIUS - 0.5)
	for i, side in { -1, 1 } do
		local from = (base * CFrame.new(side * 1.6, 1, -1.3)).Position
		local to = cauldronSide + Vector3.new(side * 1.6, 0, 0)
		local length = (to - from).Magnitude
		local pipe = part(root, {
			Name = "MixPipe" .. i,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(length, 0.7, 0.7),
			-- Cylinders run along X: point X from `from` to `to`.
			CFrame = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0),
			Color = Color3.fromRGB(205, 160, 70),
			Material = Enum.Material.Metal,
			CanCollide = false,
		})
		pipe:SetAttribute("From", from)
		pipe:SetAttribute("To", to)
	end
	return desk
end

-- Sky landmarks (G10i), one per zone, visible from the plaza so children see where to go:
-- a giant rainbow arch past the Ocean, a smoke column over the Volcano, slime aurora ribbons over
-- the Slime Lab and a hot-air balloon over the Toy Market. Under 50 parts, no collisions,
-- no Neon, slow tweens and a low-rate spark emitter.
local function skyPart(parent: Instance, props: { [string]: any }): Part
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	props.CastShadow = false
	return part(parent, props)
end

local function buildSkyLandmarks(root: Instance)
	local sky = Instance.new("Folder")
	sky.Name = "SkyLandmarks"
	sky.Parent = root
	local function zoneDirection(id: string): (number, number)
		for _, zone in MapLayout.Zones do
			if zone.id == id then
				return zone.direction[1], zone.direction[2]
			end
		end
		return 0, 0
	end

	-- Ocean: rainbow arch standing on the sea, facing the plaza.
	do
		local dx, dz = zoneDirection("Ocean")
		local centre = Vector3.new(dx * 200, -12, dz * 200)
		-- The arch spans sideways (perpendicular to the zone direction).
		local side = Vector3.new(-dz, 0, dx)
		local radii = { 72, 66, 60 }
		local colors = { { 255, 90, 110 }, { 255, 210, 80 }, { 90, 170, 255 } }
		local segments = 6
		for b, r in radii do
			local color = colors[b]
			for k = 0, segments - 1 do
				local theta = math.rad((k + 0.5) * 180 / segments)
				local position = centre + side * (r * math.cos(theta)) + Vector3.new(0, r * math.sin(theta), 0)
				local tangent = side * -math.sin(theta) + Vector3.new(0, math.cos(theta), 0)
				local length = 2 * r * math.sin(math.rad(90 / segments)) * 1.06
				skyPart(sky, {
					Name = "RainbowArch",
					Size = Vector3.new(6, 2, length), -- wide side faces the plaza
					CFrame = CFrame.lookAt(position, position + tangent, Vector3.new(dx, 0, dz)),
					Color = rgb(color),
					Transparency = 0.2,
				})
			end
		end
	end

	-- Volcano: a slow smoke column above the lava pool, plus a few floating sparks.
	do
		local cx, cz = MapLayout.getZoneCenter(1)
		for i = 0, 4 do
			local puff = skyPart(sky, {
				Name = "VolcanoSmoke",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(10 + i * 4, 8 + i * 3, 10 + i * 4),
				CFrame = CFrame.new(cx + i * 3, 34 + i * 10, cz - 6 - i * 2),
				Color = Color3.fromRGB(120 - i * 5, 105 - i * 5, 115 - i * 5),
				Transparency = 0.25 + i * 0.1,
			})
			TweenService:Create(
				puff,
				TweenInfo.new(4 + i, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ CFrame = puff.CFrame + Vector3.new(2, 2, 0) }
			):Play()
		end
		local sparkSource = skyPart(sky, {
			Name = "VolcanoSparks",
			Size = Vector3.new(30, 1, 30),
			CFrame = CFrame.new(cx, 3, cz),
			Transparency = 1,
		})
		local sparks = Instance.new("ParticleEmitter")
		sparks.Rate = 3 -- low for mobile
		sparks.Lifetime = NumberRange.new(4, 6)
		sparks.Speed = NumberRange.new(1, 2.5)
		sparks.SpreadAngle = Vector2.new(25, 25)
		sparks.Acceleration = Vector3.new(0, 0.6, 0)
		sparks.Size = NumberSequence.new(0.25, 0.05)
		sparks.Color = ColorSequence.new(Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 90, 60))
		sparks.LightEmission = 0.4 -- G8: at most 0.5
		sparks.Transparency = NumberSequence.new(0.1, 1)
		sparks.Parent = sparkSource
	end

	-- Slime Lab: wavy green aurora ribbons high in the sky.
	do
		local dx, dz = zoneDirection("SlimeLab")
		local side = Vector3.new(-dz, 0, dx)
		for ribbon = 0, 2 do
			for k = -2, 1 do
				local along = (k + 0.5) * 22
				local position = Vector3.new(
					dx * (150 + ribbon * 14),
					70 + ribbon * 6 + math.sin(k) * 5,
					dz * (150 + ribbon * 14)
				) + side * along
				local strip = skyPart(sky, {
					Name = "SlimeAurora",
					Size = Vector3.new(1, 14, 23),
					CFrame = CFrame.lookAt(position, position + side) * CFrame.Angles(math.rad(k * 8), 0, 0),
					Color = if ribbon == 1 then Color3.fromRGB(150, 110, 230) else Color3.fromRGB(110, 230, 130),
					Transparency = 0.55,
				})
				TweenService:Create(
					strip,
					TweenInfo.new(5 + ribbon + k * 0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{
						CFrame = strip.CFrame * CFrame.new(0, 3, 0) * CFrame.Angles(math.rad(6), 0, 0),
						Transparency = 0.75,
					}
				):Play()
			end
		end
	end

	-- Toy Market: a striped hot-air balloon drifting above the market.
	do
		local dx, dz = zoneDirection("ToyMarket")
		local centre = Vector3.new(dx * 120 + 25, 55, dz * 120)
		local balloon = Instance.new("Model")
		balloon.Name = "HotAirBalloon"
		local envelope = skyPart(balloon, {
			Name = "Envelope",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(16, 18, 16),
			CFrame = CFrame.new(centre),
			Color = Color3.fromRGB(255, 150, 190),
		})
		skyPart(balloon, {
			Name = "Stripe",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(4, 16.3, 16.3),
			CFrame = CFrame.new(centre) * UPRIGHT,
			Color = Color3.fromRGB(255, 225, 120),
		})
		skyPart(balloon, {
			Name = "Basket",
			Size = Vector3.new(4, 3, 4),
			CFrame = CFrame.new(centre - Vector3.new(0, 14, 0)),
			Color = Color3.fromRGB(150, 105, 75),
			Material = Enum.Material.Wood,
		})
		for _, sx in { -1, 1 } do
			skyPart(balloon, {
				Name = "Rope",
				Size = Vector3.new(0.2, 7, 0.2),
				CFrame = CFrame.new(centre + Vector3.new(sx * 1.8, -10, 0)),
				Color = Color3.fromRGB(90, 70, 50),
			})
		end
		balloon.PrimaryPart = envelope
		balloon.Parent = sky
		-- Gentle bobbing: tween a value and move the model with it.
		local bob = Instance.new("NumberValue")
		bob.Parent = balloon
		local start = balloon:GetPivot()
		bob.Changed:Connect(function(v)
			balloon:PivotTo(start + Vector3.new(0, v, 0))
		end)
		TweenService
			:Create(bob, TweenInfo.new(4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Value = 4 })
			:Play()
	end
end

-- Giant discovery billboard: a screen on two legs over the north path, facing the spawn and the
-- cauldron. Only the physical parts are built here; each client draws the screen contents
-- (Client.BillboardView) from the "Feed" attribute the server keeps up to date.
local function buildBillboard(root: Instance): Part
	local bx, bz = MapLayout.BILLBOARD[1], MapLayout.BILLBOARD[2]
	local width, height = MapLayout.BILLBOARD_SIZE[1], MapLayout.BILLBOARD_SIZE[2]
	local bottom = MapLayout.BILLBOARD_BOTTOM
	local centerY = bottom + height / 2
	local frameColor = Color3.fromRGB(70, 50, 105)
	for _, side in { -1, 1 } do
		local x = bx + side * MapLayout.BILLBOARD_LEG_OFFSET
		part(root, {
			Name = "BillboardLeg",
			Size = Vector3.new(1.6, centerY, 1.6),
			CFrame = CFrame.new(x, centerY / 2, bz),
			Color = frameColor,
			Material = Enum.Material.Metal,
		})
	end
	-- Frame behind the screen, slightly larger, so it reads as a TV from far away.
	part(root, {
		Name = "BillboardFrame",
		Size = Vector3.new(width + 1.6, height + 1.6, 1),
		CFrame = CFrame.new(bx, centerY, bz - 0.6),
		Color = frameColor,
		Material = Enum.Material.SmoothPlastic,
	})
	local screen = part(root, {
		Name = "DiscoveryBillboard",
		Size = Vector3.new(width, height, 0.4),
		-- Front face looks south (+Z), towards the cauldron and the spawn.
		CFrame = CFrame.lookAt(Vector3.new(bx, centerY, bz), Vector3.new(bx, centerY, bz + 1)),
		Color = Color3.fromRGB(28, 22, 42),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
	})
	screen:SetAttribute("Feed", "")
	return screen
end

local function buildPlayerSpawn(root: Instance, cauldronPosition: Vector3)
	local x, z = MapLayout.PLAYER_SPAWN[1], MapLayout.PLAYER_SPAWN[2]
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlayerSpawn"
	-- Big enough to hold the spread of players arriving together (Shared.SpawnSpread).
	spawn.Size = Vector3.new(10, 1, 10)
	-- Players spawn facing the same way as the SpawnLocation: towards the cauldron.
	spawn.CFrame = CFrame.lookAt(Vector3.new(x, 0.5, z), Vector3.new(cauldronPosition.X, 0.5, cauldronPosition.Z))
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromRGB(155, 92, 255)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Transparency = 0.2
	spawn.Parent = root
end

-- Cloud Steps behind the market: soft white floating platforms (MapLayout.CLOUD_STEPS) where the
-- Cloud Puff hides. Each is one slab plus one puffy ball on top, so the part count stays low.
local function buildCloudSteps(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "CloudSteps"
	folder.Parent = root
	local thickness = MapLayout.CLOUD_STEP_THICKNESS
	for i, step in MapLayout.CLOUD_STEPS do
		local x, top, z, size = step[1], step[2], step[3], step[4]
		part(folder, {
			Name = "CloudStep" .. i,
			Size = Vector3.new(size, thickness, size),
			CFrame = CFrame.new(x, top - thickness / 2, z),
			Color = Color3.fromRGB(240, 246, 255),
			Material = Enum.Material.SmoothPlastic,
		})
		part(folder, {
			Name = "CloudPuffBall",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(size * 0.9, thickness * 1.6, size * 0.9),
			CFrame = CFrame.new(x, top - thickness * 0.9, z),
			Color = Color3.fromRGB(230, 238, 252),
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
		})
	end
end

function MapBuilder.build(): BuiltMap
	-- The template Baseplate does not fit a floating island. Removed at runtime only.
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end

	-- A Model (not a Folder) so it can be Persistent: if StreamingEnabled is ever turned on, the
	-- whole small map (cauldron, billboard, zone signs, ...) is always there, also during the tour.
	local root = Instance.new("Model")
	root.Name = "MixWorld"
	root.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	buildIsland(root)
	local cauldronBody, cauldronPosition = buildPlaza(root)
	buildZonesAndPaths(root)
	buildDecor(root)
	local shopPosition = buildShop(root)
	buildBoutique(root)
	local billboardScreen = buildBillboard(root)
	local computer = buildComputer(root)
	buildGiftBox(root)
	buildSkyLandmarks(root)
	buildPlayerSpawn(root, cauldronPosition)
	buildCloudSteps(root)

	local spawnFolder = Instance.new("Folder")
	spawnFolder.Name = "IngredientSpawns"
	spawnFolder.Parent = root

	-- Physics/render settings for every static part (Shared.PartRules, 7c). Characters (the
	-- shopkeeper) and the runtime folders (spawn points, secret spots) are left alone.
	local function inCharacter(d: Instance): boolean
		local model = d:FindFirstAncestorWhichIsA("Model")
		while model do
			if model:FindFirstChildOfClass("Humanoid") then
				return true
			end
			model = model:FindFirstAncestorWhichIsA("Model")
		end
		return false
	end
	-- Only plain decor (PartRules.isDecor): prompts, spawns, collectables, the shop, the computer
	-- and the cauldron keep what they were built with.
	local function kindOf(d: BasePart): PartRules.Kind
		local folders = {}
		local p = d.Parent
		while p and p ~= root do
			table.insert(folders, p.Name)
			p = p.Parent
		end
		local hasInteraction = false
		for _, c in d:GetDescendants() do
			if c:IsA("ProximityPrompt") or c:IsA("ClickDetector") or c:IsA("TouchTransmitter") then
				hasInteraction = true
				break
			end
		end
		return {
			name = d.Name,
			folders = folders,
			className = d.ClassName,
			hasInteraction = hasInteraction,
			hasAttributes = next(d:GetAttributes()) ~= nil,
		}
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and not inCharacter(d) and PartRules.isDecor(kindOf(d)) then
			local size = d.Size
			local rules = PartRules.settingsFor({
				name = d.Name,
				folder = if d.Parent then d.Parent.Name else "",
				maxSize = math.max(size.X, size.Y, size.Z),
				transparency = d.Transparency,
				canCollide = d.CanCollide,
			})
			d.Anchored = rules.anchored
			d.CanTouch = rules.canTouch
			d.CastShadow = rules.castShadow
			d.CanCollide = rules.canCollide
			d.CanQuery = rules.canQuery
		end
	end

	root.Parent = workspace
	return {
		root = root,
		cauldronBody = cauldronBody,
		cauldronPosition = cauldronPosition,
		shopPosition = shopPosition,
		spawnFolder = spawnFolder,
		billboardScreen = billboardScreen,
		computer = computer,
	}
end

return MapBuilder
