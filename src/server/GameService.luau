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
local MapLayout = require(ReplicatedStorage.Shared.MapLayout)
local Progression = require(ReplicatedStorage.Shared.Progression)
local DailyGift = require(ReplicatedStorage.Shared.DailyGift)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)
local KarDedeGift = require(ReplicatedStorage.Shared.KarDedeGift)
local KarDedeGrowth = require(ReplicatedStorage.Shared.KarDedeGrowth)
local SnowService = require(script.Parent.SnowService)
local SleighService = require(script.Parent.SleighService)
local KarDedeGrowthService = require(script.Parent.KarDedeGrowthService)
local TreeService = require(script.Parent.TreeService)

local Analytics = require(script.Parent.Analytics)
local Billboard = require(script.Parent.Billboard)
local EggHunt = require(script.Parent.EggHunt)
local CraftResult = require(script.Parent.CraftResult)
local EggService = require(script.Parent.EggService)
local TextFilter = require(script.Parent.TextFilter)
local DailyGiftService = require(script.Parent.DailyGiftService)
local DataService = require(script.Parent.DataService)
local GuestService = require(script.Parent.GuestService)
local EquipVisuals = require(script.Parent.EquipVisuals)
local Monetization = require(script.Parent.Monetization)
local Products = require(ReplicatedStorage.Shared.Products)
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
	AlreadyOwned = true,
	NotForSale = true,
	WrongSlot = true,
	NotOwned = true,
	AchievementUnlocked = true,
	Bought = true,
	PackGot = true,
	QuickGot = true,
	ZoneLocked = true,
	LevelLocked = true,
	UpgradeBought = true,
	TreeGift = true, -- G18c: the community tree's star
	AlreadyClaimed = true, -- G18d: today's daily gift was taken
	SnowSettling = true, -- G18e: this pile is on your cooldown
	SnowStashed = true, -- G18e: bag full, the Snowflake waits for room
	NoSnowballs = true, -- G18e: take snow from a pile first
	FriendBonus = true, -- G18g: played with a friend
	GiftWorn = true, -- G18i: Kar Dede gifts
	GiftLastCopy = true,
	GiftLimit = true,
	GiftThanks = true,
	EpicSnow = true,
	BuddyNotOut = true, -- G18j: Snow Buddy feeding
	BuddyFed = true,
	BuddyLevelUp = true,
	SnowmanFed = true, -- G18j: Kar Dede grows
	KarDedeGift2 = true,
	KarDedeGift3 = true,
	KarDedeGift4 = true,
	KarDedeGift5 = true,
	KarDedeGift5Coins = true,
	KarDedeHelper = true,
	KarDedeGiant = true,
	SleighRiding = true, -- G18k: the flying sleigh
	SleighNotHere = true,
	SleighFull = true,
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

-- `params` may carry { itemId = ... }: the client turns it into the item's name.
local function notify(player: Player, code: string?, params: { [string]: any }?)
	if code and NOTICE_CODES[code] then
		remotes.Notice:FireClient(player, code, params)
	end
end

local function notifyUnlocked(player: Player, unlocked: { string }?)
	local list: { string } = unlocked or {}
	for _, itemId in list do
		notify(player, "AchievementUnlocked", { itemId = itemId })
	end
end

local function sendState(player: Player, data: Data)
	local brew = activeBrews[player]
	local secondsLeft = if brew then brew.endsAt - os.clock() else 0
	remotes.StateUpdate:FireClient(player, PlayerData.toClientState(data, secondsLeft))
end

-- After an action: opens zones, refills goals and tells the client and everyone else what
-- changed (level badge attribute, billboard, funnel). `news` collects what the action did.
local function settleProgress(player: Player, data: Data, news: PlayerData.ProgressNews)
	PlayerData.settle(data, news, math.random())
	player:SetAttribute("MixerLevel", data.progress.level)
	player:SetAttribute("Title", PlayerData.titleOf(data)) -- fixed title id or nil (G18f)
	player:SetAttribute("BuddyLevel", PlayerData.buddyLevel(data)) -- Snow Buddy look (G18j)
	for _, zone in news.zones do
		task.spawn(Billboard.addUnlock, player, zone) -- may wait for the name filter
	end
	Analytics.progress(player, news.zones, news.levelUps)
	if news.xp > 0 or #news.zones > 0 or #news.goalsDone > 0 or #news.levelUps > 0 then
		remotes.Progress:FireClient(player, news)
	end
end

-- Records one simple action (collect, sell) and settles.
local function recordAction(player: Player, data: Data, kind: string)
	local news = PlayerData.newNews()
	PlayerData.record(data, news, kind)
	settleProgress(player, data, news)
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
	EquipVisuals.applyWearing(player, data.wearing)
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
	-- Zone locks are personal (G16): the spawn stays for players who have the zone open.
	if not Progression.isIngredientOpen(ingredient, data.progress.unlockedZones) then
		-- A guest (G16b) looks around but collects only once the zone is their own.
		local zone = Progression.zoneOfIngredient(ingredient)
		notify(player, if zone and GuestService.isGuest(player, zone) then "ZoneGuest" else "ZoneLocked")
		return
	end
	if Inventory.isFull(data.inventory, PlayerData.bagSize(data)) then
		notify(player, "InventoryFull")
		return
	end
	-- No yields between the checks above and here, so nobody else can take it in between.
	local taken = World.takeIngredient(spawnId)
	if taken and PlayerData.collectIngredient(data, taken) then
		Analytics.ingredientGained(player)
		recordAction(player, data, "collect")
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
	recordAction(player, data, "collect")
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
		-- The price lets the client say how many coins are missing.
		notify(player, err, { price = Catalog.IngredientInfo[ingredientId].price })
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
	local outcome = PlayerData.finishBrew(data, os.time(), PlayerData.newRolls(), EggService.occupied(player))
	if not outcome then
		sendState(player, data)
		return
	end
	Analytics.mix(player, outcome.resultId, outcome.isNewDiscovery, outcome.reward, data.stats.totalMixes)
	-- Progress is told after the result card (the client queues the moments behind the reveal).
	local news = PlayerData.newNews()
	PlayerData.recordOutcome(data, news, outcome, false)
	settleProgress(player, data, news)
	-- Other players hear the reveal from the cauldron (an Epic one faintly, everywhere).
	local info = Catalog.Results[outcome.resultId]
	local rarity = if info then info.rarity else "Common"
	tellOthers(player, { phase = "result", rarity = rarity, mixEffect = data.wearing.MixEffect })
	local egg = outcome.egg
	Billboard.addMix(
		player,
		pending.a,
		pending.b,
		if egg then nil else outcome.resultId,
		outcome.isNewDiscovery == true
	)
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
	local payload: any = CraftResult.build(outcome, data.discovered, serverFirsts)
	payload.mixEffect = data.wearing.MixEffect -- the cauldron burst in the player's Mix Effect
	payload.shiny = outcome.shiny == true
	remotes.BrewResult:FireClient(player, payload)
	if outcome.autoEquipped then
		applyEquipVisual(player, data) -- a new pet in an empty Follower slot appears right away
	end
	notifyUnlocked(player, outcome.unlocked)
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
	-- Room freed in the bag: Ingredient Pack leftovers come in now.
	PlayerData.drainStash(data)
	-- Each player has their own brew, so many players can use the cauldron at once.
	-- Fast Mix upgrade and Quick Cauldron pass: together at most half the time (G16).
	local duration = PlayerData.brewSeconds(data, Monetization.hasQuickBrew(player))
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
	local news = PlayerData.newNews()
	PlayerData.recordOutcome(data, news, outcome, true)
	settleProgress(player, data, news)
	local payload: any = CraftResult.build(outcome, data.discovered, serverFirsts)
	payload.position = position
	remotes.EggBroken:FireClient(player, payload)
	if outcome.autoEquipped then
		applyEquipVisual(player, data)
	end
	notifyUnlocked(player, outcome.unlocked)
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
	-- Eggs only land in open zones; an egg in a closed one (old save) cannot be broken there.
	if not PlayerData.isZoneIndexOpen(data, data.pendingEgg.zone) then
		notify(player, "ZoneLocked")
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
	local wasWearing = table.clone(data.wearing)
	local value, err = PlayerData.sellResult(data, resultId)
	if not value then
		notify(player, err)
		return
	end
	Analytics.sell(player, resultId, value)
	recordAction(player, data, "sell")
	if wasWearing.Follower ~= data.wearing.Follower or wasWearing.Hand ~= data.wearing.Hand then
		applyEquipVisual(player, data)
	end
	sendState(player, data)
end

local function onEquip(player: Player, data: Data, slot: any, itemId: any)
	local ok, err = PlayerData.wear(data, slot, itemId)
	if ok then
		applyEquipVisual(player, data)
	else
		notify(player, err)
	end
	sendState(player, data)
end

local function onBuyCosmetic(player: Player, data: Data, itemId: any)
	local ok, err = PlayerData.buyWithCoins(data, itemId)
	if ok then
		local item = Products.get(itemId) :: Products.Item
		Analytics.purchase(player, item.id, item.price)
		notify(player, "Bought", { itemId = item.id })
	else
		local item = Products.get(itemId)
		notify(player, err, if item then { price = item.price } else nil)
	end
	sendState(player, data)
end

local function onBuyUpgrade(player: Player, data: Data, kind: any)
	local tier = if Progression.isUpgrade(kind) then (data.progress.upgrades :: any)[kind] else 0
	local ok, err = PlayerData.buyUpgrade(data, kind, Monetization.hasQuickBrew(player))
	if ok then
		Analytics.purchase(player, "Upgrade_" .. tostring(kind), Progression.upgradePrice(kind, tier) or 0)
		notify(player, "UpgradeBought", { upgrade = kind })
	else
		notify(
			player,
			err,
			if Progression.isUpgrade(kind) then { price = Progression.upgradePrice(kind, tier) } else nil
		)
	end
	sendState(player, data)
end

-- Today's daily gift (G18d): only next to the gift box or Kar Dede; once per UTC day.
local function onClaimDaily(player: Player, data: Data)
	local giver = DailyGiftService.giverPosition()
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not giver or not rootPart then
		return
	end
	local offset = rootPart.Position - giver
	if Vector3.new(offset.X, 0, offset.Z).Magnitude > DailyGiftService.reach() + Config.RANGE_TOLERANCE then
		notify(player, "TooFar")
		return
	end
	local news = PlayerData.newNews()
	local claim, err = PlayerData.claimDaily(data, news, DailyGift.dayOf(os.time()))
	if not claim then
		notify(player, err)
		sendState(player, data)
		return
	end
	print(("[Daily] user %d day %d (%s)"):format(player.UserId, claim.day, claim.kind))
	settleProgress(player, data, news)
	if claim.kind == "item" then
		applyEquipVisual(player, data)
	end
	sendState(player, data)
	remotes.DailyGift:FireClient(player, claim)
end

-- Snow pile (G18e): a Snowflake for the bag (or the stash), snowballs, one step for the tree.
local function onCollectSnow(player: Player, data: Data, pileId: any)
	if not movedPlausibly(player, "CollectSnow") then
		return
	end
	local pile, position = SnowService.getPile(pileId)
	if not pile or not position then
		return -- event off or not a pile
	end
	if not isNear(player, position) then
		notify(player, "TooFar")
		return
	end
	local zone = MapLayout.Zones[pile.zoneIndex]
	if not Progression.isZoneOpen(data.progress.unlockedZones, zone.id) then
		notify(player, "ZoneLocked")
		return
	end
	if not SnowService.take(player, pile.id, os.clock()) then
		notify(player, "SnowSettling")
		return
	end
	local inBag = #data.inventory
	if not PlayerData.collectSnowflake(data) then
		notify(player, "InventoryFull")
	elseif #data.inventory == inBag then
		notify(player, "SnowStashed")
	end
	TreeService.contribute(player, 1)
	-- Winter reward path (G18f): items at 10/25/100, the title at 50.
	notifyUnlocked(player, PlayerData.unlockAchievements(data))
	player:SetAttribute("Title", PlayerData.titleOf(data))
	sendState(player, data)
	remotes.SnowCollected:FireClient(player, { pileId = pile.id, cooldown = WinterLook.PILE_COOLDOWN })
end

-- A snowball for Kar Dede (G18j): it makes him grow (community goal, not a daily gift).
local function onGiveSnowballKarDede(player: Player, _data: Data)
	local giver = DailyGiftService.giverPosition()
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not KarDedeGrowthService.isOn() or not giver or not rootPart then
		return
	end
	local offset = rootPart.Position - giver
	if Vector3.new(offset.X, 0, offset.Z).Magnitude > DailyGiftService.reach() + Config.RANGE_TOLERANCE then
		notify(player, "TooFar")
		return
	end
	if KarDedeGrowthService.isGiant() then
		notify(player, "KarDedeGiant") -- he is fully grown: keep your snowball
		return
	end
	local size = SnowService.useSnowball(player)
	if size <= 0 then
		notify(player, "NoSnowballs")
		return
	end
	local points = WinterLook.ROLL[size].points
	notify(player, "SnowmanFed", { points = points })
	remotes.KarDedeShow:FireAllClients({ tier = "snowball", itemId = "Snowflake", userId = player.UserId })
	KarDedeGrowthService.give(player, points)
end

-- The flying sleigh (G18k): get on at the stop, get off any time.
local function onBoardSleigh(player: Player, _data: Data)
	local problem = SleighService.board(player)
	if problem then
		notify(player, problem)
	end
end

local function onLeaveSleigh(player: Player, _data: Data)
	SleighService.leave(player)
end

-- A snowball for the Snow Buddy that follows you (G18j): bigger rolled balls count more.
local function onFeedBuddy(player: Player, data: Data)
	if not PlayerData.canFeedBuddy(data) then
		notify(player, "BuddyNotOut")
		return
	end
	local size = SnowService.useSnowball(player)
	if size <= 0 then
		notify(player, "NoSnowballs")
		return
	end
	local before = PlayerData.buddyLevel(data)
	local points = WinterLook.ROLL[size].points
	local level = PlayerData.feedBuddy(data, points) :: number
	player:SetAttribute("BuddyLevel", level)
	sendState(player, data)
	if level > before then
		print(("[SnowBuddy] user %d level %d"):format(player.UserId, level))
		notify(player, "BuddyLevelUp", { level = level })
	else
		notify(player, "BuddyFed", { points = points })
	end
end

-- A hidden Carrot or Coal (G18j): into the bag; the spot refills for this player much later.
local function onCollectWinterSecret(player: Player, data: Data, secretId: any)
	if not movedPlausibly(player, "CollectWinterSecret") then
		return
	end
	local secret, position = SnowService.getSecret(secretId)
	if not secret or not position then
		return
	end
	if not isNear(player, position) then
		notify(player, "TooFar")
		return
	end
	local zone = MapLayout.Zones[secret.zoneIndex]
	if not Progression.isZoneOpen(data.progress.unlockedZones, zone.id) then
		notify(player, "ZoneLocked")
		return
	end
	if not SnowService.takeSecret(player, secret.id, os.clock()) then
		notify(player, "AlreadyCollected")
		return
	end
	local capacity = PlayerData.bagSize(data)
	if Inventory.isFull(data.inventory, capacity) then
		SnowService.untakeSecret(player, secret.id)
		notify(player, "InventoryFull")
		return
	end
	Inventory.add(data.inventory, secret.item, capacity)
	print(("[WinterSecret] user %d found %s"):format(player.UserId, secret.item))
	sendState(player, data)
	remotes.WinterSecretTaken:FireClient(player, { secretId = secret.id, cooldown = WinterLook.SECRET_COOLDOWN })
end

-- Snowball (G18e): no damage, no push. The server checks ammo and the direction, finds what it
-- hits and tells everyone where to draw the flight and the puff.
local function onThrowSnowball(player: Player, _data: Data, dx: any, dy: any, dz: any)
	local x, y, z = WinterLook.throwDirection(dx, dy, dz)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not x or not y or not z or not character or not head or not SnowService.isOn() then
		return
	end
	local size = SnowService.useSnowball(player)
	if size <= 0 then
		notify(player, "NoSnowballs")
		return
	end
	local origin = head.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local direction = Vector3.new(x, y, z) * WinterLook.THROW_RANGE
	local hit = workspace:Raycast(origin, direction, params)
	local point = if hit then hit.Position else origin + direction
	local targetId: number? = nil
	if hit then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		local target = model and Players:GetPlayerFromCharacter(model)
		local targetData = target and DataService.getData(target)
		-- "No snowballs at me" (settings): the ball flies through and lands behind.
		if target and targetData and not targetData.noSnowballs then
			targetId = target.UserId
		elseif target then
			params.FilterDescendantsInstances = { character, model :: Model }
			local further = workspace:Raycast(origin, direction, params)
			point = if further then further.Position else origin + direction
		end
	end
	remotes.SnowballThrown:FireAllClients({
		from = player.UserId,
		origin = origin,
		point = point,
		target = targetId,
		size = size,
	})
end

-- A gift for Kar Dede (G18i): only in winter, next to him. The show is for everyone; an Epic
-- gives everyone here a Snowflake and goes up on the billboard; creatures hang on the tree.
local function onGiveKarDede(player: Player, data: Data, source: any, value: any)
	local giver = DailyGiftService.giverPosition()
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not SnowService.isOn() or not giver or not rootPart then
		return
	end
	local offset = rootPart.Position - giver
	if Vector3.new(offset.X, 0, offset.Z).Magnitude > DailyGiftService.reach() + Config.RANGE_TOLERANCE then
		notify(player, "TooFar")
		return
	end
	local news = PlayerData.newNews()
	local gift, err = PlayerData.giveToKarDede(data, news, source, value, DailyGift.dayOf(os.time()))
	if not gift then
		notify(player, err)
		sendState(player, data)
		return
	end
	print(("[KarDede] user %d gave %s (%s)"):format(player.UserId, gift.itemId, gift.tier))
	settleProgress(player, data, news)
	TreeService.contribute(player, gift.tree)
	notifyUnlocked(player, PlayerData.unlockAchievements(data))
	player:SetAttribute("Title", PlayerData.titleOf(data))
	sendState(player, data)
	notify(player, "GiftThanks", { snowflakes = gift.snowflakes, xp = gift.xp })
	remotes.KarDedeShow:FireAllClients({ tier = gift.tier, itemId = gift.itemId, userId = player.UserId })
	if gift.tier == "Common" or gift.tier == "Rare" or gift.tier == "Epic" then
		local tier: KarDedeGift.Tier = gift.tier :: any
		task.spawn(function()
			TreeService.addOrnament(player.UserId, TextFilter.playerName(player), gift.itemId, tier)
		end)
	end
	if gift.tier == "Epic" then
		task.spawn(Billboard.addGift, player, gift.itemId)
		for _, other in Players:GetPlayers() do
			local otherData = DataService.getData(other)
			if otherData then
				for _ = 1, KarDedeGift.EPIC_SHARE do
					PlayerData.collectSnowflake(otherData)
				end
				notifyUnlocked(other, PlayerData.unlockAchievements(otherData))
				other:SetAttribute("Title", PlayerData.titleOf(otherData))
				sendState(other, otherData)
				notify(other, "EpicSnow")
			end
		end
	end
end

local function onSetNoSnowballs(player: Player, data: Data, value: any)
	PlayerData.setNoSnowballs(data, value)
	sendState(player, data)
end

local function onSetReduceEffects(player: Player, data: Data, value: any)
	PlayerData.setReduceEffects(data, value)
	sendState(player, data) -- the button always shows what is saved
end

local function onBoutiqueEvent(player: Player, _data: Data, stepName: any, itemId: any)
	-- Analytics only; "PurchaseCompleted" is logged by the server itself, never by the client.
	if stepName == "BoutiqueOpened" or stepName == "ItemTried" or stepName == "PurchaseStarted" then
		Analytics.boutiqueStep(player, stepName, if Products.get(itemId) then itemId else nil)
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
	-- Rewards already earned (e.g. before achievements existed) and pack ingredients that were
	-- waiting for room arrive now.
	local unlocked = PlayerData.unlockAchievements(data)
	PlayerData.drainStash(data)
	-- Zones an old save reaches open quietly (no cinematic); goals fill up.
	PlayerData.settle(data, PlayerData.newNews(), math.random())
	player:SetAttribute("MixerLevel", data.progress.level)
	player:SetAttribute("Title", PlayerData.titleOf(data)) -- fixed title id or nil (G18f)
	player:SetAttribute("BuddyLevel", PlayerData.buddyLevel(data)) -- Snow Buddy look (G18j)
	sendState(player, data)
	task.delay(3, notifyUnlocked, player, unlocked)
	-- Filter the display name now (it yields once), so announcements later never wait on it.
	task.spawn(TextFilter.playerName, player)
	-- A Mystery Egg from last time lands again, or opens right away if it is old (or if it lies
	-- in a zone that is not open: saves from before the zone locks).
	local egg = data.pendingEgg
	if egg then
		if EggHunt.isExpired(egg, os.time()) or not PlayerData.isZoneIndexOpen(data, egg.zone) then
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

-- Kar Dede reached height `step` (G18j): that height's gift for this player, and the Helper
-- bonus when they gave a snowball in the last 10 minutes.
function GameService.giveKarDedeStep(player: Player, step: number, helper: boolean)
	local data = DataService.getData(player)
	if not data then
		return
	end
	-- Once per height per UTC day, whatever the server (no server hopping for repeats).
	if not PlayerData.takeEventGift(data, "karDede" .. step, DailyGift.dayOf(os.time())) then
		return
	end
	local news = PlayerData.newNews()
	local given = PlayerData.grantKarDedeGift(data, news, step)
	if not given then
		return
	end
	if helper then
		PlayerData.grantGift(data, news, 0, KarDedeGrowth.HELPER_XP)
	end
	settleProgress(player, data, news)
	notifyUnlocked(player, PlayerData.unlockAchievements(data))
	player:SetAttribute("Title", PlayerData.titleOf(data))
	if given.item then
		applyEquipVisual(player, data)
	end
	sendState(player, data)
	local code = if step == 5 and not given.item then "KarDedeGift5Coins" else "KarDedeGift" .. step
	notify(player, code, given)
	if helper then
		notify(player, "KarDedeHelper", { xp = KarDedeGrowth.HELPER_XP })
	end
end

-- Tells every client Kar Dede grew (the shiver, the snow burst and the falling gift boxes).
function GameService.karDedeGrew(step: number)
	remotes.KarDedeGrew:FireAllClients({ step = step })
end

-- A gift for one player from a server event (G18c: the community tree's star). `code` is the
-- notice shown with it ("notice.<code>"). `onceKey`: a whole-server event gift (the tree's star) given at most once per UTC day.
function GameService.giveGift(player: Player, coins: number, xp: number, code: string, onceKey: string?)
	local data = DataService.getData(player)
	if not data then
		return
	end
	if onceKey and not PlayerData.takeEventGift(data, onceKey, DailyGift.dayOf(os.time())) then
		return
	end
	local news = PlayerData.newNews()
	PlayerData.grantGift(data, news, coins, xp)
	settleProgress(player, data, news)
	sendState(player, data)
	notify(player, code, { coins = coins, xp = xp })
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
	bind(Config.Remotes.BuyCosmetic, onBuyCosmetic)
	bind(Config.Remotes.SetReduceEffects, onSetReduceEffects)
	bind(Config.Remotes.BoutiqueEvent, onBoutiqueEvent)
	bind(Config.Remotes.BuyUpgrade, onBuyUpgrade)
	bind(Config.Remotes.ClaimDaily, onClaimDaily)
	bind(Config.Remotes.CollectSnow, onCollectSnow)
	bind(Config.Remotes.ThrowSnowball, onThrowSnowball)
	bind(Config.Remotes.SetNoSnowballs, onSetNoSnowballs)
	bind(Config.Remotes.GiveKarDede, onGiveKarDede)
	bind(Config.Remotes.CollectWinterSecret, onCollectWinterSecret)
	bind(Config.Remotes.FeedBuddy, onFeedBuddy)
	bind(Config.Remotes.BoardSleigh, onBoardSleigh)
	bind(Config.Remotes.LeaveSleigh, onLeaveSleigh)
	bind(Config.Remotes.GiveSnowballKarDede, onGiveSnowballKarDede)
	Monetization.start({
		onGranted = function(player: Player, key: string)
			local data = DataService.getData(player)
			if not data then
				return
			end
			if key == Products.INGREDIENT_PACK.id then
				Analytics.ingredientGained(player)
				notify(player, "PackGot")
			else
				notify(player, "Bought", { itemId = if Products.get(key) then key else nil, set = key })
			end
			sendState(player, data)
		end,
		onQuickBrew = function(player: Player)
			local data = DataService.getData(player)
			if data then
				notify(player, "QuickGot")
				sendState(player, data)
			end
		end,
	})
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
