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

-- The player's very first pet is equipped by itself (it appears beside them right away).
-- `hadPet` is whether they owned a pet before this result was granted.
function PetEquip.shouldAutoEquip(resultId: string, hadPet: boolean): boolean
	return not hadPet and PetEquip.isPet(resultId)
end

-- Which equip button the result card shows (Shared.Strings key), or nil for none.
--   * auto-equipped or already equipped: none;
--   * a pet: "Equip" (take it along);
--   * a Mystery Egg result that is gear: "Wear it now!".
function PetEquip.cardButton(resultId: string, autoEquipped: boolean, equippedId: string?, fromEgg: boolean): string?
	if resultId == Catalog.GLOOP or autoEquipped or equippedId == resultId or not Catalog.isResult(resultId) then
		return nil
	end
	if PetEquip.isPet(resultId) then
		return "result.equipPet"
	end
	return if fromEgg then "result.equipNow" else nil
end

return PetEquip
