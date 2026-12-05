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
		return type(savedData) == "table"
			and type(savedData.purchases) == "table"
			and table.find(savedData.purchases, purchaseId) ~= nil
	end, SAVE_TIMEOUT)
	return if saved then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Quick Cauldron: Roblox's answer (cached) or the flag saved in the profile.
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
	if ok and owns then
		passCache[player] = true
		local data = DataService.getData(player)
		if data and not data.quickBrew then
			data.quickBrew = true
		end
		callbacks.onQuickBrew(player)
	end
end

function Monetization.start(cb: Callbacks)
	callbacks = cb
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased and passId ~= 0 and passId == Config.GamePassIds[Products.QUICK_BREW.id] then
			passCache[player] = true
			local data = DataService.getData(player)
			if data then
				data.quickBrew = true
			end
			Analytics.purchase(player, Products.QUICK_BREW.id, Products.QUICK_BREW.price)
			callbacks.onQuickBrew(player)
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
