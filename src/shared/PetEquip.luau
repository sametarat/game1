--!strict
-- Pet equipping rules shared by the server (auto-equip) and the client (result card button).
-- Pure, tested with Lune.

local Catalog = if script then require(script.Parent.Catalog) else require("./Catalog")

local PetEquip = {}

-- A real pet (not the Gloop blob from a failed mix).
function PetEquip.isPet(resultId: unknown): boolean
	if not Catalog.isResult(resultId) or resultId == Catalog.GLOOP then
		return false
	end
	return Catalog.Results[resultId :: string].kind == "Pet"
end

-- True if the collection holds at least one real pet.
function PetEquip.ownsPet(collection: { [string]: number }): boolean
	for id, count in collection do
		if count > 0 and PetEquip.isPet(id) then
			return true
		end
	end
	return false
end

-- A new pet goes into the Follower slot by itself when that slot is empty (so the first pet
-- always shows up right away; G12a).
function PetEquip.shouldAutoEquip(resultId: string, followerEmpty: boolean): boolean
	return followerEmpty and PetEquip.isPet(resultId)
end

-- Which equip button the result card shows (Shared.Strings key), or nil for none. The card
-- also lights the fitting slot (Follower for pets, Hand for gear).
--   * Gloop, auto-equipped, or already worn in its slot: none;
--   * a pet: "Equip" (take it along);
--   * gear: "Wear it now!".
function PetEquip.cardButton(resultId: string, autoEquipped: boolean, wornInSlot: string?): string?
	if resultId == Catalog.GLOOP or autoEquipped or wornInSlot == resultId or not Catalog.isResult(resultId) then
		return nil
	end
	if PetEquip.isPet(resultId) then
		return "result.equipPet"
	end
	return if Catalog.Results[resultId].kind == "Gear" then "result.equipNow" else nil
end

return PetEquip
