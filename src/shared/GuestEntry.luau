--!strict
-- Guest entry (G16b): a player who stands near a friend who has a zone open may walk into that
-- zone as a guest. Guests look around but never collect, buy or mix with that zone's things:
-- the server's ingredient checks (Progression.isIngredientOpen) stay as they are. Pure, tested
-- with Lune; Server.GuestService runs it twice a second and publishes the result.

local Progression = if script then require(script.Parent.Progression) else require("./Progression")

local GuestEntry = {}

-- Guest status starts within Progression.GUEST_RANGE of the friend and ends only past
-- LEAVE_RANGE, so a guest who wanders a few steps away is not shut out at once.
GuestEntry.LEAVE_RANGE = 45

export type Other = {
	x: number,
	z: number,
	unlocked: { [string]: boolean },
	friend: boolean, -- Roblox friend, or the player this one followed into the server
}

-- The zones locked for this player that a nearby friend has open. `current` (the guest zones
-- so far) gets the longer leave range.
function GuestEntry.zones(
	unlocked: { [string]: boolean },
	x: number,
	z: number,
	others: { Other },
	current: { [string]: boolean }?
): { [string]: boolean }
	local set = {}
	for zone in Progression.ZONE_UNLOCKS do
		if not Progression.isZoneOpen(unlocked, zone) then
			local range = if current and current[zone] then GuestEntry.LEAVE_RANGE else Progression.GUEST_RANGE
			for _, other in others do
				if other.friend and other.unlocked[zone] == true then
					local dx, dz = other.x - x, other.z - z
					if dx * dx + dz * dz <= range * range then
						set[zone] = true
						break
					end
				end
			end
		end
	end
	return set
end

-- The attribute form ("Ocean,Volcano", sorted) and back. Unknown names are dropped.
function GuestEntry.encode(set: { [string]: boolean }): string
	local list = {}
	for zone in set do
		table.insert(list, zone)
	end
	table.sort(list)
	return table.concat(list, ",")
end

function GuestEntry.decode(text: unknown): { [string]: boolean }
	local set = {}
	if type(text) == "string" then
		for zone in string.gmatch(text, "[^,]+") do
			if Progression.ZONE_UNLOCKS[zone] ~= nil then
				set[zone] = true
			end
		end
	end
	return set
end

return GuestEntry
