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
WinterLook.SNOW = { 238, 244, 255 }
WinterLook.SNOW_SHADE = { 214, 226, 250 } -- caps and snowmen: a touch bluer than the ground

-- Three small snowmen around the cauldron, on the diagonals (the paths run along the axes),
-- each facing the cauldron. The fourth diagonal stays free.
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
		-- Yaw that turns the snowman's front (-Z) towards the cauldron at (0, 0).
		table.insert(list, { x = x, z = z, facing = math.atan2(x, z) })
	end
	return list
end

-- Snowfall around the camera: particles per second.
WinterLook.SNOW_RATE = { desktop = 60, touch = 30, reduced = 12 }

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
WinterLook.SNOWMAN_PARTS = 7 -- 3 balls, hat brim + top, carrot nose, scarf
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
