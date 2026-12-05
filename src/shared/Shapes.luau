--!strict
-- Placeholder 3D shapes for every ingredient, built from a few Parts each (at most 8), used until
-- a Studio model exists in ReplicatedStorage.Assets.Models[ID]. Pure data, tested with Lune;
-- Shared.Models turns a spec into a Model. Units are studs, origin at the bottom centre,
-- front is -Z. Results combine the shapes of their two ingredients (see Models.make).

local Shapes = {}

Shapes.MAX_PARTS = 8

export type Kind = "Block" | "Ball" | "Cylinder" | "Wedge"
export type PartSpec = {
	kind: Kind,
	size: { number }, -- x, y, z (cylinders run along X)
	pos: { number }, -- centre, x, y, z
	rot: { number }?, -- degrees, x, y, z
	color: { number },
	material: string?, -- Enum.Material name, default SmoothPlastic
	transparency: number?,
	keep: boolean?, -- keeps its colour when a result tints the shape (eyes, details)
}

local BLACK = { 30, 25, 35 }
local WHITE = { 245, 245, 250 }
local UP = { 0, 0, 90 } -- stands a cylinder up

local function p(
	kind: Kind,
	size: { number },
	pos: { number },
	color: { number },
	rot: { number }?,
	extra: { [string]: any }?
): PartSpec
	local spec: PartSpec = { kind = kind, size = size, pos = pos, color = color, rot = rot }
	if extra then
		for k, v in extra do
			(spec :: any)[k] = v
		end
	end
	return spec
end

-- Returns two parts: always use it as the LAST item of a table constructor so both are kept.
local function eyes(y: number, z: number, spread: number, size: number): (PartSpec, PartSpec)
	return p("Ball", { size, size, size * 0.5 }, { -spread, y, z }, BLACK, nil, { keep = true }),
		p("Ball", { size, size, size * 0.5 }, { spread, y, z }, BLACK, nil, { keep = true })
end

local ORANGE = { 255, 170, 90 }
local BROWN = { 190, 130, 85 }
local SLIME = { 110, 220, 90 }
local PINK = { 255, 160, 200 }
local SHARK = { 110, 150, 200 }
local DINO = { 150, 210, 120 }
local RED = { 220, 60, 60 }

-- Rainbow arch: three bands, two segments each, and two clouds.
local function rainbow(): { PartSpec }
	local list = {}
	local radii = { 1.1, 0.88, 0.66 }
	local colors = { { 255, 90, 110 }, { 255, 210, 80 }, { 90, 170, 255 } }
	for i, r in radii do
		local color = colors[i]
		for _, a in { 45, 135 } do
			local rad = math.rad(a)
			table.insert(
				list,
				p(
					"Block",
					{ r * math.pi / 2 * 1.08, 0.26, 0.35 },
					{ math.cos(rad) * r, 0.25 + math.sin(rad) * r, 0 },
					color,
					{ 0, 0, a + 90 }
				)
			)
		end
	end
	table.insert(list, p("Ball", { 0.9, 0.6, 0.7 }, { -0.9, 0.3, 0 }, WHITE, nil, { keep = true }))
	table.insert(list, p("Ball", { 0.9, 0.6, 0.7 }, { 0.9, 0.3, 0 }, WHITE, nil, { keep = true }))
	return list
end

Shapes.Ingredients = {
	Kitten = {
		p("Ball", { 1.6, 1.3, 1.8 }, { 0, 0.65, 0.1 }, ORANGE),
		p("Ball", { 1.3, 1.2, 1.2 }, { 0, 1.6, -0.6 }, ORANGE),
		p("Block", { 0.4, 0.4, 0.15 }, { -0.38, 2.2, -0.6 }, ORANGE, { 0, 0, 45 }),
		p("Block", { 0.4, 0.4, 0.15 }, { 0.38, 2.2, -0.6 }, ORANGE, { 0, 0, 45 }),
		p("Block", { 0.25, 0.25, 1.1 }, { 0, 1.05, 1.0 }, ORANGE, { 40, 0, 0 }),
		eyes(1.7, -1.18, 0.25, 0.24),
	},
	Plushie = {
		p("Ball", { 1.4, 1.5, 1.2 }, { 0, 0.75, 0 }, BROWN),
		p("Ball", { 1.2, 1.1, 1.1 }, { 0, 1.85, 0 }, BROWN),
		p("Ball", { 0.45, 0.45, 0.3 }, { -0.45, 2.35, 0 }, BROWN),
		p("Ball", { 0.45, 0.45, 0.3 }, { 0.45, 2.35, 0 }, BROWN),
		p("Ball", { 0.5, 0.35, 0.3 }, { 0, 1.72, -0.5 }, { 235, 195, 155 }, nil, { keep = true }),
		eyes(1.98, -0.5, 0.22, 0.16),
	},
	BubbleTea = {
		p("Cylinder", { 1.8, 1.2, 1.2 }, { 0, 0.9, 0 }, { 225, 195, 160 }, UP, { transparency = 0.15 }),
		p("Cylinder", { 0.15, 1.3, 1.3 }, { 0, 1.85, 0 }, { 255, 170, 200 }, UP, { keep = true }),
		p("Cylinder", { 1.3, 0.18, 0.18 }, { 0.15, 2.4, 0 }, { 90, 200, 220 }, { 0, 0, 80 }, { keep = true }),
		p("Ball", { 0.3, 0.3, 0.3 }, { -0.25, 0.3, -0.45 }, { 45, 30, 30 }, nil, { keep = true }),
		p("Ball", { 0.3, 0.3, 0.3 }, { 0.25, 0.3, -0.45 }, { 45, 30, 30 }, nil, { keep = true }),
		p("Ball", { 0.3, 0.3, 0.3 }, { 0, 0.55, -0.48 }, { 45, 30, 30 }, nil, { keep = true }),
	},
	Slime = {
		p("Ball", { 1.9, 1.2, 1.9 }, { 0, 0.6, 0 }, SLIME),
		p("Ball", { 1.2, 0.9, 1.2 }, { 0, 1.15, 0 }, SLIME),
		p("Ball", { 0.4, 0.4, 0.2 }, { -0.3, 1.3, -0.55 }, WHITE, nil, { keep = true }),
		p("Ball", { 0.4, 0.4, 0.2 }, { 0.3, 1.3, -0.55 }, WHITE, nil, { keep = true }),
		eyes(1.3, -0.66, 0.3, 0.18),
	},
	Squishy = {
		p("Ball", { 1.9, 1.3, 1.6 }, { 0, 0.65, 0 }, PINK),
		p("Ball", { 0.6, 0.5, 0.6 }, { 0, 1.35, 0 }, PINK),
		p("Ball", { 0.3, 0.2, 0.1 }, { -0.5, 0.75, -0.76 }, { 255, 110, 150 }, nil, { keep = true }),
		p("Ball", { 0.3, 0.2, 0.1 }, { 0.5, 0.75, -0.76 }, { 255, 110, 150 }, nil, { keep = true }),
		eyes(0.92, -0.78, 0.25, 0.18),
	},
	Glitter = {
		p(
			"Cylinder",
			{ 1.6, 1.1, 1.1 },
			{ 0, 0.8, 0 },
			{ 230, 200, 255 },
			UP,
			{ material = "Glass", transparency = 0.35 }
		),
		p("Cylinder", { 0.3, 1.2, 1.2 }, { 0, 1.75, 0 }, { 255, 200, 60 }, UP, { material = "Metal", keep = true }),
		p("Ball", { 0.9, 1.0, 0.9 }, { 0, 0.6, 0 }, { 230, 140, 255 }, nil, { material = "Foil" }),
		p("Block", { 0.3, 0.3, 0.1 }, { 0.6, 2.2, 0 }, { 255, 225, 255 }, { 0, 0, 45 }),
		p("Block", { 0.3, 0.3, 0.1 }, { -0.5, 2.4, 0.2 }, { 255, 225, 255 }, { 0, 0, 45 }),
		p("Block", { 0.25, 0.25, 0.1 }, { 0.1, 2.6, -0.3 }, { 255, 225, 255 }, { 0, 0, 45 }),
	},
	Shark = {
		p("Ball", { 1.0, 0.9, 2.3 }, { 0, 0.6, 0 }, SHARK),
		p("Ball", { 0.8, 0.5, 1.9 }, { 0, 0.42, -0.05 }, WHITE, nil, { keep = true }),
		p("Wedge", { 0.15, 0.7, 0.6 }, { 0, 1.25, 0.1 }, SHARK),
		p("Wedge", { 0.15, 0.8, 0.5 }, { 0, 0.8, 1.25 }, SHARK, { 0, 180, 0 }),
		p("Block", { 0.6, 0.1, 0.35 }, { -0.6, 0.4, -0.2 }, SHARK, { 0, 0, 20 }),
		p("Block", { 0.6, 0.1, 0.35 }, { 0.6, 0.4, -0.2 }, SHARK, { 0, 0, -20 }),
		eyes(0.8, -0.85, 0.35, 0.16),
	},
	Rainbow = rainbow(),
	DinoEgg = {
		p("Ball", { 1.5, 2.0, 1.5 }, { 0, 1.0, 0 }, DINO),
		p("Ball", { 0.4, 0.4, 0.15 }, { 0.45, 1.3, -0.6 }, { 100, 170, 80 }),
		p("Ball", { 0.4, 0.4, 0.15 }, { -0.4, 0.7, -0.62 }, { 100, 170, 80 }),
		p("Ball", { 0.4, 0.4, 0.15 }, { 0.1, 1.6, 0.6 }, { 100, 170, 80 }),
		p("Block", { 0.6, 0.06, 0.05 }, { 0, 1.45, -0.74 }, { 70, 60, 50 }, { 0, 0, 25 }, { keep = true }),
	},
	-- Special elements (Hidden Discovery Spots): simple, shiny, readable from far away.
	Pearl = {
		p("Ball", { 2.2, 0.5, 2.2 }, { 0, 0.25, 0 }, { 120, 150, 200 }, nil, { keep = true }),
		p("Ball", { 1.4, 1.4, 1.4 }, { 0, 1.05, 0 }, { 240, 235, 250 }, nil, { material = "Glass" }),
		p("Ball", { 0.35, 0.35, 0.2 }, { -0.3, 1.35, -0.6 }, WHITE, nil, { keep = true, material = "Neon" }),
	},
	RainbowDust = {
		p("Ball", { 1.2, 1.2, 1.2 }, { 0, 1.2, 0 }, { 255, 190, 230 }, nil, { material = "Neon" }),
		p("Ball", { 0.6, 0.6, 0.6 }, { -0.9, 0.5, 0.2 }, { 255, 210, 80 }, nil, { keep = true, material = "Neon" }),
		p("Ball", { 0.6, 0.6, 0.6 }, { 0.9, 0.6, -0.2 }, { 90, 170, 255 }, nil, { keep = true, material = "Neon" }),
		p("Ball", { 0.45, 0.45, 0.45 }, { 0.2, 2.1, 0.3 }, { 255, 90, 110 }, nil, { keep = true, material = "Neon" }),
	},
	-- A warm, glowing crystal (safe to touch: no lava, no fire).
	LavaCrystal = {
		p("Block", { 1.6, 0.4, 1.6 }, { 0, 0.2, 0 }, { 90, 60, 55 }, nil, { keep = true }),
		p("Block", { 0.8, 2.4, 0.8 }, { 0, 1.4, 0 }, { 255, 140, 60 }, { 0, 45, 0 }, { material = "Neon" }),
		p("Block", { 0.5, 1.4, 0.5 }, { -0.6, 0.9, 0.2 }, { 255, 180, 80 }, { 0, 0, 20 }, { material = "Neon" }),
		p("Block", { 0.5, 1.2, 0.5 }, { 0.6, 0.8, -0.2 }, { 255, 110, 50 }, { 0, 0, -20 }, { material = "Neon" }),
	},
	SlimeCore = {
		p("Ball", { 2, 2, 2 }, { 0, 1, 0 }, { 90, 240, 120 }, nil, { material = "Glass", transparency = 0.3 }),
		p("Ball", { 0.9, 0.9, 0.9 }, { 0, 1, 0 }, { 40, 160, 70 }, nil, { keep = true, material = "Neon" }),
	},
	CloudPuff = {
		p("Ball", { 1.6, 1.3, 1.4 }, { 0, 0.85, 0 }, { 225, 240, 255 }),
		p("Ball", { 1.2, 1, 1.1 }, { -0.9, 0.6, 0 }, { 225, 240, 255 }),
		p("Ball", { 1.2, 1, 1.1 }, { 0.9, 0.6, 0 }, { 225, 240, 255 }),
		eyes(0.95, -0.65, 0.3, 0.22),
	},
	-- Six-armed flake standing up, with a little face (G18e).
	Snowflake = {
		p("Block", { 0.35, 2.2, 0.25 }, { 0, 1.2, 0 }, { 200, 225, 255 }, nil, { material = "Ice" }),
		p("Block", { 0.35, 2.2, 0.25 }, { 0, 1.2, 0 }, { 200, 225, 255 }, { 0, 0, 60 }, { material = "Ice" }),
		p("Block", { 0.35, 2.2, 0.25 }, { 0, 1.2, 0 }, { 200, 225, 255 }, { 0, 0, -60 }, { material = "Ice" }),
		p("Ball", { 0.9, 0.9, 0.5 }, { 0, 1.2, 0 }, { 235, 245, 255 }),
		eyes(1.3, -0.25, 0.18, 0.16),
	},
	-- A carrot lying on its side, leafy end up (G18j).
	Carrot = {
		p("Cylinder", { 1.8, 0.6, 0.6 }, { 0, 0.4, 0 }, { 255, 140, 40 }),
		p("Cylinder", { 0.7, 0.35, 0.35 }, { 1.2, 0.4, 0 }, { 255, 150, 60 }),
		p("Block", { 0.15, 0.7, 0.3 }, { -1, 0.75, 0 }, { 90, 190, 80 }, { 0, 0, 20 }),
		p("Block", { 0.15, 0.6, 0.3 }, { -1.1, 0.7, 0.15 }, { 70, 170, 70 }, { 20, 0, -15 }),
		eyes(0.5, -0.3, 0.2, 0.15),
	},
	-- A lump of coal with a little face (G18j).
	Coal = {
		p("Ball", { 1.4, 1.1, 1.2 }, { 0, 0.55, 0 }, { 45, 40, 50 }, nil, { material = "Slate" }),
		p("Ball", { 0.7, 0.6, 0.6 }, { 0.45, 0.9, 0.2 }, { 55, 50, 60 }, nil, { material = "Slate" }),
		p("Ball", { 0.2, 0.2, 0.1 }, { -0.25, 0.7, -0.58 }, WHITE, nil, { keep = true }),
		p("Ball", { 0.2, 0.2, 0.1 }, { 0.25, 0.7, -0.58 }, WHITE, nil, { keep = true }),
	},
	Rocket = {
		p("Cylinder", { 1.8, 0.8, 0.8 }, { 0, 1.2, 0 }, WHITE, UP),
		p("Ball", { 0.8, 0.9, 0.8 }, { 0, 2.15, 0 }, RED),
		p("Block", { 0.1, 0.6, 0.5 }, { -0.45, 0.55, 0 }, RED),
		p("Block", { 0.1, 0.6, 0.5 }, { 0.45, 0.55, 0 }, RED),
		p("Ball", { 0.35, 0.35, 0.1 }, { 0, 1.45, -0.4 }, { 90, 170, 255 }, nil, { keep = true }),
		p("Ball", { 0.5, 0.4, 0.5 }, { 0, 0.2, 0 }, { 255, 150, 50 }, nil, { keep = true }),
	},
} :: { [string]: { PartSpec } }

-- Results with their own whole shape instead of two combined ones (G18j): the Snow Buddy is a
-- little snowman with a carrot nose and coal eyes and buttons.
Shapes.Specials = {
	SnowBuddy = {
		p("Ball", { 1.8, 1.8, 1.8 }, { 0, 0.9, 0 }, WHITE, nil, { material = "Snow" }),
		p("Ball", { 1.35, 1.35, 1.35 }, { 0, 2.3, 0 }, WHITE, nil, { material = "Snow" }),
		p("Ball", { 1, 1, 1 }, { 0, 3.35, 0 }, WHITE, nil, { material = "Snow" }),
		p("Cylinder", { 0.55, 0.18, 0.18 }, { 0, 3.35, -0.7 }, { 255, 140, 40 }, { 0, 90, 0 }, { keep = true }),
		p("Ball", { 0.16, 0.16, 0.1 }, { -0.2, 3.5, -0.47 }, BLACK, nil, { keep = true }),
		p("Ball", { 0.16, 0.16, 0.1 }, { 0.2, 3.5, -0.47 }, BLACK, nil, { keep = true }),
		p("Ball", { 0.18, 0.18, 0.1 }, { 0, 2.4, -0.67 }, BLACK, nil, { keep = true }),
		p("Ball", { 0.18, 0.18, 0.1 }, { 0, 2.05, -0.65 }, BLACK, nil, { keep = true }),
	},
} :: { [string]: { PartSpec } }

-- Approximate bounding box of a shape spec (rotated parts are counted generously).
-- Returns minX, minY, minZ, maxX, maxY, maxZ.
function Shapes.bounds(list: { PartSpec }): (number, number, number, number, number, number)
	local minX, minY, minZ = math.huge, math.huge, math.huge
	local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
	for _, spec in list do
		local s, c = spec.size, spec.pos
		local hx, hy, hz = s[1] / 2, s[2] / 2, s[3] / 2
		local r = spec.rot
		if r and r[1] == 0 and r[2] == 0 and math.abs(r[3]) == 90 then
			hx, hy = hy, hx -- a standing cylinder
		elseif r then
			local half = math.max(hx, hy, hz) -- other rotations: be generous
			hx, hy, hz = half, half, half
		end
		minX, maxX = math.min(minX, c[1] - hx), math.max(maxX, c[1] + hx)
		minY, maxY = math.min(minY, c[2] - hy), math.max(maxY, c[2] + hy)
		minZ, maxZ = math.min(minZ, c[3] - hz), math.max(maxZ, c[3] + hz)
	end
	return minX, minY, minZ, maxX, maxY, maxZ
end

return Shapes
