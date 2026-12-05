--!strict
-- MarketplaceService.ProcessReceipt rules (G12). Pure, tested with Lune; Server.Monetization
-- does the Roblox calls. The order that makes a receipt idempotent and safe:
--   1. the player is not here or their data is not loaded -> NotProcessedYet (Roblox retries);
--   2. unknown product id -> NotProcessedYet (logged; never granted, never lost);
--   3. PurchaseId already in the profile -> do not grant again;
--      otherwise grant and record the PurchaseId in the same step;
--   4. PurchaseGranted only once the saved profile contains the PurchaseId; else NotProcessedYet.

local PlayerData = if script then require(script.Parent.PlayerData) else require("./PlayerData")
local Products: typeof(require(game.ReplicatedStorage.Shared.Products)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Products)
	else (require :: any)("../shared/Products")

local Receipts = {}

-- The Config.ProductIds key for a Roblox product id, or nil (0 means "not created", never matches).
function Receipts.keyFor(productIds: { [string]: number }, productId: number): string?
	if type(productId) ~= "number" or productId == 0 then
		return nil
	end
	for key, id in productIds do
		if id == productId then
			return key
		end
	end
	return nil
end

-- Steps 1-3 on the live data. Returns (granted now?, error code). "granted now" is false for a
-- receipt that was already processed (a retry): the item was given the first time.
function Receipts.apply(data: any, key: string?, purchaseId: string): (boolean, string?)
	if not data then
		return false, "NotLoaded"
	end
	if not key then
		return false, "UnknownProduct"
	end
	if PlayerData.isPurchaseProcessed(data, purchaseId) then
		return false, nil
	end
	local ok, err = PlayerData.grantProduct(data, key)
	if not ok then
		return false, err
	end
	PlayerData.recordPurchase(data, purchaseId)
	return true, nil
end

-- Step 4: Roblox gets PurchaseGranted only when this is true for the last saved copy of the
-- profile (Server.Monetization waits for it with DataService.saveAndWait).
function Receipts.isSaved(savedData: unknown, purchaseId: string): boolean
	if type(savedData) ~= "table" then
		return false
	end
	local purchases = (savedData :: any).purchases
	return type(purchases) == "table" and table.find(purchases, purchaseId) ~= nil
end

-- True if a paid product gives nothing new (every piece already owned): logged, so a double
-- payment from a stale screen can be found and refunded by hand.
function Receipts.givesNothingNew(data: any, key: string): boolean
	local set = string.match(key, "^(%a+)Set$")
	if set then
		for _, item in Products.setItems(set) do
			if not data.owned[item.id] then
				return false
			end
		end
		return #Products.setItems(set) > 0
	end
	local item = Products.get(key)
	return item ~= nil and data.owned[item.id] == true
end

return Receipts
