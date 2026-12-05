--!strict
-- Client entry point: wires remotes to the HUD, world prompts, the first-minute guide and the
-- mixing show. The client only shows state and sends requests; the server validates everything
-- and decides every result.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local MapLayout = require(ReplicatedStorage.Shared.MapLayout)
local FlyTarget = require(ReplicatedStorage.Shared.FlyTarget)
local Reveal = require(ReplicatedStorage.Shared.Reveal)
local IntroTour = require(ReplicatedStorage.Shared.IntroTour)
local BillboardView = require(script.BillboardView)
local BoutiqueView = require(script.BoutiqueView)
local CosmeticLod = require(script.CosmeticLod)
local Cinematic = require(script.Cinematic)
local EggHunt = require(script.EggHunt)
local Effects = require(script.Effects)
local Guide = require(script.Guide)
local Hud = require(script.Hud)
local IngredientBob = require(script.IngredientBob)
local IntroTourView = require(script.IntroTourView)
local L = require(script.L)
local Prompts = require(script.Prompts)
local Pets = require(script.Pets)
local ProgressView = require(script.ProgressView)
local PromptView = require(script.PromptView)
local ZoneGatesView = require(script.ZoneGatesView)
local SoundMeter = require(script.SoundMeter)
local QualityView = require(script.QualityView)
local SecretSpotsView = require(script.SecretSpotsView)
local Sfx = require(script.Sfx)
local SoundMixer = require(ReplicatedStorage.Shared.SoundMixer)
local Ui = require(script.Ui)
local SkyController = require(script.SkyController)
local DailyGiftView = require(script.DailyGiftView)
local SnowView = require(script.SnowView)
local SleighView = require(script.SleighView)
local WorldParts = require(script.WorldParts)
local WinterTeaserView = require(script.WinterTeaserView)
local GuestEntry = require(ReplicatedStorage.Shared.GuestEntry)
local InviteView = require(script.InviteView)
local KarDedeGiftView = require(script.KarDedeGiftView)
local EventsClient = require(script.EventsClient)
local Products = require(ReplicatedStorage.Shared.Products)
local TreeView = require(script.TreeView)
local WinterView = require(script.WinterView)

local player = Players.LocalPlayer
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")

local function remote(name: string): RemoteEvent
	return remotesFolder:WaitForChild(name) :: RemoteEvent
end

local R = Config.Remotes

local world = workspace:WaitForChild("MixWorld")
L.bindWorld(world)
BillboardView.start(world:WaitForChild("DiscoveryBillboard") :: BasePart)
-- The parts, never a Studio model of the same name (WorldParts).
local cauldron = WorldParts.wait(world, "Cauldron") :: BasePart
local computer = WorldParts.wait(world, "MixComputer") :: BasePart
local liquid = WorldParts.wait(world, "CauldronLiquid") :: BasePart
Effects.setupCauldron(cauldron, liquid)
Sfx.loopAt("ambience.Plaza.cauldron", cauldron, 8, 40) -- soft bubbling right over the cauldron (G16a)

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

-- "Reduce effects" (settings, saved on the server): fewer particles everywhere.
local reduceEffects = false
local function setReduceEffects(on: boolean)
	reduceEffects = on
	ZoneGatesView.setReduced(on)
	Effects.setReduced(on)
	CosmeticLod.setReduceEffects(on)
	WinterView.setReduceEffects(on)
	SnowView.setReduceEffects(on)
	SleighView.setReduceEffects(on)
	KarDedeGiftView.setReduceEffects(on)
end

local hud
local boutique: any -- Client.BoutiqueView, created below (the HUD closes it)
local progressView: any -- Client.ProgressView, created below
-- The intro tour hides every HUD layer.
local function setHudVisible(visible: boolean)
	hud.setVisible(visible)
	if progressView then
		progressView.setVisible(visible)
	end
end
PromptView.start() -- kit-style in-world prompts (G17a)
if game:GetService("RunService"):IsStudio() then
	-- Studio only (never loaded on live servers): F8 sound audition panel (G16c).
	require(script.SoundAudition).start()
	-- F9 / F10 photo studio for the store images (G17b).
	require(script.PhotoStudio).start()
end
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
	onEquip = function(slot: string, itemId: string)
		remote(R.Equip):FireServer(slot, itemId)
	end,
	onSetVolume = function(group: string, value: number)
		remote(R.SetVolume):FireServer(group, value)
	end,
	onReplayIntro = function()
		-- Replays only; the "seen" flag is already set.
		Guide.setPaused(true)
		task.spawn(IntroTourView.play, {
			reduced = reduceEffects,
			setHudVisible = setHudVisible,
			onDone = function()
				Guide.setPaused(false)
			end,
		})
	end,
	isOverlayOpen = function(): boolean
		return boutique ~= nil and boutique.isOpen()
	end,
	onPanelOpened = function()
		if boutique then
			boutique.closeAll()
		end
	end,
	onBoutique = function()
		if boutique then
			hud.closePanels()
			boutique.toggleBoutique()
		end
	end,
	onMe = function()
		if boutique then
			hud.closePanels()
			boutique.toggleCharacter()
		end
	end,
	onReduceEffects = function(on: boolean)
		setReduceEffects(on)
		remote(R.SetReduceEffects):FireServer(on)
	end,
	onNoSnowballs = function(on: boolean)
		remote(R.SetNoSnowballs):FireServer(on)
	end,
})

-- Progression (G16): XP bar, goals, level panel and badges; zone fences for this player.
progressView = ProgressView.create({
	isBusy = function(): boolean
		return hud.isBusy() or Cinematic.isPlaying()
	end,
	isPanelOpen = function(): boolean
		return hud.isPanelOpen() or (boutique ~= nil and boutique.isOpen())
	end,
	onBuyUpgrade = function(kind: string)
		remote(R.BuyUpgrade):FireServer(kind)
	end,
	playUnlock = ZoneGatesView.playUnlock,
})
ZoneGatesView.onNear(function(zoneId: string, need: number, have: number, level: number)
	hud.notice(L.t("notice.ZoneLockedNear", { zone = L.t("zone." .. zoneId), need = need, have = have, level = level }))
end)
-- Guest entry (G16b): the server says which locked zones a nearby friend lets us into.
local function readGuests()
	ZoneGatesView.setGuests(GuestEntry.decode(Players.LocalPlayer:GetAttribute("GuestZones")))
end
Players.LocalPlayer:GetAttributeChangedSignal("GuestZones"):Connect(readGuests)
readGuests()
remote(R.Progress).OnClientEvent:Connect(function(news: any)
	if type(news) ~= "table" or type(news.zones) ~= "table" then
		return
	end
	for _, zone in news.zones do
		if type(zone) == "string" then
			ZoneGatesView.markOpening(zone)
		end
	end
	progressView.onNews(news)
end)

-- Character screen and Boutique (G12).
boutique = BoutiqueView.create({
	onWear = function(slot: string, itemId: string)
		remote(R.Equip):FireServer(slot, itemId)
	end,
	onBuyCoins = function(itemId: string)
		remote(R.BuyCosmetic):FireServer(itemId)
	end,
	onEvent = function(step: string, itemId: string?)
		remote(R.BoutiqueEvent):FireServer(step, itemId)
	end,
	previewMix = function(itemId: string)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		Effects.mixBurst(itemId, false, if root then (root.CFrame * CFrame.new(0, 1, -5)).Position else nil)
	end,
	closeOtherPanels = function()
		hud.closePanels()
	end,
	notice = function(text: string)
		hud.notice(text)
	end,
})

-- Daily gift (G18d): prompt at the gift box / Kar Dede, the 7-day panel, the opening show.
local dailyGift = DailyGiftView.create({
	world = world,
	claim = function()
		remote(R.ClaimDaily):FireServer()
	end,
	closeOtherPanels = function()
		hud.closePanels()
		boutique.closeAll()
	end,
})
remote(R.DailyGift).OnClientEvent:Connect(dailyGift.showClaim)

------------------------------------------------------------------ the mixing show
local showId = 0
local lastMix: { a: string, b: string }? = nil
local brewingUntil = 0 -- your own mix show: Kar Dede's jingle waits (G18k)

remote(R.BrewStarted).OnClientEvent:Connect(function(info: any)
	if type(info) ~= "table" or not Catalog.isIngredient(info.a) or not Catalog.isIngredient(info.b) then
		return
	end
	local seconds = if type(info.seconds) == "number" then info.seconds else Config.BREW_SECONDS
	Sfx.duckFor(seconds + 1) -- ambience softens for the whole mixing show
	brewingUntil = os.clock() + seconds + 3
	hud.beginShow() -- the mix panel stays shut until the show is over
	showId += 1
	local myShow = showId
	hud.holdCoins(true)
	lastMix = { a = info.a, b = info.b }

	-- 1) The computer beeps and both ingredients travel through the pipes into the cauldron,
	-- each landing with its own signature sound.
	Sfx.play("mix.beep")
	Effects.pipeFlow(world, info.a, 1, 0.1)
	Effects.pipeFlow(world, info.b, 2, 0.35)
	task.delay(0.15, Sfx.play, "mix.pipe")
	task.delay(0.9, Sfx.play, "ingredient." .. info.a)
	task.delay(1.15, Sfx.play, "ingredient." .. info.b)

	-- 2) The cauldron shakes and changes colour.
	task.delay(0.9, function()
		if showId == myShow then
			Sfx.play("mix.bubble")
			Effects.brew(info.a, info.b, seconds - 0.9)
		end
	end)

	-- 3) 3-2-1 countdown, ending when the server's brew ends.
	for n = 3, 1, -1 do
		task.delay(math.max(0, seconds - n), function()
			if showId == myShow then
				hud.showCountdown(n)
				Sfx.play("mix.tick")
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
-- Mystery Egg (first-time Rare/Epic): explosion, then the egg flies off to its hide spot.
local function eggFlies(egg: any)
	local rarity = if egg.rarity == "Epic" then "Epic" else "Rare"
	local color = Ui.RarityColors[rarity]
	Sfx.play("mix.explode")
	Sfx.play("rarity." .. rarity, { volume = 0.6 })
	Effects.reveal("", nil) -- resets the cauldron and pops the confetti
	Effects.eggFlight(egg.position, color, 1.6)
	task.delay(0.2, Sfx.play, "egg.fly")
	task.delay(1.6, Sfx.play, "egg.land", { at = egg.position })
	-- Which zone did it fly to? The nearest zone centre to the landing spot.
	local best, bestDistance = nil, math.huge
	for i, zone in MapLayout.Zones do
		local x, z = MapLayout.getZoneCenter(i)
		local d = (Vector3.new(x, 0, z) - Vector3.new(egg.position.X, 0, egg.position.Z)).Magnitude
		if d < bestDistance then
			best, bestDistance = zone.id, d
		end
	end
	hud.holdCoins(false)
	hud.notice(L.t("egg.flew", { zone = L.t("zone." .. tostring(best)) }))
end

remote(R.BrewResult).OnClientEvent:Connect(function(outcome: any)
	if type(outcome) == "table" and type(outcome.egg) == "table" and typeof(outcome.egg.position) == "Vector3" then
		showId += 1
		hud.resultShown()
		eggFlies(outcome.egg)
		return
	end
	if type(outcome) ~= "table" or type(outcome.resultId) ~= "string" then
		hud.holdCoins(false)
		hud.resultShown()
		return
	end
	showId += 1
	local isGloop = outcome.resultId == Catalog.GLOOP
	local info = Catalog.Results[outcome.resultId]
	local rarity = if info then info.rarity else "Common"
	Sfx.play(SoundMixer.burstKey(outcome.mixEffect)) -- a worn Mix Effect replaces the normal burst
	-- Cinematic camera on the cauldron and billboard (shorter after the first few mixes), then
	-- silhouette first and the colour reveal; the result card appears at that moment.
	-- A known recipe skips the camera move and the silhouette (Reveal.intro): flash, card, flight.
	local intro = Reveal.intro(outcome.isNewForPlayer == true)
	-- Ambience stays ducked through the show and the result card (Shared.SoundCatalog.DUCK).
	local cardSeconds = Reveal.timeline(outcome.isNewForPlayer == true, rarity, false).total
	local showSeconds = cardSeconds + 0.5
	if intro.cinematic then
		local state = hud.getState()
		local mixesBefore = if state then math.max(0, (state.totalMixes or 1) - 1) else 0
		local cinematicSeconds = Cinematic.durationFor(mixesBefore) + Effects.SILHOUETTE_SECONDS
		Cinematic.play(cinematicSeconds)
		-- Sound: riser under the camera move, drum roll under the silhouette, then both signatures
		-- together and the rarity hit a child can recognise (Gloop gets a funny blorp instead).
		showSeconds += cinematicSeconds
		Sfx.play("mix.riser")
		task.delay(0.1, Sfx.play, "mix.drumroll")
	end
	Sfx.duckFor(showSeconds)
	local mix = lastMix
	-- A tap before the result opens (camera move, silhouette) skips the whole show: camera back,
	-- silhouette opens at once and the card goes straight to its "+1" flight. After it opens the
	-- card handles taps itself (Hud).
	local skipped, opened = false, false
	local openNow: (() -> ())? = nil
	local skipConn: RBXScriptConnection? = nil
	if intro.cinematic or intro.silhouette then
		skipConn = UserInputService.InputBegan:Connect(function(input, processed)
			local kind = input.UserInputType
			local isTap = kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1
			if not isTap or processed or opened then
				return
			end
			skipped = true
			Cinematic.stop()
			if openNow then
				openNow()
			end
		end)
	end
	Effects.mixBurst(outcome.mixEffect) -- the player's own Mix Effect (boutique), if worn
	openNow = Effects.reveal(outcome.resultId, function()
		opened = true
		Sfx.stop("mix.drumroll") -- the drum roll (8 s file) ends when the result opens
		if skipConn then
			skipConn:Disconnect()
			skipConn = nil
		end
		if isGloop then
			Sfx.play("gloop")
		else
			if mix then
				Sfx.play("ingredient." .. mix.a)
				Sfx.play("ingredient." .. mix.b)
			end
			Sfx.play("rarity." .. rarity)
			if rarity == "Epic" then
				Sfx.play("crowd.wow")
				Sfx.haptic(1, 0.35)
			elseif rarity == "Rare" then
				Sfx.haptic(0.5, 0.2)
			end
			if outcome.isNewDiscovery then
				-- Music only in moments: a short happy jingle with the discovery fanfare.
				Sfx.play("jingle.discover")
				task.delay(0.9, Sfx.play, "discovery.reward")
			end
		end
		hud.showResult(outcome)
		hud.resultShown()
		if skipped then
			hud.skipCard()
		end
	end, nil, not intro.silhouette, outcome.shiny == true)
end)

-- The egg broke (or opened by itself on rejoin): reveal at the egg, result card with "Wear it now!".
remote(R.EggBroken).OnClientEvent:Connect(function(outcome: any)
	if type(outcome) ~= "table" or not Catalog.isResult(outcome.resultId) then
		return
	end
	local info = Catalog.Results[outcome.resultId]
	local at = if typeof(outcome.position) == "Vector3" then outcome.position else nil
	Sfx.play("egg.break")
	if not at then
		hud.notice(L.t("egg.opened"))
	end
	hud.holdCoins(true)
	Sfx.duckFor(Effects.SILHOUETTE_SECONDS + Reveal.timeline(true, info.rarity, false).total + 0.5)
	Effects.reveal(outcome.resultId, function()
		Sfx.play("ingredient." .. info.visual.base)
		Sfx.play("rarity." .. info.rarity)
		if info.rarity == "Epic" then
			Sfx.play("crowd.wow")
			Sfx.haptic(1, 0.35)
		else
			Sfx.haptic(0.5, 0.2)
		end
		Sfx.play("jingle.discover") -- an egg result is always a new discovery
		task.delay(0.9, Sfx.play, "discovery.reward")
		outcome.equipNow = true
		hud.showResult(outcome)
	end, at)
end)

------------------------------------------------------------------ other remotes
local lastBagCount = 0
local introStarted = false
-- The last pickup waiting for the server's answer: { ingredientId, from (GUI point), at }.
local pendingPickup: { ingredientId: string, from: Vector2?, at: number }? = nil

-- A world position as a point in the HUD's (scaled) GUI space; nil when it is off screen.
local function screenPoint(position: Vector3): Vector2?
	local camera = workspace.CurrentCamera
	local point, onScreen = camera:WorldToScreenPoint(position)
	if not onScreen then
		return nil
	end
	local gui = player:WaitForChild("PlayerGui"):FindFirstChild("MixHud")
	local scale = if gui then gui:FindFirstChildOfClass("UIScale") else nil
	local s = if scale then (scale :: UIScale).Scale else 1
	return Vector2.new(point.X, point.Y) / s
end
local lastCoins: number? = nil
local volumesApplied = false
local treeView: TreeView.View? = nil -- set below, once the world is ready (G18f path)
local karGift: KarDedeGiftView.View? = nil -- set below (G18i)
remote(R.StateUpdate).OnClientEvent:Connect(function(state: any)
	if type(state) ~= "table" or type(state.inventory) ~= "table" then
		return
	end
	if #state.inventory > lastBagCount and pendingPickup and os.clock() - pendingPickup.at < 2 then
		local newest = state.inventory[#state.inventory]
		if newest == pendingPickup.ingredientId then
			local plan = FlyTarget.resolve("Ingredient", { used = #state.inventory - 1, max = hud.bagSize() }, false)
			hud.flyItem(newest, plan, pendingPickup.from)
		end
		pendingPickup = nil
	end
	if #state.inventory > lastBagCount then
		-- Picked up or bought: the newest ingredient's signature sound (plus ka-ching if bought).
		local newest = state.inventory[#state.inventory]
		if Catalog.isIngredient(newest) then
			Sfx.play("ingredient." .. newest)
		end
		if lastCoins and type(state.coins) == "number" and state.coins < lastCoins then
			Sfx.play("purchase")
		end
	end
	lastBagCount = #state.inventory
	lastCoins = state.coins
	SecretSpotsView.setCollected(state.secretSpots)
	if type(state.progress) == "table" then
		SecretSpotsView.setUnlocked(state.progress.unlockedZones)
	end
	if not introStarted then
		IntroTourView.loadTiming(
			if IntroTour.shouldPlay(state.introSeen, state.totalMixes)
				then "firstState (tour plays)"
				else "firstState (tour seen, straight into the game)"
		)
	end
	-- First visit: the curiosity tour, once (the server keeps "introSeen").
	if not introStarted and IntroTour.shouldPlay(state.introSeen, state.totalMixes) then
		introStarted = true
		Guide.setPaused(true)
		task.spawn(IntroTourView.play, {
			reduced = state.reduceEffects == true,
			setHudVisible = setHudVisible,
			onDone = function()
				Guide.setPaused(false)
				remote(R.IntroSeen):FireServer()
			end,
		})
	end
	introStarted = true -- only the first state decides
	if not volumesApplied then
		-- Saved volumes once; later the settings panel changes them locally right away.
		volumesApplied = true
		Sfx.setVolumes(state.volumes)
	end
	hud.setState(state)
	boutique.setState(state)
	dailyGift.setState(if type(state.daily) == "table" then state.daily else nil)
	local kg = karGift
	if kg then
		kg.setState(state)
	end
	local tv = treeView
	if tv then
		tv.setSnowflakes(if type(state.snowflakes) == "number" then state.snowflakes else 0)
	end
	if type(state.progress) == "table" then
		progressView.setState(state)
		ZoneGatesView.setState(
			state.progress.unlockedZones,
			state.progress.discoveries,
			state.progress.level,
			state.progress.hint
		)
	end
	if state.reduceEffects ~= reduceEffects then
		setReduceEffects(state.reduceEffects == true)
	end
end)
remote(R.Announcement).OnClientEvent:Connect(function(info: any)
	if type(info) == "table" and info.kind == "discovery" and Catalog.isResult(info.resultId) then
		hud.announce(L.t("announce.discovery", { player = tostring(info.player), result = L.result(info.resultId) }))
	end
end)
-- Other players' mixes, heard in 3D from the cauldron; an Epic fanfare faintly everywhere.
remote(R.MixNearby).OnClientEvent:Connect(function(info: any)
	if type(info) ~= "table" then
		return
	end
	if info.phase == "start" then
		Sfx.play("mix.other", { at = cauldron })
	elseif info.phase == "result" then
		-- Their Mix Effect: everyone sees it, smaller when far from the cauldron.
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		Effects.mixBurst(info.mixEffect, not root or (root.Position - cauldron.Position).Magnitude > 60)
		if info.rarity == "Epic" then
			Sfx.play("rarity.Epic", { volume = 0.3 })
		else
			Sfx.play("mix.other", { at = cauldron, pitch = 1.2 })
		end
	end
end)

remote(R.Notice).OnClientEvent:Connect(function(code: any, params: any)
	if type(code) == "string" then
		local itemId = if type(params) == "table" then params.itemId or params.set else nil
		-- One ka-ching for a purchase (the wear pop comes when the player puts it on).
		Sfx.play(if code == "Bought" then "purchase" elseif code == "AchievementUnlocked" then "ui.pop" else "ui.boop")
		local price = if type(params) == "table" and type(params.price) == "number" then params.price else nil
		local state = hud.getState()
		if code == "NotEnoughCoins" and price and state then
			hud.notice(L.t("notice.NotEnoughCoinsFor", { price = price, coins = state.coins }))
		else
			hud.notice(L.t("notice." .. code, { item = if type(itemId) == "string" then L.item(itemId) else "" }))
		end
	end
end)

-- The first state may have been sent before we connected; ask again.
remote(R.RequestState):FireServer()

Prompts.start({
	onCollect = function(spawnId: number, ingredientId: string, position: Vector3)
		remote(R.CollectIngredient):FireServer(spawnId)
		-- The pickup flies into the bag once the server confirms it (StateUpdate); with a full
		-- bag it bounces off and the ingredient stays on its spot.
		local state = hud.getState()
		local used = if state then #state.inventory else 0
		local plan = FlyTarget.resolve("Ingredient", { used = used, max = hud.bagSize() }, false)
		local from = screenPoint(position)
		if plan.bounce then
			hud.flyItem(ingredientId, plan, from)
		else
			pendingPickup = { ingredientId = ingredientId, from = from, at = os.clock() }
		end
	end,
	onShopOpen = hud.openShop,
	onMixOpen = function()
		Sfx.play("ui.open")
		hud.promptMix()
	end,
	onShopClose = hud.closeShop,
	onBoutiqueOpen = function(tab: string?)
		boutique.openBoutique(tab)
	end,
})

-- Hidden Discovery Spots: the server checks distance and records the personal pickup.
SecretSpotsView.start(world, function(elementId: string)
	remote(R.CollectSecret):FireServer(elementId)
end)
remote(R.SecretFound).OnClientEvent:Connect(function(info: any)
	if type(info) ~= "table" or not Catalog.isElement(info.elementId) then
		return
	end
	local state = hud.getState()
	local used = if state then math.max(0, #state.inventory - 1) else 0
	local plan = FlyTarget.resolve("Ingredient", { used = used, max = hud.bagSize() }, false)
	hud.flyItem(info.elementId, plan, if typeof(info.position) == "Vector3" then screenPoint(info.position) else nil)
	if info.first == true then
		Sfx.play("secret.found")
		hud.secretFound(info.elementId)
	end
end)

QualityView.start() -- particle and light budget by graphics quality (Shared.Quality)
CosmeticLod.start() -- other players' far-away auras/trails thinned out
Pets.start() -- every player's pet, drawn and moved on this client (G14)
SoundMeter.start() -- Studio only: workspace:SetAttribute("MeasureSounds", true) measures every sound

-- Trail: a short, quiet whoosh when you start running while wearing one (at most every 3 s;
-- SoundMixer.trailWhoosh). Auras and capes make no sound (G14c).
do
	local wasRunning, lastWhoosh = false, -math.huge
	local function watch(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not humanoid or not humanoid:IsA("Humanoid") then
			return
		end
		wasRunning = false
		humanoid.Running:Connect(function(speed: number)
			local running = speed > 10
			local state = hud.getState()
			local now = os.clock()
			if
				state
				and state.wearing
				and state.wearing.Trail
				and SoundMixer.trailWhoosh(wasRunning, running, lastWhoosh, now)
			then
				lastWhoosh = now
				Sfx.play("equip.trail")
			end
			wasRunning = running
		end)
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end
IngredientBob.start(world:WaitForChild("IngredientSpawns"))
SkyController.start(Cinematic.isPlaying, Sfx.setAmbience, WinterView.isWinter)
WinterView.start() -- Winter Mix snow and aurora (G18b), only while the event is on
treeView = TreeView.start({ -- the tree card, its celebrations and the reward path (G18c, G18f)
	world = world,
	notice = function(text: string)
		hud.notice(text)
	end,
	isPanelOpen = function(): boolean
		return hud.isPanelOpen() or (boutique ~= nil and boutique.isOpen())
	end,
})
karGift = KarDedeGiftView.create({ -- gifts for Kar Dede and their show (G18i)
	world = world,
	give = function(source: string, value: any)
		remote(R.GiveKarDede):FireServer(source, value)
	end,
	giveSnowball = function()
		remote(R.GiveSnowballKarDede):FireServer()
	end,
	isPanelOpen = function(): boolean
		return hud.isPanelOpen() or (boutique ~= nil and boutique.isOpen()) or dailyGift.isOpen()
	end,
})
remote(R.KarDedeShow).OnClientEvent:Connect((karGift :: KarDedeGiftView.View).show)
remote(R.KarDedeGrew).OnClientEvent:Connect((karGift :: KarDedeGiftView.View).grew)
InviteView.start(function(): boolean -- invite friends (G18g), only where allowed
	return hud.isPanelOpen() or (boutique ~= nil and boutique.isOpen())
end)
-- Event sets (G18f, the Frost set) are shown and sold only while their event runs.
for _, eventId in Products.EVENT_SETS do
	EventsClient.watch(eventId, function(on: boolean)
		Products.setEventActive(eventId, on)
	end)
end
local snow = SnowView.start({ -- snow piles and snowballs (G18e)
	world = world,
	collect = function(pileId: number)
		remote(R.CollectSnow):FireServer(pileId)
	end,
	collectSecret = function(secretId: number)
		remote(R.CollectWinterSecret):FireServer(secretId)
	end,
	throw = function(direction: Vector3)
		remote(R.ThrowSnowball):FireServer(direction.X, direction.Y, direction.Z)
	end,
	feedBuddy = function()
		remote(R.FeedBuddy):FireServer()
	end,
})
remote(R.SnowCollected).OnClientEvent:Connect(snow.scatter)
WinterTeaserView.start(world) -- frozen Winter Mix teaser: countdown sign and the melt
SleighView.start({ -- reindeer, the flying sleigh and Kar Dede's jingle (G18k)
	world = world,
	board = function()
		remote(R.BoardSleigh):FireServer()
	end,
	leave = function()
		remote(R.LeaveSleigh):FireServer()
	end,
	isBusy = function()
		return os.clock() < brewingUntil
	end,
})
remote(R.WinterSecretTaken).OnClientEvent:Connect(snow.secretTaken)
remote(R.SnowballThrown).OnClientEvent:Connect(snow.drawThrow)
EggHunt.start(world, function()
	remote(R.BreakEgg):FireServer()
end, function(): boolean
	return hud.isPanelOpen() or hud.isBusy() or Cinematic.isPlaying()
end)

-- The equipped pet makes its own tiny sound now and then (its main ingredient, very quiet).
task.spawn(function()
	while true do
		task.wait(12 + math.random() * 10)
		local state = hud.getState()
		local info = state and Catalog.Results[state.wearing.Follower or ""]
		local character = player.Character
		if info and info.kind == "Pet" and character then
			Sfx.play("ingredient." .. info.visual.base, { volume = 0.2 })
		end
	end
end)
Guide.start(world:WaitForChild("IngredientSpawns"), computer, hud.getState, hud.isNearCauldron, hud.setGuide)

-- Open the big mix panel while the player stands next to the cauldron.
task.spawn(function()
	while true do
		hud.setNearCauldron(distanceToComputer() <= Config.CAULDRON_PANEL_RANGE)
		task.wait(0.2)
	end
end)
