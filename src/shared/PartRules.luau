--!strict
-- Physics and render settings for the static map parts (docs/RAPOR.md, 7c). Pure, tested with
-- Lune; Server.MapBuilder applies it to every part it built.
--   * Anchored: always (nothing on the map moves by physics).
--   * CanTouch: never (no map part uses Touched; saves collision events).
--   * CastShadow: only solid, sizeable things standing on the island. Small decor, see-through
--     parts, the ground itself and everything far away (sky, islets, waterfalls) cast none.
--   * CanCollide: off for things nobody can reach (sky landmarks, islets, the balloon).
--   * CanQuery: follows CanCollide (raycasts skip what you cannot stand on or bump into).
-- The rules are for DECOR ONLY (PartRules.isDecor): spawn points, anything carrying a prompt or
-- a click/touch detector, collectables, hidden spots, the shop, the Mix Computer, the cauldron
-- and the player spawn keep the settings they were built with.

local PartRules = {}

PartRules.SMALL = 3 -- studs: parts no bigger than this cast no shadow

-- Folders of unreachable scenery.
local FAR_FOLDERS = { SkyLandmarks = true, HotAirBalloon = true }
-- Unreachable named parts outside those folders.
local FAR_NAMES = { Islet = true, IsletRock = true, Waterfall = true, Cloud = true }
-- Ground and flat things: walkable, but their shadow only falls into the void below.
local GROUND_NAMES = {
	IslandTop = true,
	IslandRock1 = true,
	IslandRock2 = true,
	Plaza = true,
	ShopFloor = true,
	PlayerSpawn = true,
	LavaPool = true,
	CauldronLiquid = true,
}

-- Interactive things, by name and by folder; never touched by the rules.
PartRules.INTERACTIVE_NAMES = {
	Shop = true,
	MixComputer = true,
	Cauldron = true,
	CauldronLiquid = true,
	PlayerSpawn = true,
	DisplayAnchor = true,
	DisplayTable = true,
} :: { [string]: boolean }
PartRules.INTERACTIVE_FOLDERS = {
	IngredientSpawns = true,
	SecretSpots = true,
	ShopDisplays = true,
} :: { [string]: boolean }

export type Kind = {
	name: string,
	folders: { string }, -- names of every ancestor up to the map root
	className: string,
	hasInteraction: boolean, -- has a ProximityPrompt / ClickDetector / TouchTransmitter inside
	hasAttributes: boolean, -- carries game attributes (SpawnId, Ingredient, DisplayIngredient, ...)
}

-- True only for plain decor; everything a player can use or collect is left alone.
function PartRules.isDecor(kind: Kind): boolean
	if kind.className == "SpawnLocation" or kind.hasInteraction or kind.hasAttributes then
		return false
	end
	if PartRules.INTERACTIVE_NAMES[kind.name] then
		return false
	end
	for _, folder in kind.folders do
		if PartRules.INTERACTIVE_FOLDERS[folder] or PartRules.INTERACTIVE_NAMES[folder] then
			return false
		end
	end
	return true
end

export type PartInfo = {
	name: string,
	folder: string, -- the parent's name
	maxSize: number, -- largest side in studs
	transparency: number,
	canCollide: boolean,
}

export type Settings = {
	anchored: boolean,
	canTouch: boolean,
	castShadow: boolean,
	canCollide: boolean,
	canQuery: boolean,
}

local function isGround(name: string): boolean
	return GROUND_NAMES[name] == true or string.match(name, "Floor$") ~= nil or string.match(name, "Path$") ~= nil
end

function PartRules.settingsFor(info: PartInfo): Settings
	local far = FAR_FOLDERS[info.folder] == true or FAR_NAMES[info.name] == true
	local canCollide = info.canCollide and not far
	local castShadow = not far
		and not isGround(info.name)
		and info.transparency < 0.2
		and info.maxSize > PartRules.SMALL
	return {
		anchored = true,
		canTouch = false,
		castShadow = castShadow,
		canCollide = canCollide,
		canQuery = canCollide,
	}
end

return PartRules
