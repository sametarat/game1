--!strict
-- Remote handlers. Every request is rate limited, type checked, distance checked against the
-- server-side character position, and then applied through the pure PlayerData rules.
-- Nothing the client sends is trusted.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Inventory = require(ReplicatedStorage.Shared.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local RateLimiter = require(ReplicatedStorage.Shared.RateLimiter)
local Catalog = require(ReplicatedStorage.Shared.Catalog)

local Analytics = require(script.Parent.Analytics)
local Billboard = require(script.Parent.Billboard)
local EggHunt = require(script.Parent.EggHunt)
local CraftResult = require(script.Parent.CraftResult)
local EggService = require(script.Parent.EggService)
local TextFilter = require(script.Parent.TextFilter)
local DataService = require(script.Parent.DataService)
local EquipVisuals = require(script.Parent.EquipVisuals)
local MovementCheck = require(script.Parent.MovementCheck)
local SecretService = require(script.Parent.SecretService)
local World = require(script.Parent.World)

type Data = PlayerData.Data

local GameService = {}

local MAX_RANGE = Config.INTERACT_RANGE + Config.RANGE_TOLERANCE
local RATE_WARN_INTERVAL = 10 -- seconds between rate-limit warnings per player

-- Notice codes the client shows (text in Shared.Strings as "notice.<code>").
local NOTICE_CODES: { [string]: boolean } = {
	EggPending = true,
	InventoryFull = true,
	NotEnoughCoins = true,
	TooFar = true,
	AlreadyBrewing = true,
	InvalidSlot = true,
	SlowDown = true,
	AlreadyCollected = true,
}

local remotes: { [string]: RemoteEvent } = {}
local limiters: { RateLimiter.RateLimiter } = {}
local lastRateWarn: { [Player]: number } = {}
-- Server-only brew timing; the pending brew itself lives in the save data.
local activeBrews: { [Player]: { id: number, endsAt: number } } = {}

local function createRemotes()
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, value in Config.Remotes do
		local name = value :: string
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		remotes[name] = remote
	end
	folder.Parent = ReplicatedStorage
end

local expireLater: (Player, Data, EggHunt.PendingEgg) -> () -- defined below grantEgg
-- Recipes already discovered by someone on this server (for the "first on this server" flag).
local serverFirsts = CraftResult.newServerFirsts()

local EGG_FLIGHT_SECONDS = 1.6 -- the egg lands after the client's flight animation

local function isNear(player: Player, position: Vector3): boolean
	local character = player.Character
	if not character then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or humanoid.Health <= 0 or not rootPart then
		return false
	end
	return (rootPart.Position - position).Magnitude <= MAX_RANGE
end

-- Last interactive action per player, for the teleport/speed check. Tied to the character,
-- so respawning (which teleports legitimately) starts a fresh record.
local lastAction: { [Player]: { record: MovementCheck.Record, character: Model } } = {}

local function movedPlausibly(player: Player, action: string): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not rootPart then
		return false
	end
	local now = os.clock()
	local position = rootPart.Position
	local previous = lastAction[player]
	local record = if previous and previous.character == character then previous.record else nil
	local ok = MovementCheck.isPlausible(record, position.X, position.Z, now, humanoid.WalkSpeed)
	-- Always move the record forward, so one suspicious jump only blocks this one action.
	lastAction[player] = { record = { x = position.X, z = position.Z, t = now }, character = character }
	if not ok then
		warn(string.format("[MovementCheck] user %d moved too fast before %s; action rejected", player.UserId, action))
	end
	return ok
end

local function notify(player: Player, code: string?)
	if code and NOTICE_CODES[code] then
		remotes.Notice:FireClient(player, code)
	end
end

local function sendState(player: Player, data: Data)
	local brew = activeBrews[player]
	local secondsLeft = if brew then brew.endsAt - os.clock() else 0
	remotes.StateUpdate:FireClient(player, PlayerData.toClientState(data, secondsLeft))
end

local function refreshCauldron()
	World.setCauldronActive(next(activeBrews) ~= nil)
end

-- Connects a client->server remote with rate limiting and a loaded-data check.
local function bind(name: string, handler: (Player, Data, ...any) -> ())
	local limits = Config.RateLimits[name]
	local limiter = RateLimiter.new(limits.capacity, limits.refillPerSecond)
	table.insert(limiters, limiter)

	remotes[name].OnServerEvent:Connect(function(player: Player, ...: any)
		if not limiter:allow(player) then
			local now = os.clock()
			if now - (lastRateWarn[player] or -math.huge) > RATE_WARN_INTERVAL then
				lastRateWarn[player] = now
				warn(string.format("[RateLimit] user %d is spamming %s", player.UserId, name))
			end
			return
		end
		local data = DataService.getData(player)
		if not data then
			return -- still loading or leaving
		end
		handler(player, data, ...)
	end)
end

local function applyEquipVisual(player: Player, data: Data)
	EquipVisuals.apply(player, data.equipped)
end

local function onCollect(player: Player, data: Data, spawnId: any)
	local ingredient, position = World.getAvailableSpawn(spawnId)
	if not ingredient or not position then
		return -- already taken or invalid id
	end
	if not isNear(player, position) then
		notify(player, "TooFar")
		return
	end
	if not movedPlausibly(player, "CollectIngredient") then
		return
	end
	if Inventory.isFull(data.inventory) then
		notify(player, "InventoryFull")
		return
	end
	-- No yields between the checks above and here, so nobody else can take it in between.
	local taken = World.takeIngredient(spawnId)
	if taken then
		PlayerData.collectIngredient(data, taken)
		Analytics.ingredientGained(player)
		sendState(player, data)
	end
end

-- A special element at a Hidden Discovery Spot. The spot index comes from the server's own
-- rotation, never from the client; the pickup is personal (the element stays for everyone else).
local function onCollectSecret(player: Player, data: Data, elementId: any)
	local index, position = SecretService.getCurrent(elementId)
	if not index or not position then
		return
	end
	if not isNear(player, position) then
		notify(player, "TooFar")
		return
	end
	if not movedPlausibly(player, "CollectSecret") then
		return
	end
	local result, err = PlayerData.collectSecret(data, elementId, index)
	if not result then
		notify(player, err)
		return
	end
	Analytics.ingredientGained(player)
	sendState(player, data)
	remotes.SecretFound:FireClient(player, { elementId = elementId, first = result.firstOfType, position = position })
	if result.zoneCompleted then
		SecretService.fireZoneComplete(player, result.zoneCompleted)
	end
end

local function onBuy(player: Player, data: Data, ingredientId: any)
	if not Catalog.isShopIngredient(ingredientId) then
		return
	end
	if not isNear(player, World.getShopPosition()) then
		notify(player, "TooFar")
		return
	end
	if not movedPlausibly(player, "BuyIngredient") then
		return
	end
	local ok, err = PlayerData.buyIngredient(data, ingredientId)
	if ok then
		Analytics.shopBuy(player, ingredientId, Catalog.IngredientInfo[ingredientId].price)
		Analytics.ingredientGained(player)
	else
		notify(player, err)
	end
	sendState(player, data)
end

-- Mix sounds for everyone else on the server (display only, no secrets: no ingredients or result).
local function tellOthers(player: Player, info: { [string]: any })
	info.userId = player.UserId
	-- Epic fanfares go to everyone (heard faintly map-wide); the rest only to players who can
	-- hear the cauldron (the 3D sound fades out at 120 studs).
	local everyone = info.rarity == "Epic"
	local cauldron = World.getCauldronPosition()
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local character = other.Character
			local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if everyone or (rootPart and (rootPart.Position - cauldron).Magnitude <= 130) then
				remotes.MixNearby:FireClient(other, info)
			end
		end
	end
end

local function finishTimedBrew(player: Player, data: Data, brewId: number)
	local brew = activeBrews[player]
	if brew and brew.id == brewId then
		activeBrews[player] = nil
		refreshCauldron()
	end
	-- If the session ended meanwhile, OnLastSave already granted the result.
	if DataService.getData(player) ~= data then
		return
	end
	local pending = data.pendingBrew
	if not pending or pending.id ~= brewId then
		return
	end
	local outcome =
		PlayerData.finishBrew(data, os.time(), { math.random(), math.random() }, EggService.occupied(player))
	if not outcome then
		sendState(player, data)
		return
	end
	Analytics.mix(player, outcome.resultId, outcome.isNewDiscovery, outcome.reward, data.stats.totalMixes)
	-- Other players hear the reveal from the cauldron (an Epic one faintly, everywhere).
	local info = Catalog.Results[outcome.resultId]
	local rarity = if info then info.rarity else "Common"
	tellOthers(player, { phase = "result", rarity = rarity })
	local egg = outcome.egg
	if egg then
		-- Mystery Egg: the client only learns the rarity and where it lands, not what is inside.
		local landing = EggService.positionOf(egg)
		remotes.BrewResult:FireClient(player, { egg = { rarity = rarity, position = landing } })
		Billboard.addHunt(player, rarity)
		task.delay(EGG_FLIGHT_SECONDS, function()
			if DataService.getData(player) == data and data.pendingEgg == egg then
				EggService.place(player, egg, rarity)
				expireLater(player, data, egg)
			end
		end)
		sendState(player, data)
		return
	end
	remotes.BrewResult:FireClient(player, CraftResult.build(outcome, data.discovered, serverFirsts))
	if outcome.autoEquipped then
		applyEquipVisual(player, data) -- the first pet appears beside the player right away
	end
	if outcome.isNewDiscovery then
		-- This server only (MVP: no cross-server announcements).
		-- Clients format the text in their own language.
		remotes.Announcement:FireAllClients({
			kind = "discovery",
			player = TextFilter.playerName(player),
			resultId = outcome.resultId,
		})
		Billboard.addDiscovery(player, outcome.resultId)
	end
	sendState(player, data)
end

local function onBrew(player: Player, data: Data, slotA: any, slotB: any)
	if not isNear(player, World.getComputerPosition()) then
		notify(player, "TooFar")
		return
	end
	if not movedPlausibly(player, "Brew") then
		return
	end
	local pending, err = PlayerData.startBrew(data, slotA, slotB)
	if not pending then
		notify(player, err)
		sendState(player, data)
		return
	end
	-- Each player has their own brew, so many players can use the cauldron at once.
	local duration = PlayerData.getBrewDuration(1)
	activeBrews[player] = { id = pending.id, endsAt = os.clock() + duration }
	refreshCauldron()
	sendState(player, data)
	-- Display only: lets the client play the mixing show. The result is decided when the brew ends.
	remotes.BrewStarted:FireClient(player, { a = pending.a, b = pending.b, seconds = duration })
	tellOthers(player, { phase = "start" })
	task.delay(duration, finishTimedBrew, player, data, pending.id)
end

-- Grants a broken (or expired) egg: result card, billboard name and announcement.
local function grantEgg(player: Player, data: Data, position: Vector3?)
	local outcome = PlayerData.breakEgg(data)
	EggService.remove(player)
	if not outcome then
		return
	end
	local payload: any = CraftResult.build(outcome, data.discovered, serverFirsts)
	payload.position = position
	remotes.EggBroken:FireClient(player, payload)
	if outcome.autoEquipped then
		applyEquipVisual(player, data)
	end
	if outcome.isNewDiscovery then
		remotes.Announcement:FireAllClients({
			kind = "discovery",
			player = TextFilter.playerName(player),
			resultId = outcome.resultId,
		})
		Billboard.addDiscovery(player, outcome.resultId)
	end
	sendState(player, data)
end

-- An egg nobody breaks opens by itself after EggHunt.EXPIRE_SECONDS, also during the session,
-- so a child who cannot find it is never stuck without mixing.
expireLater = function(player: Player, data: Data, egg: EggHunt.PendingEgg)
	task.delay(EggHunt.secondsLeft(egg, os.time()), function()
		if DataService.getData(player) == data and data.pendingEgg == egg then
			grantEgg(player, data, nil)
		end
	end)
end

local function onBreakEgg(player: Player, data: Data)
	local egg = EggService.get(player)
	if not data.pendingEgg or not egg then
		return
	end
	if not isNear(player, egg.Position) then
		notify(player, "TooFar")
		return
	end
	if not movedPlausibly(player, "BreakEgg") then
		return
	end
	if EggService.hit(player) then
		grantEgg(player, data, egg.Position)
	end
end

local function onSetVolume(player: Player, data: Data, group: any, value: any)
	-- Saved with the profile; nothing to send back (the client already shows the new value).
	PlayerData.setVolume(data, group, value)
end

local function onSell(player: Player, data: Data, resultId: any)
	local wasEquipped = data.equipped
	local value, err = PlayerData.sellResult(data, resultId)
	if not value then
		notify(player, err)
		return
	end
	Analytics.sell(player, resultId, value)
	if data.equipped ~= wasEquipped then
		applyEquipVisual(player, data)
	end
	sendState(player, data)
end

local function onEquip(player: Player, data: Data, resultId: any)
	local ok = PlayerData.equip(data, resultId)
	if ok then
		applyEquipVisual(player, data)
		sendState(player, data)
	end
end

local function onIntroSeen(_player: Player, data: Data)
	-- Only ever turns the flag on; the tour is cosmetic, so nothing else depends on it.
	PlayerData.markIntroSeen(data)
end

local function onRequestState(player: Player, data: Data)
	sendState(player, data)
end

local function onLoaded(player: Player, data: Data)
	-- A player who has never brewed is new: only they go through the onboarding funnel.
	Analytics.playerJoined(player, data.stats.totalMixes == 0)
	sendState(player, data)
	-- Filter the display name now (it yields once), so announcements later never wait on it.
	task.spawn(TextFilter.playerName, player)
	-- A Mystery Egg from last time lands again, or opens right away if it is old.
	local egg = data.pendingEgg
	if egg then
		if EggHunt.isExpired(egg, os.time()) then
			task.delay(4, function()
				if DataService.getData(player) == data and data.pendingEgg == egg then
					grantEgg(player, data, nil)
				end
			end)
		else
			-- Another player's egg may lie on its old spot now: move to a free one in the zone.
			egg.spot = EggHunt.relocate(egg, EggService.occupied(player))
			local info = Catalog.Results[egg.resultId]
			EggService.place(player, egg, if info then info.rarity else "Rare")
			expireLater(player, data, egg)
		end
	end
	local function onCharacter(character: Model)
		character:WaitForChild("HumanoidRootPart", 10)
		if DataService.getData(player) == data then
			applyEquipVisual(player, data)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

function GameService.start()
	createRemotes()
	bind(Config.Remotes.CollectIngredient, onCollect)
	bind(Config.Remotes.BuyIngredient, onBuy)
	bind(Config.Remotes.Brew, onBrew)
	bind(Config.Remotes.SellResult, onSell)
	bind(Config.Remotes.Equip, onEquip)
	bind(Config.Remotes.RequestState, onRequestState)
	bind(Config.Remotes.SetVolume, onSetVolume)
	bind(Config.Remotes.BreakEgg, onBreakEgg)
	bind(Config.Remotes.IntroSeen, onIntroSeen)
	bind(Config.Remotes.CollectSecret, onCollectSecret)
	Players.PlayerRemoving:Connect(EggService.remove)

	DataService.onLoaded(onLoaded)
	Analytics.start(World.getComputerPosition)
	Billboard.start(World.getBillboardScreen())

	Players.PlayerRemoving:Connect(function(player)
		activeBrews[player] = nil
		lastRateWarn[player] = nil
		lastAction[player] = nil
		for _, limiter in limiters do
			limiter:remove(player)
		end
		refreshCauldron()
	end)
end

return GameService
