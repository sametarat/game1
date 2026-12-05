--!strict
-- The giant Christmas tree's model (G18c): trunk, six layered tiers, ornaments, light strings,
-- a garland, a big star and gift boxes (Shared.CommunityTree has the numbers). Everything is
-- built at once; setStage shows what the community has unlocked so far. Only the trunk and the
-- gift boxes are solid (nobody climbs to the star). Light: Beams at LightEmission 0.5 and one
-- PointLight at Brightness 2 (G8 limits, engine test audit).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CommunityTree = require(ReplicatedStorage.Shared.CommunityTree)

local WinterTree = {}

export type Tree = {
	model: Model,
	setStage: (stage: number) -> (),
}

local PINE = Color3.fromRGB(63, 168, 107)
local PINE_DARK = Color3.fromRGB(46, 138, 88)
local GOLD = Color3.fromRGB(255, 200, 61)
local ORNAMENT_COLORS = {
	Color3.fromRGB(255, 107, 107),
	Color3.fromRGB(255, 200, 61),
	Color3.fromRGB(76, 141, 255),
	Color3.fromRGB(255, 143, 199),
}

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- a cylinder's axis is X; stand it up

-- A string of coloured bulbs around the trunk at `centre` (world): two half-circle Beams.
local function ring(holder: BasePart, centre: Vector3, radius: number, colors: { Color3 }, width: number): { Beam }
	local beams = {}
	for _, side in { 1, -1 } do
		-- Parent first: WorldPosition on an unparented attachment is stored as a local offset.
		local a0 = Instance.new("Attachment")
		a0.Parent = holder
		a0.WorldPosition = centre + Vector3.new(-radius, 0, 0)
		local a1 = Instance.new("Attachment")
		a1.Parent = holder
		a1.WorldPosition = centre + Vector3.new(radius, 0, 0)
		-- Control points 4/3 r out to one side make a near half circle.
		a0.WorldAxis = Vector3.new(0, 0, side)
		a1.WorldAxis = Vector3.new(0, 0, side)
		local keys = {}
		local n = math.min(#colors * 2, 9)
		for i = 0, n - 1 do
			local c = colors[i % #colors + 1]
			table.insert(keys, ColorSequenceKeypoint.new(i / n, c))
			table.insert(keys, ColorSequenceKeypoint.new((i + 1) / n - 0.001, c))
		end
		keys[#keys] = ColorSequenceKeypoint.new(1, keys[#keys].Value)
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Color = ColorSequence.new(keys)
		beam.LightEmission = 0.5
		beam.LightInfluence = 0.2
		beam.Width0 = width
		beam.Width1 = width
		beam.FaceCamera = true
		beam.Segments = 16
		beam.CurveSize0 = radius * 4 / 3
		beam.CurveSize1 = -radius * 4 / 3
		beam.Enabled = false
		beam.Parent = holder
		table.insert(beams, beam)
	end
	return beams
end

function WinterTree.build(parent: Instance, groundY: number): Tree
	local x, z = CommunityTree.POSITION[1], CommunityTree.POSITION[2]
	local base = Vector3.new(x, groundY, z)
	local model = Instance.new("Model")
	model.Name = "ChristmasTree"

	local trunk = part(model, {
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(CommunityTree.TRUNK_HEIGHT, CommunityTree.TRUNK_RADIUS * 2, CommunityTree.TRUNK_RADIUS * 2),
		CFrame = CFrame.new(base + Vector3.new(0, CommunityTree.TRUNK_HEIGHT / 2, 0)) * UPRIGHT,
		Color = Color3.fromRGB(120, 80, 50),
		Material = Enum.Material.Wood,
		CanCollide = true,
	})
	model.PrimaryPart = trunk

	local lights: { Beam } = {}
	local garland: { Beam } = {}
	local ornaments: { BasePart } = {}
	local tiers: { BasePart } = {}
	local count = 0
	for i, t in CommunityTree.TIERS do
		local wide = part(model, {
			Name = "Tier",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3, t.radius * 2, t.radius * 2),
			CFrame = CFrame.new(base + Vector3.new(0, t.y + 1.5, 0)) * UPRIGHT,
			Color = PINE,
		})
		part(model, {
			Name = "TierTop",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(5, t.radius * 1.3, t.radius * 1.3),
			CFrame = CFrame.new(base + Vector3.new(0, t.y + 5.5, 0)) * UPRIGHT,
			Color = PINE_DARK,
		})
		table.insert(tiers, wide)
		-- Lights just under the tier's rim (relative to the trunk's base point).
		local holder = trunk
		for _, b in ring(holder, base + Vector3.new(0, t.y + 0.2, 0), t.radius + 0.25, ORNAMENT_COLORS, 0.45) do
			table.insert(lights, b)
		end
		-- Garland: a gold rope halfway up each tier's narrow part.
		for _, b in ring(holder, base + Vector3.new(0, t.y + 5.5, 0), t.radius * 0.65 + 0.2, { GOLD }, 0.6) do
			table.insert(garland, b)
		end
		-- Ornaments around the rim, spread evenly over the tiers.
		local per = math.ceil(CommunityTree.ORNAMENTS / #CommunityTree.TIERS)
		for k = 1, per do
			if count >= CommunityTree.ORNAMENTS then
				break
			end
			count += 1
			local angle = math.rad(k * 360 / per + i * 23)
			local at = base
				+ Vector3.new(math.cos(angle) * (t.radius + 0.3), t.y + 1.6, math.sin(angle) * (t.radius + 0.3))
			table.insert(
				ornaments,
				part(model, {
					Name = "Ornament",
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(2, 2, 2), -- big enough to read from the plaza
					Position = at,
					Color = ORNAMENT_COLORS[count % #ORNAMENT_COLORS + 1],
					Reflectance = 0.15,
					Transparency = 1,
				})
			)
		end
	end

	-- The star: two crossed gold diamonds and a glowing (Neon) centre.
	local starY = CommunityTree.HEIGHT - 3.5 -- the diamonds touch the top tier
	local star: { BasePart } = {}
	for _, yaw in { 0, 90 } do
		table.insert(
			star,
			part(model, {
				Name = "Star",
				Size = Vector3.new(4, 4, 0.8),
				CFrame = CFrame.new(base + Vector3.new(0, starY, 0))
					* CFrame.Angles(0, math.rad(yaw), 0)
					* CFrame.Angles(0, 0, math.rad(45)),
				Color = GOLD,
				Material = Enum.Material.SmoothPlastic, -- only the core is Neon (G8: <= 20 Neon parts)
				Reflectance = 0.2,
				Transparency = 1,
			})
		)
	end
	local starCore = part(model, {
		Name = "Star",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.6, 2.6, 2.6),
		Position = base + Vector3.new(0, starY, 0),
		Color = Color3.fromRGB(255, 240, 180),
		Material = Enum.Material.Neon,
		Transparency = 1,
	})
	table.insert(star, starCore)
	local starLight = Instance.new("PointLight")
	starLight.Color = GOLD
	starLight.Brightness = 2
	starLight.Range = 22 -- G8 (GORSEL.md): Range <= 22
	starLight.Enabled = false
	starLight.Parent = starCore

	-- Gift boxes under the lowest branches (decor only, never opened).
	for k = 1, CommunityTree.GIFT_BOXES do
		local angle = math.rad(k * 360 / CommunityTree.GIFT_BOXES + 10)
		local d = 4.5 + (k % 2) * 1.6
		local size = 1.6 + (k % 3) * 0.4
		local at = CFrame.new(base + Vector3.new(math.cos(angle) * d, size / 2, math.sin(angle) * d))
			* CFrame.Angles(0, angle, 0)
		local color = ORNAMENT_COLORS[k % #ORNAMENT_COLORS + 1]
		part(model, {
			Name = "GiftBox",
			Size = Vector3.new(size, size, size),
			CFrame = at,
			Color = color,
			CanCollide = true,
		})
		part(model, {
			Name = "GiftRibbon",
			Size = Vector3.new(size + 0.1, size + 0.1, 0.35),
			CFrame = at,
			Color = if color == GOLD then Color3.fromRGB(255, 255, 255) else GOLD,
		})
	end
	model.Parent = parent

	local function setStage(stage: number)
		model:SetAttribute("Stage", stage)
		for _, b in lights do
			b.Enabled = stage >= 2
		end
		for _, o in ornaments do
			o.Transparency = if stage >= 3 then 0 else 1
		end
		for _, b in garland do
			b.Enabled = stage >= 4
		end
		for _, s in star do
			s.Transparency = if stage >= 5 then 0 else 1
		end
		starLight.Enabled = stage >= 5
	end
	setStage(1)
	return { model = model, setStage = setStage }
end

-- Ground height at the tree spot (the island top), from a ray in `root`.
function WinterTree.groundY(root: Instance): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root }
	local x, z = CommunityTree.POSITION[1], CommunityTree.POSITION[2]
	local hit = workspace:Raycast(Vector3.new(x, 100, z), Vector3.new(0, -140, 0), params)
	return if hit then hit.Position.Y else 0
end

return WinterTree
