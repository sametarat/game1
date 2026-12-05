--!strict
-- Robux purchases (G12, docs/TASARIM.md "Butik ve satışlar"): Developer Product receipts
-- (Shared.Products pieces, sets, the Ingredient Pack) and the Quick Cauldron Game Pass. The
-- receipt rules are in the pure Server.Receipts module; this file only talks to Roblox.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Products = require(ReplicatedStorage.Shared.Products)
local Analytics = require(script.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local PlayerData = require(script.Parent.PlayerData)
local Receipts = require(script.Parent.Receipts)

local Monetization = {}

local SAVE_TIMEOUT = 15 -- seconds to wait for the profile save before answering NotProcessedYet

export type Callbacks = {
	onGranted: (player: Player, key: string) -> (), -- refresh state, visuals, show a notice
	onQuickBrew: (player: Player) -> (),
}

local callbacks: Callbacks
local passCache: { [Player]: boolean } = {}

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receipt.PurchaseId)
	local key = Receipts.keyFor(Config.ProductIds, receipt.ProductId)
	local data = DataService.getData(player)
	if
		data
		and key
		and not PlayerData.isPurchaseProcessed(data, purchaseId)
		and Receipts.givesNothingNew(data, key)
	then
		warn(string.format("[Receipt] user %d paid for %s already owned (purchase %s)", player.UserId, key, purchaseId))
	end
	local grantedNow, err = Receipts.apply(data, key, purchaseId)
	if err then
		warn(string.format("[Receipt] user %d product %s: %s", player.UserId, tostring(receipt.ProductId), err))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if grantedNow then
		Analytics.purchase(player, key :: string, receipt.CurrencySpent or 0)
		task.spawn(callbacks.onGranted, player, key :: string)
	end
	local saved = DataService.saveAndWait(player, function(savedData: any): boolean
		return Receipts.isSaved(savedData, purchaseId)
	end, SAVE_TIMEOUT)
	return if saved then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Quick Cauldron: Roblox's answer this session, or the flag saved in the profile (written only
-- after Roblox confirmed ownership; see checkPass).
function Monetization.hasQuickBrew(player: Player): boolean
	if passCache[player] then
		return true
	end
	local data = DataService.getData(player)
	return data ~= nil and data.quickBrew
end

local function checkPass(player: Player)
	local passId = Config.GamePassIds[Products.QUICK_BREW.id]
	if passId == 0 then
		return
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	if not ok then
		return -- Roblox did not answer: keep what we had
	end
	-- The saved flag follows Roblox's answer, so a refunded or test-only pass does not stick.
	local data = DataService.getData(player)
	if data then
		data.quickBrew = owns == true
	end
	if owns then
		passCache[player] = true
		callbacks.onQuickBrew(player)
	end
end

function Monetization.start(cb: Callbacks)
	callbacks = cb
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased and passId ~= 0 and passId == Config.GamePassIds[Products.QUICK_BREW.id] then
			-- Works at once for this session; the saved flag waits for Roblox's own answer.
			passCache[player] = true
			Analytics.purchase(player, Products.QUICK_BREW.id, Products.QUICK_BREW.price)
			callbacks.onQuickBrew(player)
			task.delay(5, checkPass, player)
		end
	end)
	DataService.onLoaded(function(player)
		checkPass(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		passCache[player] = nil
	end)
end

return Monetization
