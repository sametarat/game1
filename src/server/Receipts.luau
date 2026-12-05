--!strict
-- MarketplaceService.ProcessReceipt rules (G12). Pure, tested with Lune; Server.Monetization
-- does the Roblox calls. The order that makes a receipt idempotent and safe:
--   1. the player is not here or their data is not loaded -> NotProcessedYet (Roblox retries);
--   2. unknown product id -> NotProcessedYet (logged; never granted, never lost);
--   3. PurchaseId already in the profile -> do not grant again;
--      otherwise grant and record the PurchaseId in the same step;
--   4. PurchaseGranted only once the saved profile contains the PurchaseId; else NotProcessedYet.

local PlayerData = if script then require(script.Parent.PlayerData) else require("./PlayerData")

local Receipts = {}

export type Decision = "NotProcessedYet" | "PurchaseGranted"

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

-- Step 4: the answer for Roblox. `savedPurchases` is the purchases list of the last saved copy.
function Receipts.decision(err: string?, savedPurchases: { string }?, purchaseId: string): Decision
	if err then
		return "NotProcessedYet"
	end
	if savedPurchases and table.find(savedPurchases, purchaseId) then
		return "PurchaseGranted"
	end
	return "NotProcessedYet"
end

return Receipts
