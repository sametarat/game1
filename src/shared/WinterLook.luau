--!strict
-- Winter Mix look (G18b) as pure data and maths, tested with Lune: snow ground colours, where
-- the three little snowmen stand, how much snow falls, the light strings and the part budget.
-- Server.WinterDecor builds the world part into MixWorld.Events.WinterMix (gone when the event
-- ends); Client.WinterView makes the snowfall, the aurora and the winter sky.

local MapLayout = if script then require(script.Parent.MapLayout) else require("./MapLayout")

local WinterLook = {}

WinterLook.EVENT = "WinterMix"

-- Grass of the island and islets turns to snow; the original colour is kept to restore it.
WinterLook.GRASS = { 123, 214, 107 }
-- A shade under white (GORSEL.md: big white surfaces stay one step darker, no glare).
WinterLook.SNOW = { 218, 228, 242 }
WinterLook.SNOW_SHADE = { 196, 210, 238 } -- caps and snowmen: a touch bluer than the ground

-- Three small snowmen around the cauldron, on the diagonals (the paths run along the axes),
-- each facing outwards (players arriving see their faces). The fourth diagonal stays free
-- (the daily gift box).
WinterLook.SNOWMAN_RADIUS = 1.6 -- footprint
WinterLook.SNOWMAN_HEIGHT = 5
WinterLook.SNOWMAN_DISTANCE = 11
WinterLook.SNOWMAN_ANGLES = { 45, 135, 225 }

export type Spot = { x: number, z: number, facing: number }

function WinterLook.snowmen(): { Spot }
	local list = {}
	for _, degrees in WinterLook.SNOWMAN_ANGLES do
		local a = math.rad(degrees)
		local x, z = math.cos(a) * WinterLook.SNOWMAN_DISTANCE, math.sin(a) * WinterLook.SNOWMAN_DISTANCE
		-- Yaw that turns the snowman's front (-Z) away from the cauldron at (0, 0).
		table.insert(list, { x = x, z = z, facing = math.atan2(x, z) + math.pi })
	end
	return list
end

-- Kar Dede (G18d): the giant snowman next to the tree, between it and the cauldron, facing the
-- plaza. Footprint of the bottom ball at scale 1 (G18j makes him grow upwards).
-- Beside the tree on the billboard's side (user decision "C", 2026-12-05): from the billboard
-- watchers the Ocean gate stays open, from the cauldron the tree's lower tiers stay open, and he is
-- within 15 studs of the plaza edge (tests/KarDedeSight.luau checks all three at every height).
WinterLook.KAR_DEDE = { 21, -30 }
WinterLook.KAR_DEDE_RADIUS = 4.5
WinterLook.KAR_DEDE_HEIGHT = 25

-- Snow piles (G18e): three per zone, in zone-local (s, f) spots clear of ingredient spawns, egg
-- and secret spots and decor (tests/winterlook.spec). Touching one scatters it for you only:
-- a Snowflake drops and your snowballs refill. Each pile again after PILE_COOLDOWN seconds.
WinterLook.SNOW_PILES = {
	Volcano = { { -12, 3 }, { 12, 3 }, { 6, -10 } },
	Ocean = { { 14, -1 }, { -14, 3 }, { 11, -16 } },
	ToyMarket = { { -11, 1 }, { 11, 1 }, { 10, -16 } },
	SlimeLab = { { -14, -1 }, { 14, -1 }, { 11, -16 } },
} :: { [string]: { { number } } }
WinterLook.PILE_COOLDOWN = 45
WinterLook.PILE_PARTS = 2
WinterLook.MAX_SNOWBALLS = 5 -- refilled at a pile
WinterLook.THROW_RANGE = 60

export type Pile = { id: number, zoneIndex: number, x: number, z: number }

-- Every pile with a stable id (1..), in zone order.
function WinterLook.snowPiles(): { Pile }
	local list = {}
	for zoneIndex, zone in MapLayout.Zones do
		local spots: { { number } } = WinterLook.SNOW_PILES[zone.id] or {}
		for _, spot in spots do
			local x, z = MapLayout.toWorld(zoneIndex, spot[1], spot[2])
			table.insert(list, { id = #list + 1, zoneIndex = zoneIndex, x = x, z = z })
		end
	end
	return list
end

-- May this player take from this pile now? `last` is when they last did (nil: never).
function WinterLook.canCollect(last: number?, now: number): boolean
	return last == nil or now - last >= WinterLook.PILE_COOLDOWN
end

-- Is `direction` a sane throw (a finite, non-zero vector)? Returns the unit vector.
function WinterLook.throwDirection(x: unknown, y: unknown, z: unknown): (number?, number?, number?)
	if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		return nil, nil, nil
	end
	local length = math.sqrt(x * x + y * y + z * z)
	if length ~= length or length < 1e-3 or length == math.huge then
		return nil, nil, nil
	end
	return x / length, y / length, z / length
end

-- Hidden Carrots and Coal (G18j): two spots per zone near its edge (zone-local s, f), one
-- Carrot and one Coal in each zone. Small, no glow until you are close; per-player refill is long.
WinterLook.WINTER_SECRETS = {
	Volcano = { { -7, -13, "Carrot" }, { 5, 12, "Coal" } },
	Ocean = { { -8, -14, "Coal" }, { -6, 12, "Carrot" } },
	ToyMarket = { { -16, 9, "Carrot" }, { 16, 9, "Coal" } }, -- not right by the spawn (G18h)
	SlimeLab = { { -15, 11, "Coal" }, { 15, 11, "Carrot" } },
} :: { [string]: { { any } } }
WinterLook.SECRET_COOLDOWN = 600 -- seconds before the same spot gives you another one
WinterLook.SECRET_GLOW = 14 -- studs: sparkles show this close
WinterLook.SECRET_HINT = 26 -- studs: a short "warm" hint sound when you come this close

export type Secret = { id: number, zoneIndex: number, x: number, z: number, item: string }

function WinterLook.winterSecrets(): { Secret }
	local list = {}
	for zoneIndex, zone in MapLayout.Zones do
		local spots: { { any } } = WinterLook.WINTER_SECRETS[zone.id] or {}
		for _, spot in spots do
			local x, z = MapLayout.toWorld(zoneIndex, spot[1], spot[2])
			table.insert(list, { id = #list + 1, zoneIndex = zoneIndex, x = x, z = z, item = spot[3] })
		end
	end
	return list
end

-- Rolling a snowball (G18j): while you carry snowballs, walking on the ground grows the one in
-- front of your feet. The server counts the distance (capped per tick, so teleports and speed
-- hacks do not help) and publishes the size; clients draw it. A giant ball slows you down.
WinterLook.ROLL = {
	{ name = "small", distance = 0, diameter = 1.2, points = 1 },
	{ name = "medium", distance = 40, diameter = 2.4, points = 2 },
	{ name = "giant", distance = 120, diameter = 4.2, points = 4 },
}
WinterLook.ROLL_TICK = 0.5 -- seconds between server measurements
WinterLook.GIANT_WALKSPEED = 11 -- (default 16): pushing a giant snowball is slow
WinterLook.WALKSPEED = 16

-- Adds one measured step to the rolled distance: at most what walking speed allows in `dt`.
function WinterLook.rollStep(distance: number, moved: number, dt: number, walkSpeed: number): number
	if moved ~= moved or moved <= 0 then
		return distance
	end
	return distance + math.min(moved, walkSpeed * dt * 1.25)
end

-- Size index (1 small, 2 medium, 3 giant) for a rolled distance.
function WinterLook.rollSize(distance: number): number
	local size = 1
	for i, step in WinterLook.ROLL do
		if distance >= step.distance then
			size = i
		end
	end
	return size
end

-- Snowfall around the camera: particles per second.
WinterLook.SNOW_RATE = { desktop = 60, touch = 40, reduced = 12 }

function WinterLook.snowRate(touch: boolean, reduceEffects: boolean): number
	if reduceEffects then
		return WinterLook.SNOW_RATE.reduced
	end
	return if touch then WinterLook.SNOW_RATE.touch else WinterLook.SNOW_RATE.desktop
end

-- Light strings (Beams, no parts) along the shop and boutique awnings, in the kit colours.
WinterLook.LIGHT_COLORS = { { 255, 200, 61 }, { 255, 143, 199 }, { 76, 255, 138 }, { 76, 141, 255 } }
WinterLook.LIGHT_SEGMENTS = 9 -- bulbs per string (Beam texture repeats)

-- Parts the winter look may add (G8 budget): 3 snowmen, caps on roofs and trees.
WinterLook.SNOWMAN_PARTS = 9 -- 3 balls, 2 eyes, hat brim + top, carrot nose, scarf
WinterLook.MAX_PARTS = 45

function WinterLook.partCount(trees: number, roofs: number): number
	return #WinterLook.SNOWMAN_ANGLES * WinterLook.SNOWMAN_PARTS + trees + roofs
end

-- Trees that get a snow cap (every decor tree).
function WinterLook.trees(): { { number } }
	local list = {}
	for _, d in MapLayout.getDecor() do
		if d.name == "Tree" then
			table.insert(list, { d.x, d.z })
		end
	end
	return list
end

-- Aurora ribbons high above the plaza (client Beams): centre height, length, colours.
WinterLook.AURORA = {
	height = 120,
	length = 240,
	bands = 3,
	colors = { { 120, 255, 200 }, { 155, 92, 255 } },
	transparency = 0.75, -- faint: a hint of light, not a show
}

return WinterLook
