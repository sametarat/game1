--!strict
-- Winter Mix world look (G18b), built while the event is on (Shared.WinterLook has the numbers):
-- snowy grass, snow caps on roofs and trees, three little snowmen around the cauldron and light
-- strings (Beams) along the shop and boutique awnings. Everything added lives in
-- MixWorld.Events.WinterMix, which Server.EventService removes when the event ends; the grass
-- colour is put back here.

local EventService = require(script.Parent.EventService)
local Shapes3D = require(game:GetService("ReplicatedStorage").Shared.Shapes3D)
local WinterLook = require(game:GetService("ReplicatedStorage").Shared.WinterLook)

local WinterDecor = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local GRASS = rgb(WinterLook.GRASS)
local SNOW = rgb(WinterLook.SNOW)
local SNOW_SHADE = rgb(WinterLook.SNOW_SHADE)

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Snow
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- Highest solid surface under (x, z) in the world (the event folder is ignored).
local function groundAt(root: Instance, folder: Instance, x: number, z: number, fromY: number): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root }
	local result = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -fromY - 20, 0), params)
	if result and result.Instance:IsDescendantOf(folder) then
		return nil
	end
	return result
end

local function snowman(folder: Instance, spot: WinterLook.Spot, groundY: number)
	local base = CFrame.new(spot.x, groundY, spot.z) * CFrame.Angles(0, spot.facing, 0)
	local model = Instance.new("Model")
	model.Name = "Snowman"
	local balls = { { 3, 1.4 }, { 2.2, 3.2 }, { 1.6, 4.6 } } -- diameter, centre height
	for i, b in balls do
		part(model, {
			Name = if i == 1 then "Body" elseif i == 2 then "Belly" else "Head",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(b[1], b[1], b[1]),
			CFrame = base * CFrame.new(0, b[2], 0),
			Color = SNOW_SHADE,
			CanCollide = i == 1, -- only the bottom ball is solid (small, nobody gets stuck)
			CanQuery = i == 1,
		})
	end
	part(model, {
		Name = "Scarf",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.45, 2.0, 2.0),
		CFrame = base * CFrame.new(0, 3.95, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 107, 107),
		Material = Enum.Material.Fabric,
	})
	for _, side in { -1, 1 } do
		part(model, {
			Name = "Eye",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.25, 0.25, 0.25),
			CFrame = base * CFrame.new(side * 0.3, 4.85, -0.72),
			Color = Color3.fromRGB(20, 11, 51),
			Material = Enum.Material.SmoothPlastic,
		})
	end
	part(model, {
		Name = "Nose",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.7, 0.22, 0.22),
		CFrame = base * CFrame.new(0, 4.6, -1.05) * CFrame.Angles(0, math.rad(90), 0),
		Color = Color3.fromRGB(255, 140, 40),
		Material = Enum.Material.SmoothPlastic,
	})
	part(model, {
		Name = "HatBrim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.15, 1.7, 1.7),
		CFrame = base * CFrame.new(0, 5.3, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(20, 11, 51),
		Material = Enum.Material.SmoothPlastic,
	})
	part(model, {
		Name = "HatTop",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.9, 1.1, 1.1),
		CFrame = base * CFrame.new(0, 5.8, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(20, 11, 51),
		Material = Enum.Material.SmoothPlastic,
	})
	model.Parent = folder
end

-- A thin snow layer on top of a roof slab, following its tilt.
local function roofCap(folder: Instance, roof: BasePart)
	local up = roof.CFrame.UpVector
	part(folder, {
		Name = "SnowCap",
		Size = Vector3.new(roof.Size.X + 0.2, 0.3, roof.Size.Z + 0.2),
		CFrame = roof.CFrame + up * (roof.Size.Y / 2 + 0.15),
		Color = SNOW,
	})
end

-- A light string along the outer edge of an awning row (the side away from the building's
-- `centre`; awnings slope up or down depending on the building): one Beam with coloured bulbs.
local function lightString(folder: Instance, stripes: { BasePart }, centre: Vector3)
	local function away(v: Vector3): number
		return Vector2.new(v.X - centre.X, v.Z - centre.Z).Magnitude
	end
	local edge: { Vector3 } = {}
	for _, s in stripes do
		local function corner(sx: number, sz: number): Vector3
			return (s.CFrame * CFrame.new(sx * s.Size.X / 2, -s.Size.Y / 2, sz * s.Size.Z / 2)).Position
		end
		local front = { corner(-1, -1), corner(1, -1) }
		local back = { corner(-1, 1), corner(1, 1) }
		local outer = if away((front[1] + front[2]) / 2) > away((back[1] + back[2]) / 2) then front else back
		table.insert(edge, outer[1])
		table.insert(edge, outer[2])
	end
	local a, b, far = edge[1], edge[1], 0
	for i = 1, #edge do
		for j = i + 1, #edge do
			local d = (edge[i] - edge[j]).Magnitude
			if d > far then
				a, b, far = edge[i], edge[j], d
			end
		end
	end
	if not a or far < 2 then
		return
	end
	local holder = part(folder, {
		Name = "LightString",
		Size = Vector3.new(0.2, 0.2, 0.2),
		CFrame = CFrame.new((a + b) / 2),
		Transparency = 1,
	})
	-- Parent first: WorldPosition on an unparented attachment is stored as a local offset.
	local a0 = Instance.new("Attachment")
	a0.Parent = holder
	a0.WorldPosition = a - Vector3.new(0, 0.1, 0)
	local a1 = Instance.new("Attachment")
	a1.Parent = holder
	a1.WorldPosition = b - Vector3.new(0, 0.1, 0)
	-- Bulbs: sharp colour steps along the beam (two keypoints per bulb, <= 20 keypoints).
	local keys = {}
	local n = WinterLook.LIGHT_SEGMENTS
	for i = 0, n - 1 do
		local c = rgb(WinterLook.LIGHT_COLORS[i % #WinterLook.LIGHT_COLORS + 1])
		table.insert(keys, ColorSequenceKeypoint.new(i / n, c))
		table.insert(keys, ColorSequenceKeypoint.new(math.min((i + 1) / n - 0.001, 1), c))
	end
	keys[#keys] = ColorSequenceKeypoint.new(1, keys[#keys].Value)
	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Color = ColorSequence.new(keys)
	beam.LightEmission = 0.5 -- G8 limit (engine test audit)
	beam.Width0 = 0.35
	beam.Width1 = 0.35
	beam.FaceCamera = true
	beam.Segments = 12
	-- A little sag in the middle.
	beam.CurveSize0 = -0.6
	beam.CurveSize1 = 0.6
	a0.WorldAxis = Vector3.new(0, 1, 0)
	a1.WorldAxis = Vector3.new(0, 1, 0)
	beam.Parent = holder
end

local function setGrass(root: Instance, winter: boolean)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			if winter and d.Material == Enum.Material.Grass and d.Color == GRASS then
				d:SetAttribute("WinterGrass", true)
				d.Color = SNOW
				d.Material = Enum.Material.Snow
			elseif not winter and d:GetAttribute("WinterGrass") then
				d:SetAttribute("WinterGrass", nil)
				d.Color = GRASS
				d.Material = Enum.Material.Grass
			end
		end
	end
end

-- Builds the winter look into `folder` (also used by the engine test).
function WinterDecor.build(root: Instance, folder: Instance)
	local decor = Instance.new("Folder")
	decor.Name = "WinterLook"
	decor.Parent = folder
	setGrass(root, true)
	for _, spot in WinterLook.snowmen() do
		local hit = groundAt(root, folder, spot.x, spot.z, 40)
		snowman(decor, spot, if hit then hit.Position.Y else 0)
	end
	for _, t in WinterLook.trees() do
		local hit = groundAt(root, folder, t[1], t[2], 80)
		if hit and hit.Position.Y > 4 then
			local cap = part(decor, {
				Name = "SnowCap",
				Position = hit.Position + Vector3.new(0, 0.2, 0),
				Color = SNOW,
			})
			-- A flat dome (a Ball part is always a sphere; a Sphere mesh can be squashed).
			Shapes3D.makeRound(cap, Vector3.new(6, 1.8, 6))
		end
	end
	-- Awning stripes and the roof of the same building (its centre tells the outer edge).
	local ROOF_OF = { ShopAwning = "ShopRoof", Awning = "Roof" }
	local awnings: { [string]: { BasePart } } = { ShopAwning = {}, Awning = {} }
	local roofs: { [string]: { BasePart } } = { ShopRoof = {}, Roof = {} }
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and not d:IsDescendantOf(folder) then
			if roofs[d.Name] then
				roofCap(decor, d)
				table.insert(roofs[d.Name], d)
			elseif awnings[d.Name] then
				table.insert(awnings[d.Name], d)
			end
		end
	end
	for name, stripes in awnings do
		local roofParts = roofs[ROOF_OF[name]]
		if #stripes > 0 and #roofParts > 0 then
			local centre = Vector3.zero
			for _, r in roofParts do
				centre += r.Position
			end
			lightString(decor, stripes, centre / #roofParts)
		end
	end
end

function WinterDecor.start(root: Instance)
	EventService.onChanged(function(id: string, on: boolean)
		if id ~= WinterLook.EVENT then
			return
		end
		if on then
			local folder = EventService.folder(id)
			if folder then
				WinterDecor.build(root, folder)
			end
		else
			setGrass(root, false) -- the rest went with the event folder
		end
	end)
end

return WinterDecor
