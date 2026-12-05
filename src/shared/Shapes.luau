--!strict
-- Placeholder shapes built from a few simple parts, used until a Studio model exists in
-- ReplicatedStorage.Assets.Models[ID]. Pure data plus bounding-box math (tested with Lune);
-- ShapeModels turns a shape into Parts.
--
-- Coordinates are in studs relative to the shape's origin: the bottom centre of the shape.
-- +Y is up and -Z is the front (Roblox LookVector). Rotations are degrees, applied like
-- CFrame.Angles(rx, ry, rz). Cylinders run along their X axis, as in Roblox.

local Shapes = {}

export type Kind = "Block" | "Ball" | "Cylinder" | "Wedge" | "Ellipsoid"
export type Vec = { number } -- {x, y, z}
export type RGB = { number } -- {r, g, b}, 0-255

export type PartSpec = {
	kind: Kind,
	size: Vec,
	pos: Vec,
	rot: Vec?,
	color: RGB,
	material: string?, -- Enum.Material name, default SmoothPlastic
	transparency: number?,
}

export type Shape = { PartSpec }

Shapes.MAX_PARTS = 8
-- Neon is only allowed on small accents (docs/GORSEL.md, brightness rules).
Shapes.MAX_NEON_SIZE = 0.6

local BLACK = { 35, 30, 40 }
local WHITE = { 250, 250, 250 }

local function p(
	kind: Kind,
	size: Vec,
	pos: Vec,
	color: RGB,
	extra: { rot: Vec?, material: string?, transparency: number? }?
): PartSpec
	local e = extra or {}
	return {
		kind = kind,
		size = size,
		pos = pos,
		rot = e.rot,
		color = color,
		material = e.material,
		transparency = e.transparency,
	}
end

local function eyes(spacing: number, y: number, z: number, size: number): (PartSpec, PartSpec)
	return p("Ball", { size, size, size }, { -spacing, y, z }, BLACK),
		p("Ball", { size, size, size }, { spacing, y, z }, BLACK)
end

-- Upright cylinder (its X axis turned to point up): height, diameter.
local function column(
	height: number,
	diameter: number,
	pos: Vec,
	color: RGB,
	extra: { material: string?, transparency: number? }?
): PartSpec
	local e = extra or {}
	return p(
		"Cylinder",
		{ height, diameter, diameter },
		pos,
		color,
		{ rot = { 0, 0, 90 }, material = e.material, transparency = e.transparency }
	)
end

-- Disc facing the front (its X axis turned to point along Z): thickness, diameter.
local function disc(thickness: number, diameter: number, pos: Vec, color: RGB): PartSpec
	return p("Cylinder", { thickness, diameter, diameter }, pos, color, { rot = { 0, 90, 0 } })
end

local function build(): { [string]: Shape }
	local orange = { 255, 160, 80 }
	local brown = { 175, 115, 70 }
	local pink = { 255, 170, 205 }
	local shark = { 100, 145, 205 }
	local red = { 225, 60, 60 }

	local kittenEyeL, kittenEyeR = eyes(0.28, 2.0, -0.88, 0.25)
	local bearEyeL, bearEyeR = eyes(0.25, 2.05, -0.58, 0.2)
	local slimeEyeL, slimeEyeR = eyes(0.3, 1.42, -0.72, 0.2)
	local squishyEyeL, squishyEyeR = eyes(0.35, 0.95, -0.9, 0.2)
	local sharkEyeL, sharkEyeR = eyes(0.45, 1.2, -0.85, 0.22)

	return {
		Kitten = {
			p("Ball", { 1.6, 1.6, 1.6 }, { 0, 0.8, 0.1 }, orange),
			p("Ball", { 1.3, 1.3, 1.3 }, { 0, 1.9, -0.3 }, orange),
			p("Wedge", { 0.15, 0.5, 0.45 }, { -0.38, 2.65, -0.3 }, orange, { rot = { 0, 90, 0 } }),
			p("Wedge", { 0.15, 0.5, 0.45 }, { 0.38, 2.65, -0.3 }, orange, { rot = { 0, -90, 0 } }),
			kittenEyeL,
			kittenEyeR,
			p("Cylinder", { 1.2, 0.3, 0.3 }, { 0.3, 1.0, 0.9 }, orange, { rot = { 0, 60, 60 } }),
		},
		Plushie = {
			p("Ball", { 1.5, 1.5, 1.5 }, { 0, 0.75, 0 }, brown),
			p("Ball", { 1.3, 1.3, 1.3 }, { 0, 1.9, 0 }, brown),
			p("Ball", { 0.5, 0.5, 0.5 }, { -0.5, 2.45, 0 }, brown),
			p("Ball", { 0.5, 0.5, 0.5 }, { 0.5, 2.45, 0 }, brown),
			p("Ball", { 0.55, 0.55, 0.55 }, { 0, 1.75, -0.55 }, { 235, 200, 160 }),
			bearEyeL,
			bearEyeR,
		},
		BubbleTea = {
			column(1.8, 1.3, { 0, 0.9, 0 }, { 215, 175, 135 }, { transparency = 0.3 }),
			column(0.15, 1.4, { 0, 1.87, 0 }, { 255, 235, 245 }),
			p("Cylinder", { 1.3, 0.2, 0.2 }, { 0.2, 2.35, 0 }, { 255, 120, 170 }, { rot = { 0, 0, 80 } }),
			p("Ball", { 0.35, 0.35, 0.35 }, { -0.3, 0.25, -0.2 }, BLACK),
			p("Ball", { 0.35, 0.35, 0.35 }, { 0.3, 0.25, -0.15 }, BLACK),
			p("Ball", { 0.35, 0.35, 0.35 }, { 0, 0.25, 0.3 }, BLACK),
		},
		Slime = {
			p("Ellipsoid", { 2.2, 1.1, 2.2 }, { 0, 0.55, 0 }, { 110, 220, 90 }, { transparency = 0.15 }),
			p("Ellipsoid", { 1.3, 0.9, 1.3 }, { 0, 1.1, 0 }, { 110, 220, 90 }, { transparency = 0.15 }),
			p("Ball", { 0.45, 0.45, 0.45 }, { -0.3, 1.4, -0.55 }, WHITE),
			p("Ball", { 0.45, 0.45, 0.45 }, { 0.3, 1.4, -0.55 }, WHITE),
			slimeEyeL,
			slimeEyeR,
		},
		Squishy = {
			p("Ellipsoid", { 2, 1.4, 2 }, { 0, 0.7, 0 }, pink),
			p("Ellipsoid", { 0.6, 0.4, 0.6 }, { 0, 1.45, 0 }, { 255, 140, 185 }),
			squishyEyeL,
			squishyEyeR,
			p("Ellipsoid", { 0.35, 0.2, 0.1 }, { -0.6, 0.75, -0.85 }, { 255, 110, 150 }),
			p("Ellipsoid", { 0.35, 0.2, 0.1 }, { 0.6, 0.75, -0.85 }, { 255, 110, 150 }),
			p("Block", { 0.3, 0.08, 0.05 }, { 0, 0.75, -0.97 }, BLACK),
		},
		Glitter = {
			column(1.6, 1.3, { 0, 0.8, 0 }, { 200, 170, 255 }, { material = "Glass", transparency = 0.45 }),
			column(1.0, 1.1, { 0, 0.55, 0 }, { 240, 130, 230 }),
			column(0.3, 1.4, { 0, 1.75, 0 }, { 255, 200, 60 }),
			p(
				"Block",
				{ 0.3, 0.3, 0.3 },
				{ 0.35, 2.15, 0 },
				{ 255, 230, 120 },
				{ rot = { 45, 0, 45 }, material = "Neon" }
			),
			p(
				"Block",
				{ 0.25, 0.25, 0.25 },
				{ -0.3, 2.35, 0.2 },
				{ 255, 150, 240 },
				{ rot = { 45, 0, 45 }, material = "Neon" }
			),
			p(
				"Block",
				{ 0.25, 0.25, 0.25 },
				{ 0, 2.55, -0.2 },
				{ 170, 220, 255 },
				{ rot = { 45, 0, 45 }, material = "Neon" }
			),
		},
		Shark = {
			p("Ellipsoid", { 1.2, 1.1, 2.4 }, { 0, 1.0, 0 }, shark),
			p("Ellipsoid", { 0.9, 0.7, 1.9 }, { 0, 0.8, -0.05 }, { 235, 240, 250 }),
			p("Wedge", { 0.2, 0.8, 0.7 }, { 0, 1.85, 0.2 }, shark),
			p("Wedge", { 0.2, 1.0, 0.6 }, { 0, 1.25, 1.4 }, shark, { rot = { 180, 0, 0 } }),
			p("Wedge", { 0.15, 0.5, 0.6 }, { -0.7, 0.75, -0.2 }, shark, { rot = { 0, 0, 70 } }),
			p("Wedge", { 0.15, 0.5, 0.6 }, { 0.7, 0.75, -0.2 }, shark, { rot = { 0, 0, -70 } }),
			sharkEyeL,
			sharkEyeR,
		},
		Rainbow = {
			disc(0.25, 2.4, { 0, 1.2, 0.15 }, { 235, 70, 80 }),
			disc(0.25, 1.9, { 0, 1.2, 0.05 }, { 255, 200, 60 }),
			disc(0.25, 1.4, { 0, 1.2, -0.05 }, { 100, 210, 110 }),
			disc(0.25, 0.9, { 0, 1.2, -0.15 }, { 90, 150, 255 }),
			p("Ellipsoid", { 3.0, 1.3, 1.0 }, { 0, 0.65, 0 }, WHITE),
			p("Ball", { 0.9, 0.9, 0.9 }, { -1.05, 0.75, -0.25 }, WHITE),
			p("Ball", { 0.9, 0.9, 0.9 }, { 1.05, 0.75, -0.25 }, WHITE),
		},
		DinoEgg = {
			p("Ellipsoid", { 1.6, 2.2, 1.6 }, { 0, 1.1, 0 }, { 190, 230, 160 }),
			p("Ellipsoid", { 0.45, 0.45, 0.15 }, { -0.35, 1.4, -0.72 }, { 110, 170, 90 }),
			p("Ellipsoid", { 0.35, 0.35, 0.15 }, { 0.4, 0.8, -0.72 }, { 110, 170, 90 }),
			p("Ellipsoid", { 0.15, 0.4, 0.4 }, { 0.75, 1.3, 0.1 }, { 110, 170, 90 }),
			p("Ellipsoid", { 0.15, 0.35, 0.35 }, { -0.74, 0.8, 0.2 }, { 110, 170, 90 }),
			p("Block", { 0.45, 0.08, 0.06 }, { 0.15, 1.75, -0.6 }, { 80, 110, 60 }, { rot = { 0, 0, 35 } }),
			p("Block", { 0.4, 0.08, 0.06 }, { 0.45, 1.72, -0.55 }, { 80, 110, 60 }, { rot = { 0, 0, -35 } }),
		},
		Rocket = {
			column(1.6, 0.9, { 0, 1.2, 0 }, WHITE),
			p("Ellipsoid", { 0.9, 1.0, 0.9 }, { 0, 2.0, 0 }, red),
			p("Ball", { 0.4, 0.4, 0.4 }, { 0, 1.5, -0.38 }, { 110, 190, 255 }),
			p("Wedge", { 0.15, 0.7, 0.5 }, { -0.55, 0.65, 0 }, red, { rot = { 0, 90, 0 } }),
			p("Wedge", { 0.15, 0.7, 0.5 }, { 0.55, 0.65, 0 }, red, { rot = { 0, -90, 0 } }),
			p("Wedge", { 0.15, 0.7, 0.5 }, { 0, 0.65, 0.55 }, red, { rot = { 0, 180, 0 } }),
			p("Ellipsoid", { 0.5, 0.6, 0.5 }, { 0, 0.3, 0 }, { 255, 150, 50 }, { material = "Neon" }),
		},
	}
end

Shapes.Ingredients = build()

----------------------------------------------------------------- bounding box math

-- Rotates v like CFrame.Angles(rx, ry, rz) (radians): R = Rx * Ry * Rz.
local function rotate(v: Vec, rx: number, ry: number, rz: number): Vec
	local x, y, z = v[1], v[2], v[3]
	-- Rz
	local cz, sz = math.cos(rz), math.sin(rz)
	x, y = x * cz - y * sz, x * sz + y * cz
	-- Ry
	local cy, sy = math.cos(ry), math.sin(ry)
	x, z = x * cy + z * sy, -x * sy + z * cy
	-- Rx
	local cx, sx = math.cos(rx), math.sin(rx)
	y, z = y * cx - z * sx, y * sx + z * cx
	return { x, y, z }
end
Shapes.rotate = rotate

export type Bounds = { min: Vec, max: Vec, size: Vec }

-- Axis-aligned box around all parts (each part's own box, rotated).
function Shapes.bounds(shape: Shape): Bounds
	local min = { math.huge, math.huge, math.huge }
	local max = { -math.huge, -math.huge, -math.huge }
	for _, part in shape do
		local r = part.rot or { 0, 0, 0 }
		local rx, ry, rz = math.rad(r[1]), math.rad(r[2]), math.rad(r[3])
		local hx, hy, hz = part.size[1] / 2, part.size[2] / 2, part.size[3] / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local c = rotate({ sx * hx, sy * hy, sz * hz }, rx, ry, rz)
					for axis = 1, 3 do
						local value = part.pos[axis] + c[axis]
						min[axis] = math.min(min[axis], value)
						max[axis] = math.max(max[axis], value)
					end
				end
			end
		end
	end
	return { min = min, max = max, size = { max[1] - min[1], max[2] - min[2], max[3] - min[3] } }
end

function Shapes.largestSide(shape: Shape): number
	local size = Shapes.bounds(shape).size
	return math.max(size[1], size[2], size[3])
end

return Shapes
