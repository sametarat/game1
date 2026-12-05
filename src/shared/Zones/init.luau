--!strict
-- All zone definitions, one file per zone in this folder (Volcano.luau, Ocean.luau, ...).
-- Adding a zone = adding a file: the map layout, skies, ambience, Hidden Discovery Spots and the
-- zone names all read from here. Pure data, no Roblox APIs; tested with Lune.

export type SecretDef = {
	id: string, -- special element id (Shared.Catalog, secret = true)
	spots: { { number } }?, -- zone-local (s, f) candidates
	onCloudSteps: boolean?, -- or: on top of MapLayout.CLOUD_STEPS
}

export type ZoneDef = {
	id: string,
	order: number,
	names: { [string]: string }, -- language -> name
	direction: { number },
	ingredients: { string },
	floorColor: { number },
	floorMaterial: string,
	market: boolean?,
	sky: { [string]: any }, -- Shared.ZoneSky theme
	ambience: { ids: { string }, speed: number?, volume: number? }, -- volume: base level (<= AMBIENCE.maxVolume)
	secrets: { SecretDef },
	model: string, -- Studio model name in ReplicatedStorage.Assets.Models
}

local Zones = {}

local list: { ZoneDef } = {}
if script then
	for _, child in script:GetChildren() do
		if child:IsA("ModuleScript") then
			table.insert(list, (require :: any)(child))
		end
	end
else
	-- Lune tests: the files next to this one.
	local fs = (require :: any)("@lune/fs")
	for _, name in fs.readDir("src/shared/Zones") do
		local base = string.match(name, "^(.+)%.luau$")
		if base and base ~= "init" then
			table.insert(list, (require :: any)("@self/" .. base))
		end
	end
end
table.sort(list, function(a, b)
	return a.order < b.order
end)

local seenIds, seenOrders = {}, {}
for _, zone in list do
	assert(not seenIds[zone.id], "two zones are called " .. zone.id)
	assert(not seenOrders[zone.order], "two zones have order " .. zone.order)
	seenIds[zone.id] = true
	seenOrders[zone.order] = true
end

-- Zone definitions sorted by `order`.
Zones.list = list

function Zones.get(id: string): ZoneDef?
	for _, zone in list do
		if zone.id == id then
			return zone
		end
	end
	return nil
end

return Zones
