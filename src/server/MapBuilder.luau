--!strict
-- Builds the "Wizard Meadow" floating island in code (docs/GORSEL.md, layout in Shared.MapLayout).
-- Simple but colourful Parts for now. Wherever a Studio model exists in
-- ReplicatedStorage.Assets.Models[ID], it is placed at the same spot instead of the Parts.
-- Part count is kept low for mobile (about 110 static parts).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.MapLayout)
local Models = require(ReplicatedStorage.Shared.Models)

local MapBuilder = {}

export type BuiltMap = {
	root: Folder,
	cauldronBody: Part,
	cauldronPosition: Vector3,
	shopPosition: Vector3,
	spawnFolder: Folder,
	setRecentDiscoveries: ({ string }) -> (),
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
	for key, value in props do
		(p :: any)[key] = value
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

local function billboard(parent: Instance, text: string, size: UDim2, offsetY: number, maxDistance: number): TextLabel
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
	label.Text = text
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

-- A few decoration pieces that make each zone recognisable from far away.
local function zoneDecor(parent: Instance, zoneId: string, cx: number, cz: number)
	local spots = { { 13, -9 }, { -13, -9 }, { 0, 15 } }
	if zoneId == "Lava" then
		local pool =
			disc(parent, "LavaPool", cx, cz, 4, 0.3, 0.35, Color3.fromRGB(230, 100, 30), Enum.Material.SmoothPlastic)
		pool.CanCollide = false
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 130, 40)
		light.Range = 16
		light.Brightness = 1.5
		light.Parent = pool
		local sparks = Instance.new("Sparkles")
		sparks.SparkleColor = Color3.fromRGB(255, 160, 60)
		sparks.Parent = pool
	end
	for i, s in spots do
		local x, z = cx + s[1], cz + s[2]
		local base = CFrame.new(x, MapLayout.ZONE_FLOOR_TOP, z) * CFrame.Angles(0, i * 1.7, 0)
		if zoneId == "Lava" then
			placeOr("LavaRock", parent, base, 6, true, function()
				part(parent, {
					Name = "LavaRock",
					Size = Vector3.new(5, 4, 4),
					CFrame = base * CFrame.new(0, 2, 0) * CFrame.Angles(0.3, 0, 0.2),
					Color = Color3.fromRGB(150, 50, 40),
					Material = Enum.Material.Rock,
				})
			end)
		elseif zoneId == "Ice" then
			placeOr("IceCrystal", parent, base, 8, true, function()
				part(parent, {
					Name = "IceCrystal",
					Size = Vector3.new(2.5, 8, 2.5),
					CFrame = base * CFrame.new(0, 3.5, 0) * CFrame.Angles(0.25, 0.5, 0.15),
					Color = Color3.fromRGB(150, 220, 255),
					Material = Enum.Material.Glass,
					Transparency = 0.2,
				})
			end)
		elseif zoneId == "Market" then
			placeOr("MarketCrate", parent, base, 4, true, function()
				part(parent, {
					Name = "MarketCrate",
					Size = Vector3.new(3.5, 3, 3.5),
					CFrame = base * CFrame.new(0, 1.5, 0),
					Color = Color3.fromRGB(190, 140, 90),
					Material = Enum.Material.WoodPlanks,
				})
			end)
		else
			placeOr("GearPipe", parent, base, 7, true, function()
				part(parent, {
					Name = "GearPipe",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(7, 1.6, 1.6),
					CFrame = base * CFrame.new(0, 3.5, 0) * UPRIGHT,
					Color = Color3.fromRGB(205, 160, 70),
					Material = Enum.Material.Metal,
				})
			end)
		end
	end
end

local function buildIsland(root: Folder)
	local grass = Color3.fromRGB(123, 214, 107)
	disc(root, "IslandTop", 0, 0, MapLayout.ISLAND_RADIUS, 10, 0, grass, Enum.Material.Grass)
	placeOr("FloatingIslandRock", root, CFrame.new(0, -60, 0), 170, false, function()
		disc(
			root,
			"IslandRock1",
			0,
			0,
			MapLayout.ISLAND_RADIUS - 15,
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
			MapLayout.ISLAND_RADIUS - 50,
			20,
			-28,
			Color3.fromRGB(120, 95, 135),
			Enum.Material.Rock
		)
	end)
	-- Two waterfalls pouring off the edge.
	for _, angle in { 0.6, 3.9 } do
		local x, z =
			math.cos(angle) * (MapLayout.ISLAND_RADIUS + 0.6), math.sin(angle) * (MapLayout.ISLAND_RADIUS + 0.6)
		part(root, {
			Name = "Waterfall",
			Size = Vector3.new(8, 40, 1),
			CFrame = CFrame.lookAt(Vector3.new(x, -20, z), Vector3.new(0, -20, 0)),
			Color = Color3.fromRGB(120, 185, 235),
			Material = Enum.Material.Glass,
			Transparency = 0.3,
			CanCollide = false,
		})
	end
	-- Little cloud islets drifting around (static; cheap).
	for i, angle in { 1.2, 2.6, 5.1 } do
		local r = MapLayout.ISLAND_RADIUS + 60
		part(root, {
			Name = "Cloud",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(30, 12, 22),
			Position = Vector3.new(math.cos(angle) * r, -10 + i * 8, math.sin(angle) * r),
			Color = Color3.fromRGB(232, 230, 242),
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.15,
			CanCollide = false,
		})
	end
	-- Trees around the edge.
	for i = 1, 8 do
		local angle = (i - 0.5) / 8 * 2 * math.pi
		tree(root, math.cos(angle) * 84, math.sin(angle) * 84)
	end
end

local function buildPlaza(root: Folder): (Part, Vector3)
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
				Enum.Material.Neon
			)
			r.CanCollide = false
		end)
	end

	-- Four torches on the diagonals.
	for i = 1, 4 do
		local angle = (i - 0.5) / 4 * 2 * math.pi
		local x, z = math.cos(angle) * 19, math.sin(angle) * 19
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
	-- A Studio model replaces the iron body; the body stays as an invisible hitbox and the
	-- liquid stays as the anchor for the client effects.
	if Models.place("Cauldron", CFrame.new(position.X, top, position.Z), CAULDRON_DIAMETER + 2, root, true) then
		body.Transparency = 1
	end
	local sign = billboard(body, "🧪 CAULDRON", UDim2.fromScale(16, 4), 7.5, 1000)
	sign.TextColor3 = Color3.fromRGB(150, 255, 150)
	local signGui = sign.Parent :: BillboardGui
	signGui.AlwaysOnTop = true -- visible from anywhere on the island
	return body, position
end

local function buildZonesAndPaths(root: Folder)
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
			Position = Vector3.new(cx, 9, cz),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
		})
		billboard(sign, zone.displayName, UDim2.fromScale(18, 3), 0, 250)
		zoneDecor(root, zone.id, cx, cz)

		-- Stone path from the plaza to the zone, with a lantern on each side.
		local dx, dz = zone.direction[1], zone.direction[2]
		local from = MapLayout.PLAZA_RADIUS
		local to = MapLayout.ZONE_DISTANCE - MapLayout.ZONE_RADIUS
		local mid = (from + to) / 2
		part(root, {
			Name = zone.id .. "Path",
			Size = Vector3.new(8, 0.3, to - from + 2),
			CFrame = CFrame.lookAt(Vector3.new(dx * mid, 0.15, dz * mid), Vector3.new(dx * to, 0.15, dz * to)),
			Color = Color3.fromRGB(196, 180, 155),
			Material = Enum.Material.Cobblestone,
		})
		local sx, sz = -dz, dx -- sideways
		for _, side in { -1, 1 } do
			lantern(root, dx * mid + sx * 6 * side, dz * mid + sz * 6 * side)
		end
		-- Purple mushroom lamps between the paths, near the plaza.
		local between = math.atan2(dz, dx) + math.pi / 4
		mushroomLamp(root, math.cos(between) * 28, math.sin(between) * 28)
	end
end

local function buildShop(root: Folder): Vector3
	local x, z = MapLayout.SHOP[1], MapLayout.SHOP[2]
	local facing = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(0, 0, 0))
	-- The counter is always created: it is the "Shop" part the client prompt and the server
	-- distance check use. A ShopStall model replaces the look.
	local counter = part(root, {
		Name = "Shop",
		Size = Vector3.new(8, 3.5, 3),
		CFrame = facing + Vector3.new(0, 1.75, 0),
		Color = Color3.fromRGB(190, 140, 90),
		Material = Enum.Material.WoodPlanks,
	})
	if Models.place("ShopStall", facing, 10, root, true) then
		counter.Transparency = 1
	else
		for _, side in { -1, 1 } do
			part(root, {
				Name = "ShopPole",
				Size = Vector3.new(0.5, 7, 0.5),
				CFrame = facing * CFrame.new(3.8 * side, 3.5, 1.2),
				Color = Color3.fromRGB(110, 70, 140),
			})
		end
		for i = 0, 1 do
			part(root, {
				Name = "ShopAwning",
				Size = Vector3.new(9, 0.4, 2),
				CFrame = facing * CFrame.new(0, 7.2 - i * 0.5, 0.2 + i * 2) * CFrame.Angles(-0.25, 0, 0),
				Color = if i == 0 then Color3.fromRGB(140, 85, 225) else Color3.fromRGB(225, 220, 230),
			})
		end
	end
	billboard(counter, "🛒 SHOP", UDim2.fromScale(8, 2.5), 6.5, 300)
	return counter.Position
end

-- Discovery board: a big open spell book on a pedestal showing this server's latest discoveries.
local function buildBoard(root: Folder): ({ string }) -> ()
	local x, z = MapLayout.BOARD[1], MapLayout.BOARD[2]
	local top = MapLayout.PLAZA_HEIGHT
	local facing = CFrame.lookAt(Vector3.new(x, top, z), Vector3.new(0, top, 0))
	local page = part(root, {
		Name = "DiscoveryBoard",
		Size = Vector3.new(9, 6, 0.4),
		CFrame = facing * CFrame.new(0, 5.5, 0) * CFrame.Angles(math.rad(-15), 0, 0),
		Color = Color3.fromRGB(225, 212, 185),
		Material = Enum.Material.SmoothPlastic,
	})
	local textParent: Instance = page
	local textFace = Enum.NormalId.Front
	if Models.place("BookStatue", facing, 10, root, true) then
		page.Transparency = 1
	else
		part(root, {
			Name = "BoardPedestal",
			Size = Vector3.new(4, 3, 3),
			CFrame = facing * CFrame.new(0, 1.5, 0.5),
			Color = Color3.fromRGB(200, 190, 170),
			Material = Enum.Material.Slate,
		})
	end

	local gui = Instance.new("SurfaceGui")
	gui.Face = textFace
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = textParent
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.2, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(110, 60, 170)
	title.Text = "📖 Latest Discoveries"
	title.Parent = gui
	local list = Instance.new("TextLabel")
	list.Size = UDim2.new(0.92, 0, 0.75, 0)
	list.Position = UDim2.fromScale(0.04, 0.22)
	list.BackgroundTransparency = 1
	list.Font = Enum.Font.FredokaOne
	list.TextScaled = true
	list.TextColor3 = Color3.fromRGB(60, 40, 80)
	list.TextXAlignment = Enum.TextXAlignment.Left
	list.TextYAlignment = Enum.TextYAlignment.Top
	list.Text = "Be the first to discover something!"
	list.Parent = gui

	return function(lines: { string })
		list.Text = if #lines > 0 then table.concat(lines, "\n") else "Be the first to discover something!"
	end
end

local function buildPlayerSpawn(root: Folder, cauldronPosition: Vector3)
	local x, z = MapLayout.PLAYER_SPAWN[1], MapLayout.PLAYER_SPAWN[2]
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlayerSpawn"
	spawn.Size = Vector3.new(6, 1, 6)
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

function MapBuilder.build(): BuiltMap
	-- The template Baseplate does not fit a floating island. Removed at runtime only.
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "MixWorld"

	buildIsland(root)
	local cauldronBody, cauldronPosition = buildPlaza(root)
	buildZonesAndPaths(root)
	local shopPosition = buildShop(root)
	local setRecentDiscoveries = buildBoard(root)
	buildPlayerSpawn(root, cauldronPosition)

	local spawnFolder = Instance.new("Folder")
	spawnFolder.Name = "IngredientSpawns"
	spawnFolder.Parent = root

	root.Parent = workspace
	return {
		root = root,
		cauldronBody = cauldronBody,
		cauldronPosition = cauldronPosition,
		shopPosition = shopPosition,
		spawnFolder = spawnFolder,
		setRecentDiscoveries = setRecentDiscoveries,
	}
end

return MapBuilder
