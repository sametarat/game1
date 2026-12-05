--!strict
-- Client entry point: wires remotes to the HUD, world prompts, the first-minute guide and the
-- mixing show. The client only shows state and sends requests; the server validates everything
-- and decides every result.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local BillboardView = require(script.BillboardView)
local Cinematic = require(script.Cinematic)
local Effects = require(script.Effects)
local Guide = require(script.Guide)
local Hud = require(script.Hud)
local IngredientBob = require(script.IngredientBob)
local L = require(script.L)
local Prompts = require(script.Prompts)
local Sfx = require(script.Sfx)
local SkyController = require(script.SkyController)

local player = Players.LocalPlayer
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")

local function remote(name: string): RemoteEvent
	return remotesFolder:WaitForChild(name) :: RemoteEvent
end

local R = Config.Remotes

local world = workspace:WaitForChild("MixWorld")
L.bindWorld(world)
BillboardView.start(world:WaitForChild("DiscoveryBillboard") :: BasePart)
local cauldron = world:WaitForChild("Cauldron") :: BasePart
local computer = world:WaitForChild("MixComputer") :: BasePart
local liquid = world:WaitForChild("CauldronLiquid") :: BasePart
Effects.setupCauldron(cauldron, liquid)

-- Mixing happens at the Mix Computer in front of the cauldron.
local function distanceToComputer(): number
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rootPart then
		return math.huge
	end
	local offset = rootPart.Position - computer.Position
	return Vector3.new(offset.X, 0, offset.Z).Magnitude
end

local hud
hud = Hud.create({
	onMix = function(slotA: number, slotB: number)
		if distanceToComputer() > Config.CAULDRON_PANEL_RANGE then
			hud.notice(L.t("notice.walkToComputer"))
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

------------------------------------------------------------------ the mixing show
local showId = 0

remote(R.BrewStarted).OnClientEvent:Connect(function(info: any)
	if type(info) ~= "table" or not Catalog.isIngredient(info.a) or not Catalog.isIngredient(info.b) then
		return
	end
	local seconds = if type(info.seconds) == "number" then info.seconds else Config.BREW_SECONDS
	showId += 1
	local myShow = showId
	hud.holdCoins(true)

	-- 1) The computer beeps and both ingredients travel through the pipes into the cauldron.
	Sfx.play("fly")
	Effects.pipeFlow(world, info.a, 1, 0.1)
	Effects.pipeFlow(world, info.b, 2, 0.35)

	-- 2) The cauldron shakes and changes colour.
	task.delay(0.9, function()
		if showId == myShow then
			Sfx.play("bubble")
			Effects.brew(info.a, info.b, seconds - 0.9)
		end
	end)

	-- 3) 3-2-1 countdown, ending when the server's brew ends.
	for n = 3, 1, -1 do
		task.delay(math.max(0, seconds - n), function()
			if showId == myShow then
				hud.showCountdown(n)
				Sfx.play("tick", 1 + (3 - n) * 0.15)
			end
		end)
	end

	-- Safety: never leave the coin counter frozen if the result never arrives.
	task.delay(seconds + 6, function()
		if showId == myShow then
			hud.holdCoins(false)
		end
	end)
end)

-- 4) Explosion, reveal, camera zoom and the result card.
remote(R.BrewResult).OnClientEvent:Connect(function(outcome: any)
	if type(outcome) ~= "table" or type(outcome.resultId) ~= "string" then
		hud.holdCoins(false)
		return
	end
	showId += 1
	local isGloop = outcome.resultId == Catalog.GLOOP
	Sfx.play(if isGloop then "gloop" else "explode")
	-- Cinematic camera on the cauldron and billboard (shorter after the first few mixes), then
	-- silhouette first and the colour reveal; the result card appears at that moment.
	local state = hud.getState()
	local mixesBefore = if state then math.max(0, (state.totalMixes or 1) - 1) else 0
	Cinematic.play(Cinematic.durationFor(mixesBefore) + Effects.SILHOUETTE_SECONDS)
	Effects.reveal(outcome.resultId, function()
		Sfx.play(if outcome.isNewDiscovery then "discovery" else "reveal")
		hud.showResult(outcome)
	end)
end)

------------------------------------------------------------------ other remotes
local lastBagCount = 0
remote(R.StateUpdate).OnClientEvent:Connect(function(state: any)
	if #state.inventory > lastBagCount then
		Sfx.play("pickup")
	end
	lastBagCount = #state.inventory
	hud.setState(state)
end)
remote(R.Announcement).OnClientEvent:Connect(function(info: any)
	if type(info) == "table" and info.kind == "discovery" and Catalog.isResult(info.resultId) then
		hud.announce(L.t("announce.discovery", { player = tostring(info.player), result = L.result(info.resultId) }))
	end
end)
remote(R.Notice).OnClientEvent:Connect(function(code: any)
	if type(code) == "string" then
		hud.notice(L.t("notice." .. code))
	end
end)

-- The first state may have been sent before we connected; ask again.
remote(R.RequestState):FireServer()

Prompts.start({
	onCollect = function(spawnId: number)
		remote(R.CollectIngredient):FireServer(spawnId)
	end,
	onShopOpen = hud.openShop,
	onMixOpen = function()
		Sfx.play("click")
		hud.setNearCauldron(true)
	end,
	onShopClose = hud.closeShop,
})

IngredientBob.start(world:WaitForChild("IngredientSpawns"))
SkyController.start(Cinematic.isPlaying)
Guide.start(world:WaitForChild("IngredientSpawns"), computer, hud.getState, hud.isNearCauldron, hud.setGuide)

-- Open the big mix panel while the player stands next to the cauldron.
task.spawn(function()
	while true do
		hud.setNearCauldron(distanceToComputer() <= Config.CAULDRON_PANEL_RANGE)
		task.wait(0.2)
	end
end)
