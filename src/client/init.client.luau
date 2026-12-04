--!strict
-- Client entry point: wires remotes to the HUD and world prompts.
-- The client only shows state and sends requests; the server validates everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Hud = require(script.Hud)
local Prompts = require(script.Prompts)

local player = Players.LocalPlayer
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")

local function remote(name: string): RemoteEvent
	return remotesFolder:WaitForChild(name) :: RemoteEvent
end

local R = Config.Remotes
local cauldronPart: BasePart? = nil

local function isNear(part: BasePart?): boolean
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not part or not rootPart then
		return false
	end
	return (rootPart.Position - part.Position).Magnitude <= Config.INTERACT_RANGE + 2
end

local hud
hud = Hud.create({
	onMix = function(slotA: number, slotB: number)
		if not isNear(cauldronPart) then
			hud.notice("Walk to the cauldron to mix!")
			return
		end
		remote(R.Brew):FireServer(slotA, slotB)
	end,
	onBuy = function(ingredientId: string)
		remote(R.BuyIngredient):FireServer(ingredientId)
	end,
	onSell = function(resultId: string)
		remote(R.SellResult):FireServer(resultId)
	end,
	onEquip = function(resultId: string)
		remote(R.Equip):FireServer(resultId)
	end,
})

remote(R.StateUpdate).OnClientEvent:Connect(hud.setState)
remote(R.BrewResult).OnClientEvent:Connect(hud.showResult)
remote(R.Announcement).OnClientEvent:Connect(hud.announce)
remote(R.Notice).OnClientEvent:Connect(hud.notice)

-- The first state may have been sent before we connected; ask again.
remote(R.RequestState):FireServer()

cauldronPart = Prompts.start({
	onCollect = function(spawnId: number)
		remote(R.CollectIngredient):FireServer(spawnId)
	end,
	onCauldron = function()
		hud.tryMix()
	end,
	onShopOpen = hud.openShop,
	onShopClose = hud.closeShop,
})
