--!strict
-- What each boutique item looks like on a character, as plain data (G12). Pure, tested with
-- Lune (G8 brightness limits, particle budget); Shared.Cosmetics turns it into instances.
-- No meshes: simple parts, particles and trails, so nothing can fail to load.

local Products = if script then require(script.Parent.Products) else require("./Products")

local CosmeticLooks = {}

CosmeticLooks.MAX_EMISSION = 0.5 -- G8: particle/trail LightEmission
CosmeticLooks.MAX_RATE = 8 -- particles per second per aura (mobile)
CosmeticLooks.FAR_DISTANCE = 60 -- studs: other players' auras/trails beyond this are thinned out
CosmeticLooks.FAR_FACTOR = 0.25 -- rate multiplier beyond FAR_DISTANCE or with "reduce effects"

local TEXTURES = {
	stars = "rbxasset://textures/particles/sparkles_main.dds",
	glow = "rbxasset://textures/particles/smoke_main.dds",
	bubbles = "rbxasset://textures/particles/smoke_main.dds",
	plain = "rbxasset://textures/particles/smoke_main.dds",
	drips = "rbxasset://textures/particles/smoke_main.dds",
	confetti = "rbxasset://textures/particles/sparkles_main.dds",
	rainbow = "rbxasset://textures/particles/sparkles_main.dds",
}

export type PartSpec = {
	name: string,
	shape: string, -- "Block" | "Ball" | "Cylinder"
	size: { number },
	offset: { number }, -- from the attach point (studs)
	rotation: { number }?, -- degrees
	color: { number },
	material: string?,
}
export type EmitterSpec = {
	texture: string,
	colors: { { number } },
	rate: number,
	lifetime: { number },
	speed: { number },
	size: number,
	lightEmission: number,
}
export type TrailSpec = {
	colors: { { number } },
	lifetime: number,
	width: number,
	lightEmission: number,
}
export type Look = {
	attachTo: string, -- "Head" | "Torso" | "Root"
	parts: { PartSpec },
	emitter: EmitterSpec?,
	trail: TrailSpec?,
}

local function hat(style: string, c: { { number } }): { PartSpec }
	local a, b = c[1], c[2] or c[1]
	if style == "wizard" then
		return {
			{
				name = "Brim",
				shape = "Cylinder",
				size = { 0.2, 2.4, 2.4 },
				offset = { 0, 0.1, 0 },
				rotation = { 0, 0, 90 },
				color = a,
			},
			{
				name = "Cone1",
				shape = "Cylinder",
				size = { 0.8, 1.4, 1.4 },
				offset = { 0, 0.6, 0 },
				rotation = { 0, 0, 90 },
				color = a,
			},
			{
				name = "Cone2",
				shape = "Cylinder",
				size = { 0.7, 0.9, 0.9 },
				offset = { 0, 1.3, 0 },
				rotation = { 0, 0, 90 },
				color = a,
			},
			{ name = "Tip", shape = "Ball", size = { 0.45, 0.45, 0.45 }, offset = { 0.1, 1.8, 0 }, color = b },
		}
	elseif style == "crown" then
		local list: { PartSpec } = {
			{
				name = "Band",
				shape = "Cylinder",
				size = { 0.5, 1.5, 1.5 },
				offset = { 0, 0.25, 0 },
				rotation = { 0, 0, 90 },
				color = a,
			},
		}
		for i = 0, 3 do
			local angle = math.rad(i * 90)
			table.insert(list, {
				name = "Gem" .. i,
				shape = "Ball",
				size = { 0.35, 0.35, 0.35 },
				offset = { math.cos(angle) * 0.7, 0.6, math.sin(angle) * 0.7 },
				color = b,
			})
		end
		return list
	elseif style == "cap" then
		return {
			{ name = "Top", shape = "Ball", size = { 1.5, 0.8, 1.5 }, offset = { 0, 0.2, 0 }, color = a },
			{ name = "Peak", shape = "Block", size = { 1.1, 0.12, 0.7 }, offset = { 0, 0.05, -0.85 }, color = a },
		}
	elseif style == "beanie" then
		-- A knitted winter hat: dome, a rolled band and a pompom (G18f).
		return {
			{ name = "Top", shape = "Ball", size = { 1.6, 1.1, 1.6 }, offset = { 0, 0.3, 0 }, color = a },
			{
				name = "Band",
				shape = "Cylinder",
				size = { 0.4, 1.7, 1.7 },
				offset = { 0, -0.05, 0 },
				rotation = { 0, 0, 90 },
				color = b,
			},
			{ name = "Pompom", shape = "Ball", size = { 0.6, 0.6, 0.6 }, offset = { 0, 0.95, 0 }, color = b },
		}
	elseif style == "wide" then
		return {
			{
				name = "Brim",
				shape = "Cylinder",
				size = { 0.15, 2.6, 2.6 },
				offset = { 0, 0.1, 0 },
				rotation = { 0, 0, 90 },
				color = a,
			},
			{
				name = "Crown",
				shape = "Cylinder",
				size = { 0.7, 1.3, 1.3 },
				offset = { 0, 0.45, 0 },
				rotation = { 0, 0, 90 },
				color = a,
			},
		}
	end
	-- "blob": a wobbly slime dome with a drop on top.
	return {
		{
			name = "Dome",
			shape = "Ball",
			size = { 1.6, 1, 1.6 },
			offset = { 0, 0.3, 0 },
			color = a,
			material = "Glass",
		},
		{
			name = "Drop",
			shape = "Ball",
			size = { 0.5, 0.6, 0.5 },
			offset = { 0, 0.9, 0 },
			color = b,
			material = "Glass",
		},
	}
end

local function cape(c: { { number } }): { PartSpec }
	local list: { PartSpec } = {
		{
			name = "Cape",
			shape = "Block",
			size = { 2.2, 3.2, 0.15 },
			offset = { 0, -0.6, 0.65 },
			rotation = { -8, 0, 0 },
			color = c[1],
			material = "Fabric",
		},
	}
	if c[2] then
		table.insert(list, {
			name = "Trim",
			shape = "Block",
			size = { 2.25, 0.3, 0.18 },
			offset = { 0, -2.1, 0.86 },
			rotation = { -8, 0, 0 },
			color = c[2],
			material = "Fabric",
		})
	end
	return list
end

-- The look of item `id`, or nil (unknown, or a Mix Effect: those show at the cauldron).
function CosmeticLooks.get(id: string): Look?
	local item = Products.get(id)
	if not item then
		return nil
	end
	local colors, style = item.look.colors, item.look.style
	if item.slot == "Hat" then
		return { attachTo = "Head", parts = hat(style, colors) }
	elseif item.slot == "Back" then
		return { attachTo = "Torso", parts = cape(colors) }
	elseif item.slot == "Aura" then
		return {
			attachTo = "Root",
			parts = {},
			emitter = {
				texture = TEXTURES[style] or TEXTURES.plain,
				colors = colors,
				rate = if style == "plain" then 4 else 6,
				lifetime = { 1, 1.6 },
				speed = { 0.3, 0.8 },
				size = if style == "stars" then 0.35 else 0.5,
				lightEmission = 0.3,
			},
		}
	elseif item.slot == "Trail" then
		return {
			attachTo = "Root",
			parts = {},
			trail = { colors = colors, lifetime = 0.6, width = 1, lightEmission = if style == "plain" then 0 else 0.3 },
		}
	end
	return nil
end

-- Colours and style of a Mix Effect (cauldron burst), or nil for the normal burst.
function CosmeticLooks.mixEffect(id: unknown): { colors: { { number } }, texture: string }?
	local item = Products.get(id)
	if not item or item.slot ~= "MixEffect" then
		return nil
	end
	return { colors = item.look.colors, texture = TEXTURES[item.look.style] or TEXTURES.confetti }
end

-- The set whose 5 pieces are all worn, or nil: those pieces glow together (visual only).
function CosmeticLooks.fullSet(wearing: { [string]: string }): string?
	for _, set in Products.SETS do
		local all = true
		for _, item in Products.setItems(set) do
			if wearing[item.slot] ~= item.id then
				all = false
				break
			end
		end
		if all then
			return set
		end
	end
	return nil
end

-- Emitter rate for someone else's aura (or any aura when "reduce effects" is on).
function CosmeticLooks.rateFor(base: number, distance: number, reduceEffects: boolean): number
	if reduceEffects or distance > CosmeticLooks.FAR_DISTANCE then
		return base * CosmeticLooks.FAR_FACTOR
	end
	return base
end

return CosmeticLooks
