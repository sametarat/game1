--!strict
-- The whole player UI: coins, ingredient bag, mix button, brew progress, shop, items,
-- Discovery Book, result popup, announcements and short notices.
-- The UI only displays server state and sends requests; it never changes coins or items itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Inventory = require(ReplicatedStorage.Shared.Inventory)
local Models = require(ReplicatedStorage.Shared.Models)
local SoundCatalog = require(ReplicatedStorage.Shared.SoundCatalog)
local ClientStateTypes = require(ReplicatedStorage.Shared.ClientState)
local Config = require(ReplicatedStorage.Shared.Config)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Selection = require(ReplicatedStorage.Shared.Selection)
local Tutorial = require(ReplicatedStorage.Shared.Tutorial)
local FlyTarget = require(ReplicatedStorage.Shared.FlyTarget)
local Reveal = require(ReplicatedStorage.Shared.Reveal)
local SecretSpots = require(ReplicatedStorage.Shared.SecretSpots)
local PanelGate = require(ReplicatedStorage.Shared.PanelGate)
local PetEquip = require(ReplicatedStorage.Shared.PetEquip)
local Slots = require(ReplicatedStorage.Shared.Slots)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Sfx = require(script.Parent.Sfx)
local L = require(script.Parent.L)
local Ui = require(script.Parent.Ui)
local UiKit = require(script.Parent.UiKit)
local UiLayout = require(ReplicatedStorage.Shared.UiLayout)

type ClientState = ClientStateTypes.ClientState

export type Callbacks = {
	onMix: (slotA: number, slotB: number) -> (),
	onBuy: (ingredientId: string) -> (),
	onSell: (resultId: string) -> (),
	onEquip: (slot: string, itemId: string) -> (), -- itemId "" empties the slot
	onSetVolume: (group: string, value: number) -> (),
	onReplayIntro: () -> (), -- settings: watch the first-visit tour again
	onReduceEffects: (on: boolean) -> (), -- settings: fewer particles, other players' trails off
	onNoSnowballs: (on: boolean) -> (), -- settings: snowballs pass through me (G18e)
	onPanelOpened: () -> (), -- a HUD panel opened: the Boutique / character screen closes
	onBoutique: () -> (), -- menu: open or close the Boutique (Client.BoutiqueView)
	onMe: () -> (), -- menu: open or close the character screen
	isOverlayOpen: () -> boolean, -- the Boutique or character screen is open (notices move up)
}

local Hud = {}

local SELL_CONFIRM_SECONDS = 3

local RARITY_COLORS = Ui.RarityColors
local GOLD = Color3.fromRGB(255, 200, 40)
-- Top share of the screen kept free for the discovery billboard (see the guide label).
local BILLBOARD_CLEAR = 0.2

function Hud.create(callbacks: Callbacks)
	local player = Players.LocalPlayer
	local state: ClientState? = nil
	local selected: { number } = {}
	local brewEndsAt = 0
	local openPanel: Frame? = nil
	local nearCauldron = false
	local panelGate = PanelGate.new() -- keeps the mix panel shut during and after a mix show
	local holdCoins = false -- true during the reveal so coins can "fly" into the counter
	local shownCoins = 0

	local gui = Ui.make("ScreenGui", {
		Name = "MixHud",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = gui }))

	------------------------------------------------------------------ top bar (docs/arayuz/Main.png)
	-- The design kit's main screen (G17a): coins top centre next to the level pill
	-- (Client.ProgressView), the step guide strip under them, the menu column on the right and
	-- one bag row at the bottom between the thumbstick and the jump button. Places come from
	-- Shared.UiLayout.hud, the same numbers tests/uilayout.spec checks on phones and tablets.
	local H = UiLayout.HUD
	local coinsPill = UiKit.pill({ Size = UDim2.fromOffset(H.coins.w, H.coins.h), Parent = gui })
	-- Coin icon drawn from shapes (no emoji): yellow disc, ink outline, inner ring.
	local coinIcon = Ui.make("Frame", {
		Size = UDim2.fromOffset(26, 26),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, -2),
		BackgroundColor3 = UiKit.C.yellow,
		Parent = coinsPill,
	})
	UiKit.corner(coinIcon, UiKit.RADIUS.pill)
	UiKit.outline(coinIcon, 2)
	local coinRing = Ui.make("Frame", {
		Size = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Parent = coinIcon,
	})
	UiKit.corner(coinRing, UiKit.RADIUS.pill)
	UiKit.outline(coinRing, 2)
	local coinsLabel = Ui.label({
		Size = UDim2.new(1, -46, 1, -UiKit.DEPTH),
		Position = UDim2.fromOffset(40, 0),
		Text = "0",
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 26,
		Parent = coinsPill,
	})

	-- First-minute step guide: the kit's purple notice strip under the pills.
	local guideLabel = Ui.label({
		Size = UDim2.fromOffset(H.notice.w, H.notice.h),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, H.notice.y),
		BackgroundColor3 = UiKit.C.purpleText,
		BackgroundTransparency = 0,
		TextColor3 = UiKit.C.white,
		Text = "",
		Visible = false,
		MaxTextSize = 22,
		Parent = gui,
	})
	UiKit.corner(guideLabel, 12)
	Ui.padding(guideLabel, 5)
	UiKit.chunky(guideLabel)

	-- Right menu column: Boutique (pink), Book (yellow), Me (green), Items (purple), Settings.
	local function menuButton(color: Color3, icon: string, textKey: string): TextButton
		local button = Ui.button({
			Size = UDim2.fromOffset(H.menu.w, H.menu.button),
			BackgroundColor3 = color,
			Text = "",
			Parent = gui,
		})
		Ui.label({ Name = "Icon", Size = UDim2.new(1, 0, 0.58, 0), Text = icon, MaxTextSize = 22, Parent = button })
		Ui.label({
			Name = "Label",
			Size = UDim2.new(1, 0, 0.42, 0),
			Position = UDim2.fromScale(0, 0.58),
			Text = L.t(textKey),
			MaxTextSize = 13,
			Parent = button,
		})
		return button
	end
	local boutiqueButton = menuButton(UiKit.C.pink, "👕", "menu.boutique")
	local bookButton = menuButton(UiKit.C.yellow, "📖", "menu.book")
	local meButton = menuButton(UiKit.C.green, "🧍", "menu.me")
	local itemsButton = menuButton(UiKit.C.purple, "🎒", "menu.items")
	local settingsButton = Ui.button({
		Size = UDim2.fromOffset(H.menu.settings, H.menu.settings),
		BackgroundColor3 = UiKit.C.white,
		Text = "⚙️",
		Radius = UiKit.RADIUS.pill,
		MaxTextSize = 26,
		Parent = gui,
	})
	boutiqueButton.Activated:Connect(function()
		callbacks.onBoutique()
	end)
	meButton.Activated:Connect(function()
		callbacks.onMe()
	end)

	------------------------------------------------------------------ bottom: bag
	-- One row on an ink strip; slots past what fits between thumbstick and jump button scroll.
	local SLOT = H.slot
	local bagHeight = SLOT + 2 * H.bagPad
	local bottom = Ui.make("Frame", {
		Size = UDim2.fromOffset(400, bagHeight + 40),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 1,
		Parent = gui,
	})

	local statusLabel = Ui.label({
		Size = UDim2.new(1, 0, 0, 24),
		Text = "",
		MaxTextSize = 20,
		Parent = bottom,
	})
	UiKit.worldText(statusLabel)

	local brewBar = UiKit.progressBar({
		Size = UDim2.new(1, -16, 0, 10),
		Position = UDim2.fromOffset(8, 26),
		Visible = false,
		Parent = bottom,
	})
	local brewFill = brewBar.fill

	local bag = Ui.make("ScrollingFrame", {
		Size = UDim2.new(1, 0, 0, bagHeight),
		Position = UDim2.new(0, 0, 1, -bagHeight),
		BackgroundColor3 = UiKit.C.ink,
		BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 4,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		ElasticBehavior = Enum.ElasticBehavior.Never,
		Parent = bottom,
	})
	UiKit.corner(bag, 16)
	Ui.padding(bag, H.bagPad)
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, H.slotGap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Parent = bag,
	})

	local slotButtons: { TextButton } = {}
	-- The player's bag size (Big Bag upgrade); 10 until the state arrives.
	local function bagSize(): number
		return if state and state.progress then state.progress.bagSize else Inventory.MAX_SLOTS
	end
	local slotStrokes: { UIStroke } = {}

	------------------------------------------------------------------ popups
	-- Notices live in their own ScreenGui above every panel (HUD panels, Boutique, character
	-- screen): a message must never hide under the panel that caused it (G12c). With a panel
	-- open they sit at the top edge; otherwise just above the bag.
	local noticeGui = Ui.make("ScreenGui", {
		Name = "MixNotices",
		ResetOnSpawn = false,
		DisplayOrder = 20,
		Parent = player:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = noticeGui }))
	local NOTICE_BOTTOM = UDim2.new(0.5, 0, 1, -(bagHeight + 56))
	local NOTICE_TOP = UDim2.new(0.5, 0, 0, 52)
	local noticeLabel = Ui.label({
		Size = UDim2.fromOffset(520, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = NOTICE_BOTTOM,
		BackgroundColor3 = Ui.Colors.panel,
		BackgroundTransparency = 0.1,
		TextColor3 = Ui.Colors.text,
		TextWrapped = true,
		TextScaled = false,
		TextSize = 20,
		Text = "",
		Visible = false,
		ZIndex = 50,
		Parent = noticeGui,
	})
	Ui.corner(noticeLabel, 12)
	Ui.padding(noticeLabel, 8)
	Ui.make(
		"UIStroke",
		{ Thickness = 2, Color = Ui.Colors.bad, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = noticeLabel }
	)

	local function showNotice(text: string)
		local panelOpen = openPanel ~= nil or callbacks.isOverlayOpen()
		noticeLabel.AnchorPoint = Vector2.new(0.5, if panelOpen then 0 else 1)
		noticeLabel.Position = if panelOpen then NOTICE_TOP else NOTICE_BOTTOM
		noticeLabel.Text = text
		noticeLabel.Visible = true
		local shownText = text
		-- Longer messages stay a little longer (time to read).
		task.delay(math.clamp(#text / 18, 2.5, 5), function()
			if noticeLabel.Text == shownText then
				noticeLabel.Visible = false
			end
		end)
	end

	local announceLabel = Ui.label({
		Size = UDim2.fromOffset(520, 36),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, BILLBOARD_CLEAR, 42), -- under the guide, off the billboard
		BackgroundColor3 = UiKit.C.yellow,
		BackgroundTransparency = 0,
		TextColor3 = Ui.Colors.text,
		Text = "",
		Visible = false,
		MaxTextSize = 22,
		Parent = gui,
	})
	Ui.corner(announceLabel, 12)
	Ui.padding(announceLabel, 6)

	-- Result card: spinning 3D model on the left; name, rarity band and the gold NEW DISCOVERY
	-- line on the right; a banner ribbon on top for new finds. Upper half of the screen, so it
	-- never sits under a thumb on phones.
	local RESULT_POSITION = UDim2.fromScale(0.5, 0.3)
	local resultFrame = Ui.make("Frame", {
		Size = UDim2.fromOffset(440, 160),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = RESULT_POSITION,
		BackgroundColor3 = UiKit.C.white,
		Visible = false,
		ZIndex = 8,
		Parent = gui,
	})
	-- The kit's discovery card (docs/arayuz/Sonuc.png): white, ink outline in the rarity colour,
	-- the model in a soft round window, a rarity pill and the yellow "NEW DISCOVERY!" ribbon.
	Ui.corner(resultFrame, UiKit.RADIUS.panel)
	Ui.chunky(resultFrame)
	local resultStroke = Ui.stroke(resultFrame, Ui.Colors.accent, 4)
	local resultScale = Ui.make("UIScale", { Parent = resultFrame })
	local viewport = Ui.make("ViewportFrame", {
		Size = UDim2.fromOffset(130, 130),
		Position = UDim2.fromOffset(12, 15),
		BackgroundColor3 = Color3.fromRGB(220, 235, 255),
		Ambient = Color3.fromRGB(200, 200, 210),
		LightColor = Color3.fromRGB(255, 250, 240),
		LightDirection = Vector3.new(-1, -1, -1),
		ZIndex = 8,
		Parent = resultFrame,
	})
	UiKit.corner(viewport, UiKit.RADIUS.pill)
	Ui.make("UIStroke", { Color = UiKit.C.rare, Thickness = 3, Parent = viewport })
	local viewportWorld = Ui.make("WorldModel", { Parent = viewport })
	local viewportCamera = Ui.make("Camera", {
		FieldOfView = 40,
		CFrame = CFrame.lookAt(Vector3.new(0, 1.6, 7.5), Vector3.new(0, 0, 0)),
		Parent = viewport,
	})
	viewport.CurrentCamera = viewportCamera
	local resultTitle = Ui.label({
		Size = UDim2.new(1, -170, 0, 48),
		Position = UDim2.fromOffset(155, 10),
		Text = "",
		MaxTextSize = 34,
		ZIndex = 8,
		Parent = resultFrame,
	})
	local rarityBand = Ui.label({
		Size = UDim2.new(1, -200, 0, 28),
		Position = UDim2.fromOffset(170, 62),
		BackgroundTransparency = 0,
		BackgroundColor3 = RARITY_COLORS.Common,
		Text = "",
		MaxTextSize = 22,
		ZIndex = 8,
		Parent = resultFrame,
	})
	UiKit.corner(rarityBand, UiKit.RADIUS.pill)
	UiKit.outline(rarityBand, 2)
	local resultSub = Ui.label({
		Size = UDim2.new(1, -170, 0, 40),
		Position = UDim2.fromOffset(155, 104),
		Text = "",
		TextColor3 = UiKit.C.purpleText,
		MaxTextSize = 26,
		ZIndex = 8,
		Parent = resultFrame,
	})
	local bannerLabel = Ui.label({
		Size = UDim2.fromOffset(300, 40),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, -6),
		Rotation = -3,
		BackgroundTransparency = 0,
		BackgroundColor3 = UiKit.C.yellow,
		TextColor3 = UiKit.C.ink,
		Text = "",
		Visible = false,
		MaxTextSize = 26,
		ZIndex = 9,
		Parent = resultFrame,
	})
	Ui.corner(bannerLabel, 12)
	UiKit.chunky(bannerLabel)
	local bannerScale = Ui.make("UIScale", { Parent = bannerLabel })

	-- "Equip" (pets) or "Wear it now!" (Mystery Egg gear) under the card (Shared.PetEquip).
	local equipNowButton = Ui.button({
		Size = UDim2.new(0.6, 0, 0, 48),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 8),
		Text = L.t("result.equipNow"),
		BackgroundColor3 = Ui.Colors.good,
		Visible = false,
		ZIndex = 8,
		Parent = resultFrame,
	})
	local equipNowId: string? = nil

	-- Big 3-2-1 countdown in the middle of the screen.
	local countdownLabel = Ui.label({
		Size = UDim2.fromOffset(200, 160),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.35),
		Text = "",
		TextColor3 = GOLD,
		Visible = false,
		MaxTextSize = 140,
		ZIndex = 8,
		Parent = gui,
	})
	Ui.make("UIStroke", { Thickness = 5, Color = Color3.fromRGB(60, 40, 0), Parent = countdownLabel })
	local countdownScale = Ui.make("UIScale", { Parent = countdownLabel })

	-- The Mix Computer panel (docs/arayuz/MixPanel.png): [A] + [B] = ?, a hint line and the big
	-- green MIX! button; ingredients are picked from the bag row under it.
	local cauldronPanel = Ui.make("Frame", {
		Size = UDim2.fromOffset(460, 212),
		AnchorPoint = Vector2.new(0.5, 1),
		-- Right over the bag (it covers the status line, the hint line says the same).
		Position = UDim2.new(0.5, 0, 1, -(bagHeight + 16)),
		BackgroundColor3 = UiKit.C.ground,
		Visible = false,
		Parent = gui,
	})
	UiKit.corner(cauldronPanel, UiKit.RADIUS.panel)
	UiKit.chunky(cauldronPanel, 6)
	UiKit.popOnShow(cauldronPanel)
	UiKit.ribbon(cauldronPanel, L.t("mix.title"))
	local function pickBox(x: number): TextButton
		local box = Ui.button({
			Size = UDim2.fromOffset(90, 90),
			Position = UDim2.fromOffset(x, 28),
			Text = "?",
			BackgroundColor3 = UiKit.C.white,
			MaxTextSize = 50,
			Parent = cauldronPanel,
		})
		local padding = box:FindFirstChildOfClass("UIPadding") :: UIPadding
		padding.PaddingBottom = UDim.new(0, 30) -- room for the name under the icon
		Ui.label({
			Name = "NameLabel",
			Size = UDim2.new(1, -8, 0, 18),
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Text = "",
			MaxTextSize = 15,
			Parent = box,
		})
		return box
	end
	local function symbol(x: number, text: string)
		Ui.label({
			Size = UDim2.fromOffset(40, 90),
			Position = UDim2.fromOffset(x, 28),
			Text = text,
			TextColor3 = UiKit.C.purpleText,
			MaxTextSize = 44,
			Parent = cauldronPanel,
		})
	end
	local boxA = pickBox(36)
	symbol(134, "+")
	local boxB = pickBox(182)
	symbol(280, "=")
	local mysteryBox = pickBox(328)
	mysteryBox.Text = "?"
	mysteryBox.AutoButtonColor = false
	mysteryBox.BackgroundColor3 = UiKit.C.ink
	mysteryBox.TextColor3 = UiKit.C.yellow
	local pairHint = Ui.label({
		Size = UDim2.new(1, -40, 0, 20),
		Position = UDim2.fromOffset(20, 124),
		Text = "",
		TextColor3 = UiKit.C.textDim,
		MaxTextSize = 16,
		Parent = cauldronPanel,
	})
	local mixButton = Ui.button({
		Size = UDim2.fromOffset(260, 52),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 150),
		Text = L.t("mix.button"),
		BackgroundColor3 = Ui.Colors.good,
		MaxTextSize = 34,
		Parent = cauldronPanel,
	})

	------------------------------------------------------------------ panels
	-- A kit panel (G17a): the title sits in a ribbon on the top edge (docs/arayuz/*.png); the
	-- returned label under it is for a changing subtitle (counts), empty at first.
	local function makePanel(title: string, ribbonColor: Color3?): (Frame, ScrollingFrame, TextLabel)
		local panel = Ui.make("Frame", {
			Size = UDim2.fromOffset(560, 340),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.47),
			BackgroundColor3 = Ui.Colors.panel,
			Visible = false,
			ZIndex = 5,
			Parent = gui,
		})
		Ui.corner(panel, 22)
		Ui.chunky(panel) -- kit: ink outline + hard shadow (G17a)
		UiKit.popOnShow(panel)
		UiKit.ribbon(panel, title, ribbonColor or UiKit.C.white, UiKit.C.ink)
		local titleLabel = Ui.label({
			Size = UDim2.new(1, -80, 0, 32),
			Position = UDim2.fromOffset(16, 24),
			Text = "",
			TextColor3 = UiKit.C.textDim,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 20,
			ZIndex = 5,
			Parent = panel,
		})
		local close = Ui.button({
			Size = UDim2.fromOffset(48, 48),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 14, 0, -14), -- the kit's round close button on the corner
			Text = "X",
			BackgroundColor3 = Ui.Colors.bad,
			Radius = UiKit.RADIUS.pill,
			ZIndex = 6,
			Parent = panel,
		})
		close.Activated:Connect(function()
			Sfx.play("ui.close")
			panel.Visible = false
			if openPanel == panel then
				openPanel = nil
			end
		end)
		local list = Ui.make("ScrollingFrame", {
			Size = UDim2.new(1, -24, 1, -64),
			Position = UDim2.fromOffset(12, 56),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 8,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
			ZIndex = 5,
			Parent = panel,
		})
		return panel, list, titleLabel
	end

	local function showPanel(panel: Frame)
		if not panel.Visible then
			Sfx.play("ui.open")
		end
		callbacks.onPanelOpened()
		if openPanel and openPanel ~= panel then
			openPanel.Visible = false
		end
		panel.Visible = true
		openPanel = panel
		cauldronPanel.Visible = false
	end

	local function hidePanel(panel: Frame)
		if panel.Visible then
			Sfx.play("ui.close")
		end
		panel.Visible = false
		if openPanel == panel then
			openPanel = nil
		end
	end

	local function clearList(list: ScrollingFrame)
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
	end

	local function rowFrame(list: ScrollingFrame, order: number): Frame
		local row = Ui.make("Frame", {
			Size = UDim2.new(1, -12, 0, 52),
			BackgroundColor3 = Ui.Colors.panelLight,
			LayoutOrder = order,
			ZIndex = 5,
			Parent = list,
		})
		Ui.corner(row, 10)
		return row
	end

	-- An ingredient from a zone this player has not opened yet (G16): shown with a lock.
	local function shopLocked(id: string): boolean
		return state ~= nil
			and state.progress ~= nil
			and not Progression.isIngredientOpen(id, state.progress.unlockedZones)
	end

	-- Shop: fixed coin prices, always visible before buying.
	local shopPanel, shopList = makePanel(L.t("shop.title"))
	Ui.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = shopList })
	local shopBuyButtons: { [string]: TextButton } = {}
	for order, id in Catalog.Ingredients do
		local info = Catalog.IngredientInfo[id]
		local row = rowFrame(shopList, order)
		local swatch = Ui.make("Frame", {
			Size = UDim2.fromOffset(36, 36),
			Position = UDim2.fromOffset(8, 8),
			BackgroundColor3 = Ui.rgb(info.color),
			ZIndex = 5,
			Parent = row,
		})
		Ui.corner(swatch, 18)
		Ui.label({
			Size = UDim2.new(0.5, -60, 1, -12),
			Position = UDim2.fromOffset(54, 6),
			Text = L.ingredient(id),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 5,
			Parent = row,
		})
		local buy = Ui.button({
			Size = UDim2.fromOffset(150, 48),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Text = L.t("shop.buy", { price = info.price }),
			BackgroundColor3 = Ui.Colors.good,
			ZIndex = 5,
			Parent = row,
		})
		buy.Activated:Connect(function()
			local coins = if state then state.coins else 0
			if shopLocked(id) then
				Sfx.play("ui.boop")
				local zone = Progression.zoneOfIngredient(id) or ""
				showNotice(L.t("notice.ZoneLockedShop", { zone = L.t("zone." .. zone) }))
				return
			end
			if coins < info.price then
				-- Not affordable: explain here; no empty request to the server.
				Sfx.play("ui.boop")
				showNotice(L.t("notice.NotEnoughCoinsFor", { price = info.price, coins = coins }))
				return
			end
			callbacks.onBuy(id)
		end)
		local selectedStroke = Ui.stroke(row, Ui.Colors.accent, 3)
		selectedStroke.Name = "Selected"
		selectedStroke.Enabled = false
		shopBuyButtons[id] = buy
	end

	-- Settings: one volume row per sound group, big - / + buttons for touch screens.
	-- Settings (docs/arayuz/Ayarlar.png): "Sound" rows with big - / + buttons around a bar,
	-- "Game" with the reduce-effects switch, the tour and the (automatic) language.
	local settingsPanel, settingsList = makePanel(L.t("settings.title"))
	settingsPanel.Size = UDim2.fromOffset(560, 380)
	Ui.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = settingsList })
	local function sectionLabel(textKey: string, order: number)
		Ui.label({
			Size = UDim2.new(1, -10, 0, 20),
			Text = L.t(textKey),
			TextColor3 = UiKit.C.textDim,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 16,
			LayoutOrder = order,
			ZIndex = 5,
			Parent = settingsList,
		})
	end
	sectionLabel("settings.sound", 0)
	-- Three bars (0-100): Music, Ambience, Effects (SoundCatalog.SETTINGS). Dragging or - / +
	-- changes the sound at once; the value is saved on the server when the finger lifts.
	local BAR_COLORS = { Music = UiKit.C.purple, Ambience = Color3.fromRGB(79, 195, 255), Effects = UiKit.C.yellow }
	local STEP = 0.05
	local volumeLevels: { [string]: number } = {}
	local volumesLoaded = false
	local volumeLabels: { [string]: TextLabel } = {}
	local volumeFills: { [string]: Frame } = {}
	local volumeKnobs: { [string]: Frame } = {}
	local function showVolume(name: string)
		local v = volumeLevels[name] or 0
		volumeLabels[name].Text = tostring(math.floor(v * 100 + 0.5))
		volumeFills[name].Size = UDim2.fromScale(v, 1)
		volumeKnobs[name].Position = UDim2.fromScale(v, 0.5)
	end
	local dragging: { name: string, track: GuiObject }? = nil
	local function setFromX(name: string, track: GuiObject, x: number)
		local width = math.max(track.AbsoluteSize.X, 1)
		local v = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
		volumeLevels[name] = math.floor(v * 100 + 0.5) / 100
		showVolume(name)
		Sfx.setVolumes(volumeLevels)
	end
	for order, name in SoundCatalog.SETTINGS do
		local row = UiKit.card({
			Size = UDim2.new(1, -12, 0, 60),
			LayoutOrder = order,
			ZIndex = 5,
			Parent = settingsList,
		})
		Ui.label({
			Size = UDim2.new(0, 120, 1, -UiKit.DEPTH),
			Position = UDim2.fromOffset(10, 0),
			Text = L.t("settings." .. name),
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 20,
			ZIndex = 5,
			Parent = row,
		})
		local function stepButton(x: UDim, text: string, delta: number)
			local b = Ui.button({
				Size = UDim2.fromOffset(48, 48),
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(x.Scale, x.Offset, 0.5, -2),
				Text = text,
				BackgroundColor3 = UiKit.C.track,
				MaxTextSize = 26,
				ZIndex = 5,
				Parent = row,
			})
			b.Activated:Connect(function()
				volumeLevels[name] = math.clamp(math.floor(((volumeLevels[name] or 0) + delta) * 100 + 0.5) / 100, 0, 1)
				showVolume(name)
				Sfx.setVolumes(volumeLevels)
				Sfx.play("ui.click")
				callbacks.onSetVolume(name, volumeLevels[name])
			end)
		end
		stepButton(UDim.new(0, 134), "−", -STEP)
		stepButton(UDim.new(1, -120), "+", STEP)
		-- Between the buttons: the bar; the whole strip is the drag target.
		local hit = Ui.make("TextButton", {
			Size = UDim2.new(1, -310, 0, 48),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 190, 0.5, -2),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 6,
			Parent = row,
		})
		local track = Ui.make("Frame", {
			Size = UDim2.new(1, -16, 0, 16),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundColor3 = UiKit.C.track,
			ZIndex = 5,
			Parent = hit,
		})
		UiKit.corner(track, UiKit.RADIUS.pill)
		UiKit.outline(track, 2)
		volumeFills[name] = Ui.make("Frame", {
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = BAR_COLORS[name] or UiKit.C.green,
			ZIndex = 5,
			Parent = track,
		})
		UiKit.corner(volumeFills[name], UiKit.RADIUS.pill)
		volumeKnobs[name] = Ui.make("Frame", {
			Size = UDim2.fromOffset(28, 28),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			BackgroundColor3 = UiKit.C.white,
			ZIndex = 6,
			Parent = track,
		})
		UiKit.corner(volumeKnobs[name], UiKit.RADIUS.pill)
		UiKit.outline(volumeKnobs[name])
		volumeLabels[name] = Ui.label({
			Size = UDim2.fromOffset(52, 40),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, -2),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Right,
			MaxTextSize = 20,
			ZIndex = 5,
			Parent = row,
		})
		hit.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
				dragging = { name = name, track = track }
				setFromX(name, track, input.Position.X)
			end
		end)
	end
	UserInputService.InputChanged:Connect(function(input)
		local kind = input.UserInputType
		if dragging and (kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch) then
			setFromX(dragging.name, dragging.track, input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if dragging and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
			local name = dragging.name
			dragging = nil
			Sfx.play("ui.click")
			callbacks.onSetVolume(name, volumeLevels[name])
		end
	end)

	sectionLabel("settings.game", 80)
	-- On/off cards (the whole card is the button): returns a function that shows a value.
	local function switchCard(text: string, order: number, onToggle: (boolean) -> ()): (boolean) -> ()
		local value = false
		local card = Ui.make("TextButton", {
			Size = UDim2.new(1, -12, 0, 60),
			BackgroundColor3 = UiKit.C.white,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = order,
			ZIndex = 5,
			Parent = settingsList,
		})
		UiKit.corner(card, UiKit.RADIUS.card)
		UiKit.chunky(card)
		Ui.label({
			Size = UDim2.new(1, -150, 1, -UiKit.DEPTH),
			Position = UDim2.fromOffset(10, 0),
			Text = text,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 18,
			ZIndex = 5,
			Parent = card,
		})
		local switch = Ui.make("Frame", {
			Size = UDim2.fromOffset(120, 40),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, -2),
			BackgroundColor3 = UiKit.C.track,
			ZIndex = 5,
			Parent = card,
		})
		UiKit.corner(switch, UiKit.RADIUS.pill)
		UiKit.outline(switch)
		local knob = Ui.make("Frame", {
			Size = UDim2.fromOffset(30, 30),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 5, 0.5, 0),
			BackgroundColor3 = UiKit.C.white,
			ZIndex = 6,
			Parent = switch,
		})
		UiKit.corner(knob, UiKit.RADIUS.pill)
		UiKit.outline(knob)
		local label = Ui.label({
			Size = UDim2.new(1, -44, 1, 0),
			Position = UDim2.fromOffset(40, 0),
			Text = "",
			MaxTextSize = 16,
			ZIndex = 6,
			Parent = switch,
		})
		local function show(on: boolean)
			value = on
			switch.BackgroundColor3 = if on then UiKit.C.green else UiKit.C.track
			knob.Position = if on then UDim2.new(1, -35, 0.5, 0) else UDim2.new(0, 5, 0.5, 0)
			label.Position = if on then UDim2.fromOffset(4, 0) else UDim2.fromOffset(40, 0)
			label.Text = L.t(if on then "settings.on" else "settings.off")
		end
		show(false)
		card.Activated:Connect(function()
			Sfx.play("ui.click")
			show(not value)
			onToggle(value)
		end)
		return show
	end
	local reduceEffects = false
	local showReduce = switchCard(
		L.t("settings.reduceEffects") .. "  " .. L.t("settings.reduceHint"),
		90,
		function(on: boolean)
			reduceEffects = on
			callbacks.onReduceEffects(on)
		end
	)
	-- "No snowballs at me" (G18e): they fly through you and land behind.
	local noSnowballs = false
	local showNoSnowballs = switchCard(L.t("settings.noSnowballs"), 95, function(on: boolean)
		noSnowballs = on
		callbacks.onNoSnowballs(on)
	end)

	-- Bottom row: watch the tour again (yellow) and the language (set by Roblox, information only).
	local bottomRow = Ui.make("Frame", {
		Size = UDim2.new(1, -12, 0, 56),
		BackgroundTransparency = 1,
		LayoutOrder = 100,
		Parent = settingsList,
	})
	local replayButton = Ui.button({
		Size = UDim2.new(0.5, -6, 0, 52),
		Text = L.t("settings.replayIntro"),
		BackgroundColor3 = UiKit.C.yellow,
		MaxTextSize = 20,
		ZIndex = 5,
		Parent = bottomRow,
	})
	replayButton.Activated:Connect(function()
		Sfx.play("ui.click")
		hidePanel(settingsPanel)
		callbacks.onReplayIntro()
	end)
	local languageLabel = Ui.label({
		Size = UDim2.new(0.5, -6, 0, 48),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		BackgroundTransparency = 0,
		BackgroundColor3 = UiKit.C.track,
		Text = L.t("settings.language"),
		MaxTextSize = 18,
		ZIndex = 5,
		Parent = bottomRow,
	})
	UiKit.corner(languageLabel, UiKit.RADIUS.card)
	UiKit.outline(languageLabel)

	local itemsPanel, itemsList, itemsTitle = makePanel(L.t("items.title"))
	Ui.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = itemsList })
	-- Two tabs: Pets (first) and Gear.
	itemsTitle.Size = UDim2.new(1, -330, 0, 40)
	local itemsKind = "Pet"
	local itemTabs: { [string]: TextButton } = {}
	for k, kind in { "Pet", "Gear" } do
		itemTabs[kind] = Ui.button({
			Size = UDim2.fromOffset(120, 48),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -60 - (2 - k) * 128, 0, 6),
			Text = if kind == "Pet" then L.t("items.tabPet") else L.t("items.tabGear"),
			BackgroundColor3 = Ui.Colors.blue,
			ZIndex = 5,
			Parent = itemsPanel,
		})
	end

	-- Discovery Book (docs/arayuz/Defter.png): cream page, three tabs, the count with a bar,
	-- a grid of recipe cards (round picture, name, rarity pill; unknown ones "???" / "? + ?").
	local bookPanel, bookList, bookTitle = makePanel(L.t("book.ribbon"), UiKit.C.yellow)
	bookPanel.Size = UDim2.fromOffset(640, 390)
	bookPanel.BackgroundColor3 = UiKit.C.cream
	bookList.Position = UDim2.fromOffset(12, 96)
	bookList.Size = UDim2.new(1, -24, 1, -128)
	Ui.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(112, 150),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = bookList,
	})
	bookTitle.AnchorPoint = Vector2.new(1, 0)
	bookTitle.Size = UDim2.fromOffset(220, 22)
	bookTitle.Position = UDim2.new(1, -60, 0, 34)
	bookTitle.TextXAlignment = Enum.TextXAlignment.Right
	bookTitle.TextColor3 = UiKit.C.ink
	local bookBar = UiKit.progressBar({
		Size = UDim2.fromOffset(220, 14),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -60, 0, 60),
		ZIndex = 5,
		Parent = bookPanel,
	})
	bookBar.fill.BackgroundColor3 = UiKit.C.yellow
	Ui.label({
		Size = UDim2.new(1, -24, 0, 22),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -8),
		Text = L.t("book.footer"),
		TextColor3 = UiKit.C.textDim,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 14,
		ZIndex = 5,
		Parent = bookPanel,
	})
	local mapList = bookList:Clone()
	mapList.Name = "MapList"
	mapList:ClearAllChildren()
	mapList.Visible = false
	mapList.Parent = bookPanel
	Ui.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = mapList })
	-- Tabs: Recipes, Map, Shiny; the open one is purple.
	local bookTabs: { [string]: TextButton } = {}
	for order, page in { "recipes", "map", "shiny" } do
		bookTabs[page] = Ui.button({
			Size = UDim2.fromOffset(120, 48),
			Position = UDim2.fromOffset(16 + (order - 1) * 128, 30),
			Text = L.t(({ recipes = "book.tabRecipes", map = "book.tabMap", shiny = "book.tabShiny" })[page]),
			BackgroundColor3 = UiKit.C.white,
			MaxTextSize = 18,
			ZIndex = 5,
			Parent = bookPanel,
		})
	end
	-- Book pages: "recipes", "map" and (G16) "shiny"; the tab button names the next one.
	local bookPage = "recipes"
	local shinyList = bookList:Clone()
	shinyList.Name = "ShinyList"
	shinyList:ClearAllChildren()
	shinyList.Visible = false
	shinyList.Parent = bookPanel
	Ui.make("UIGridLayout", {
		CellSize = UDim2.new(0.5, -6, 0, 40),
		CellPadding = UDim2.fromOffset(6, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = shinyList,
	})

	------------------------------------------------------------------ rendering
	local function renderCauldronPanel()
		local brewing = state ~= nil and state.isBrewing
		cauldronPanel.Visible = PanelGate.canOpen(panelGate, nearCauldron) and not brewing and openPanel == nil
		local inventory = if state then state.inventory else {}
		local picked: { string } = {}
		for index, box in { boxA, boxB } do
			local id = inventory[selected[index] or 0]
			local info = id and Catalog.IngredientInfo[id]
			box.Text = if info then info.icon else "?"
			box.BackgroundColor3 = if info then UiKit.C.white else Ui.Colors.slotEmpty
			local name = box:FindFirstChild("NameLabel") :: TextLabel
			name.Text = if id then L.ingredient(id) else ""
			if id then
				table.insert(picked, id)
			end
		end
		-- "Not tried yet - maybe a new discovery!" or what this pair makes.
		local key = if #picked == 2 then Catalog.makeKey(picked[1], picked[2]) else nil
		local known = if key and state then state.discovered[key] else nil
		pairHint.Text = if known
			then L.t("mix.knownPair", { name = L.result(known) })
			elseif key then L.t("mix.newPair")
			else ""
		local hasEgg = state ~= nil and state.hasEgg == true
		local ready = #selected == 2 and not hasEgg
		mixButton.BackgroundColor3 = if ready then Ui.Colors.good else Ui.Colors.slotEmpty
		mixButton.Text = if hasEgg
			then L.t("notice.EggPending")
			elseif ready then L.t("mix.button")
			elseif #inventory < 2 then L.t("mix.needTwo")
			else L.t("mix.tapTwo")
	end

	-- Places the HUD parts for the current screen (Shared.UiLayout.hud, in design px).
	local EMPTY_SLOT_LINE = Color3.fromRGB(107, 92, 158) -- the kit's dashed empty-slot line
	local laidOutBag = 0
	local function layout()
		local scale = math.max(UiKit.scale, 0.01)
		local w, h = gui.AbsoluteSize.X / scale, gui.AbsoluteSize.Y / scale
		if w <= 0 or h <= 0 then
			return
		end
		laidOutBag = bagSize()
		local rects = UiLayout.hud(w, h, laidOutBag)
		local function place(obj: GuiObject, name: string)
			local r = rects[name]
			obj.AnchorPoint = Vector2.new(0, 0)
			obj.Position = UDim2.fromOffset(r.x, r.y)
		end
		place(coinsPill, "coins")
		place(boutiqueButton, "menuBoutique")
		place(bookButton, "menuBook")
		place(meButton, "menuMe")
		place(itemsButton, "menuItems")
		place(settingsButton, "menuSettings")
		local r = rects.bag
		bottom.AnchorPoint = Vector2.new(0, 0)
		bottom.Size = UDim2.fromOffset(r.w, bagHeight + 40)
		bottom.Position = UDim2.fromOffset(r.x, r.y + r.h - (bagHeight + 40))
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	local function renderSlots()
		local inventory = if state then state.inventory else {}
		-- Big Bag upgrade (G16): more slots; the row scrolls past what fits (Shared.UiLayout).
		local size = bagSize()
		if size ~= laidOutBag then
			layout()
		end
		for i = 1, Progression.MAX_BAG do
			local button = slotButtons[i]
			button.Visible = i <= size
			local id = inventory[i]
			local iconLabel = button:FindFirstChild("Icon") :: TextLabel
			local nameLabel = button:FindFirstChild("Name") :: TextLabel
			if id then
				local info = Catalog.IngredientInfo[id]
				iconLabel.Text = info.icon
				nameLabel.Text = L.ingredient(id)
				button.BackgroundColor3 = UiKit.C.white
				button.BackgroundTransparency = 0
			else
				iconLabel.Text = ""
				nameLabel.Text = ""
				button.BackgroundColor3 = UiKit.C.white
				button.BackgroundTransparency = 0.88 -- the kit's empty slot: faint, lilac outline
			end
			local picked = table.find(selected, i) ~= nil
			slotStrokes[i].Color = if picked then UiKit.C.yellow elseif id then UiKit.C.ink else EMPTY_SLOT_LINE
			slotStrokes[i].Thickness = if picked then 4 else 3
		end
		renderCauldronPanel()
	end

	local function renderStatus()
		if not state then
			statusLabel.Text = L.t("hud.loading")
			return
		end
		if state.isBrewing then
			return -- the brew loop writes the status
		end
		if #state.inventory < 2 then
			statusLabel.Text = L.t("status.collect")
		elseif #selected < 2 then
			statusLabel.Text = L.t("status.pick")
		else
			local a = L.ingredient(state.inventory[selected[1]])
			local b = L.ingredient(state.inventory[selected[2]])
			statusLabel.Text = L.t("status.pair", { a = a, b = b })
		end
	end

	local function renderItems()
		clearList(itemsList)
		if not state then
			return
		end
		for kind, tab in itemTabs do
			tab.BackgroundColor3 = if kind == itemsKind then Ui.Colors.good else Ui.Colors.panelLight
		end
		local ids = {}
		for id in state.collection do
			local info = Catalog.Results[id]
			if info and info.kind == itemsKind then
				table.insert(ids, id)
			end
		end
		table.sort(ids, function(x, y)
			return L.result(x) < L.result(y)
		end)
		if #ids == 0 then
			Ui.label({
				Size = UDim2.new(1, -12, 0, 40),
				Text = if next(state.collection) == nil
					then L.t("items.empty")
					elseif itemsKind == "Pet" then L.t("items.emptyPet")
					else L.t("items.emptyGear"),
				TextColor3 = Ui.Colors.textDim,
				ZIndex = 5,
				Parent = itemsList,
			})
			return
		end
		for order, id in ids do
			local info = Catalog.Results[id]
			local count = state.collection[id]
			local row = rowFrame(itemsList, order)
			Ui.label({
				Size = UDim2.new(1, -290, 0, 26),
				Position = UDim2.fromOffset(10, 4),
				Text = L.t("items.count", { name = L.result(id), count = count }),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
				Parent = row,
			})
			Ui.label({
				Size = UDim2.new(1, -290, 0, 18),
				Position = UDim2.fromOffset(10, 30),
				Text = L.t("items.meta", { rarity = L.t("rarity." .. info.rarity), kind = L.t("kind." .. info.kind) }),
				TextColor3 = RARITY_COLORS[info.rarity],
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
				Parent = row,
			})
			local itemSlot = Slots.slotOf(id) or "Follower"
			local isEquipped = state.wearing[itemSlot] == id
			local equip = Ui.button({
				Size = UDim2.fromOffset(120, 48),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -150, 0.5, 0),
				Text = if isEquipped
					then L.t("items.unequip")
					elseif PetEquip.isPet(id) then L.t("items.equipPet")
					else L.t("items.equip"),
				BackgroundColor3 = if isEquipped then Ui.Colors.panel else Ui.Colors.blue,
				ZIndex = 5,
				Parent = row,
			})
			equip.Activated:Connect(function()
				Sfx.play(if isEquipped then "equip.off" else "equip.on")
				callbacks.onEquip(itemSlot, if isEquipped then "" else id)
			end)
			-- Two taps to sell, so nothing is sold by accident.
			local sellText = L.t("items.sell", { value = state.sellValues[id] or 0 })
			local sell = Ui.button({
				Size = UDim2.fromOffset(134, 48),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				Text = sellText,
				BackgroundColor3 = Ui.Colors.accent,
				TextColor3 = Ui.Colors.text,
				ZIndex = 5,
				Parent = row,
			})
			local armedAt = -math.huge
			sell.Activated:Connect(function()
				local now = os.clock()
				if now - armedAt <= SELL_CONFIRM_SECONDS then
					armedAt = -math.huge
					sell.Text = sellText
					callbacks.onSell(id)
				else
					armedAt = now
					sell.Text = L.t("items.confirmSell")
					task.delay(SELL_CONFIRM_SECONDS, function()
						if sell.Parent and armedAt == now then
							sell.Text = sellText
						end
					end)
				end
			end)
		end
	end

	-- Small 3D picture of a result for the book: in colour when found, a black silhouette when not.
	local function bookPicture(cell: Frame, resultId: string, found: boolean)
		local view = Ui.make("ViewportFrame", {
			Size = UDim2.fromOffset(50, 50),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -4, 0.5, 0),
			BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(200, 200, 210),
			LightColor = Color3.fromRGB(255, 255, 255),
			ZIndex = 5,
			Parent = cell,
		})
		local model = Models.make(resultId)
		if not model then
			return
		end
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and not found then
				d.Color = Color3.fromRGB(12, 10, 18)
				d.Material = Enum.Material.SmoothPlastic
			elseif d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Smoke") then
				d:Destroy()
			end
		end
		model:PivotTo(CFrame.new() * CFrame.Angles(0, math.rad(-25), 0))
		model.Parent = view
		local _, size = model:GetBoundingBox()
		local camera = Instance.new("Camera")
		camera.FieldOfView = 40
		local distance = math.max(size.X, size.Y, size.Z) * 1.9
		camera.CFrame = CFrame.lookAt(Vector3.new(0, size.Y * 0.15, -distance), Vector3.new())
		camera.Parent = view
		view.CurrentCamera = camera
	end

	local function renderBook()
		clearList(bookList)
		local discovered = if state then state.discovered else {}
		local entries = Catalog.getBookEntries(discovered, if state then state.recipeCount else 0)
		local found = 0
		for order, entry in entries do
			if entry.found then
				found += 1
			end
			local rarity = if entry.resultId then Catalog.Results[entry.resultId].rarity else nil
			local cell = UiKit.card({
				BackgroundColor3 = if entry.found
					then UiKit.C.white
					elseif entry.secretCard then Color3.fromRGB(205, 228, 255)
					else Color3.fromRGB(232, 216, 186),
				LayoutOrder = order,
				ZIndex = 5,
				Parent = bookList,
			})
			-- Round picture: the model in colour, a silhouette, or a dashed "?" for unknown ones.
			local circle = Ui.make("Frame", {
				Size = UDim2.fromOffset(72, 72),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 8),
				BackgroundColor3 = if entry.found and rarity
					then (RARITY_COLORS[rarity] :: Color3):Lerp(Color3.new(1, 1, 1), 0.55)
					else Color3.fromRGB(222, 204, 170),
				ZIndex = 5,
				Parent = cell,
			})
			UiKit.corner(circle, UiKit.RADIUS.pill)
			UiKit.outline(circle, if entry.found then 3 else 2)
			local pictureId = entry.resultId or entry.silhouetteId
			if pictureId then
				bookPicture(circle, pictureId, entry.found)
				local view = circle:FindFirstChildOfClass("ViewportFrame")
				if view then
					view.AnchorPoint = Vector2.new(0.5, 0.5)
					view.Position = UDim2.fromScale(0.5, 0.5)
					view.Size = UDim2.fromScale(1, 1)
				end
			else
				Ui.label({
					Size = UDim2.fromScale(1, 1),
					Text = if entry.secretCard then "❄️" else "?",
					TextColor3 = Color3.fromRGB(140, 120, 90),
					MaxTextSize = 40,
					ZIndex = 6,
					Parent = circle,
				})
			end
			Ui.label({
				Size = UDim2.new(1, -8, 0, 36),
				Position = UDim2.fromOffset(4, 84),
				Text = if entry.found and entry.resultId
					then L.result(entry.resultId)
					elseif entry.secretCard then L.t("book.secretWinter")
					else L.t("book.hidden"),
				TextColor3 = if entry.found then Ui.Colors.text else Ui.Colors.textDim,
				TextWrapped = true,
				MaxTextSize = 16,
				ZIndex = 5,
				Parent = cell,
			})
			if entry.found and rarity then
				local pill = Ui.label({
					Size = UDim2.fromOffset(64, 18),
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -10),
					BackgroundTransparency = 0,
					BackgroundColor3 = RARITY_COLORS[rarity],
					Text = rarity,
					MaxTextSize = 13,
					ZIndex = 5,
					Parent = cell,
				})
				UiKit.corner(pill, UiKit.RADIUS.pill)
			else
				Ui.label({
					Size = UDim2.new(1, -8, 0, 18),
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -10),
					Text = if entry.a and entry.b
						then L.t("book.pair", { a = L.ingredient(entry.a), b = L.ingredient(entry.b) })
						elseif entry.secretCard then L.t("book.secretHint")
						else L.t("book.hiddenPair"),
					TextColor3 = Ui.Colors.textDim,
					MaxTextSize = 13,
					ZIndex = 5,
					Parent = cell,
				})
			end
			-- Shiny copy found (G16): a small yellow tag on the card's top edge.
			local shinyFound = state and state.progress and state.progress.shinyFound
			if entry.resultId and shinyFound and shinyFound[entry.resultId] then
				local tag = Ui.label({
					Size = UDim2.fromOffset(70, 20),
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0),
					BackgroundTransparency = 0,
					BackgroundColor3 = UiKit.C.yellow,
					Text = L.t("book.shinyTag"),
					MaxTextSize = 13,
					ZIndex = 7,
					Parent = cell,
				})
				UiKit.corner(tag, UiKit.RADIUS.pill)
				UiKit.outline(tag, 2)
			end
		end
		local percent = if state then state.completion else 0
		bookTitle.Text = L.t("book.count", { found = found, total = #entries, percent = percent })
		bookBar.set(if #entries > 0 then found / #entries else 0)
	end

	-- Map page: element TYPES found per zone (never where they are); unknown ones are "?".
	local function renderMap()
		clearList(mapList)
		local summary = SecretSpots.mapSummary(if state and state.secretSpots then state.secretSpots else {})
		local found, total = 0, 0
		Ui.label({
			Size = UDim2.new(1, -10, 0, 40),
			Text = L.t("map.hint"),
			TextColor3 = Ui.Colors.textDim,
			MaxTextSize = 16,
			TextWrapped = true,
			LayoutOrder = 0,
			ZIndex = 5,
			Parent = mapList,
		})
		for order, zone in summary do
			found += zone.found
			total += zone.total
			local row = Ui.make("Frame", {
				Size = UDim2.new(1, -10, 0, 66),
				BackgroundColor3 = Ui.Colors.panelLight,
				LayoutOrder = order,
				ZIndex = 5,
				Parent = mapList,
			})
			Ui.corner(row, 10)
			if zone.complete then
				Ui.stroke(row, Ui.Colors.good, 2)
			end
			Ui.label({
				Size = UDim2.new(0.42, 0, 0, 28),
				Position = UDim2.fromOffset(10, 4),
				Text = L.t("map.zone", { zone = L.t("zone." .. zone.zone), found = zone.found, total = zone.total }),
				TextXAlignment = Enum.TextXAlignment.Left,
				MaxTextSize = 20,
				ZIndex = 5,
				Parent = row,
			})
			Ui.label({
				Size = UDim2.new(0.42, 0, 0, 24),
				Position = UDim2.fromOffset(10, 36),
				Text = if zone.complete then L.t("map.complete") else "",
				TextColor3 = Ui.Colors.good,
				TextXAlignment = Enum.TextXAlignment.Left,
				MaxTextSize = 16,
				ZIndex = 5,
				Parent = row,
			})
			for k, element in zone.elements do
				local info = Catalog.IngredientInfo[element.id]
				local chip = Ui.label({
					Size = UDim2.new(0.27, -6, 0, 54),
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1 - (#zone.elements - k) * 0.28, -8, 0.5, 0),
					BackgroundTransparency = 0,
					BackgroundColor3 = if element.found
						then Ui.rgb(info.color):Lerp(Color3.new(0, 0, 0), 0.45)
						else Ui.Colors.slotEmpty,
					Text = if element.found then info.icon .. " " .. L.ingredient(element.id) else L.t("map.unknown"),
					MaxTextSize = 18,
					TextWrapped = true,
					ZIndex = 5,
					Parent = row,
				})
				Ui.corner(chip, 8)
			end
		end
		bookTitle.Text = L.t("map.title", { found = found, total = total })
	end

	-- Shiny page (G16): every result, gold when its Shiny was found; a hint before the end game.
	local function renderShiny()
		clearList(shinyList)
		local progress = if state then state.progress else nil
		local shinies = if progress then progress.shinyFound else {}
		local found, total = 0, 0
		if not progress or not progress.allFound then
			Ui.label({
				Size = UDim2.new(1, -10, 0, 40),
				Text = L.t("book.shinyHint"),
				TextColor3 = Ui.Colors.textDim,
				MaxTextSize = 16,
				TextWrapped = true,
				LayoutOrder = 0,
				ZIndex = 5,
				Parent = shinyList,
			})
		end
		local ids = {}
		for id in Catalog.Results do
			if id ~= Catalog.GLOOP then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		for order, id in ids do
			total += 1
			local has = shinies[id] == true
			if has then
				found += 1
			end
			local chip = Ui.label({
				BackgroundTransparency = 0,
				BackgroundColor3 = if has then UiKit.C.yellow else Ui.Colors.slotEmpty,
				Text = if has then L.t("book.shinyItem", { name = L.result(id) }) else L.t("book.hidden"),
				TextColor3 = if has then Ui.Colors.text else Ui.Colors.textDim,
				MaxTextSize = 16,
				LayoutOrder = order,
				ZIndex = 5,
				Parent = shinyList,
			})
			Ui.corner(chip, 8)
		end
		bookTitle.Text = L.t("book.shinyTitle", { found = found, total = total })
	end

	local function setBookPage(page: string)
		bookPage = page
		bookList.Visible = page == "recipes"
		mapList.Visible = page == "map"
		shinyList.Visible = page == "shiny"
		for name, tab in bookTabs do
			tab.BackgroundColor3 = if name == page then UiKit.C.purpleText else UiKit.C.white
			tab.TextColor3 = if name == page then UiKit.C.white else UiKit.C.ink
		end
		bookBar.frame.Visible = page == "recipes"
		if page == "map" then
			renderMap()
		elseif page == "shiny" then
			renderShiny()
		else
			renderBook()
		end
	end
	for name, tab in bookTabs do
		tab.Activated:Connect(function()
			Sfx.play("ui.click")
			setBookPage(name)
		end)
	end

	local function renderShop()
		local coins = if state then state.coins else 0
		for id, button in shopBuyButtons do
			local price = Catalog.IngredientInfo[id].price
			local affordable = coins >= price
			if shopLocked(id) then
				local zone = Progression.zoneOfIngredient(id) or ""
				button.BackgroundColor3 = Ui.Colors.slotEmpty
				button.Text = L.t("shop.locked", { need = Progression.ZONE_UNLOCKS[zone] or 0 })
			else
				button.BackgroundColor3 = if affordable then Ui.Colors.good else Ui.Colors.slotEmpty
				button.Text = if affordable
					then L.t("shop.buy", { price = price })
					else L.t("shop.missing", { missing = price - coins })
			end
		end
	end

	local function render()
		if state then
			if not holdCoins then
				shownCoins = state.coins
				coinsLabel.Text = tostring(shownCoins)
			end
		end
		renderSlots()
		renderStatus()
		renderShop()
		if itemsPanel.Visible then
			renderItems()
		end
		if bookPanel.Visible then
			setBookPage(bookPage)
		end
	end

	------------------------------------------------------------------ slots + mix
	for i = 1, Progression.MAX_BAG do
		local button = Ui.button({
			Size = UDim2.fromOffset(SLOT, SLOT),
			Text = "",
			BackgroundColor3 = Ui.Colors.slotEmpty,
			LayoutOrder = i,
			Depth = 0,
			Parent = bag,
		})
		Ui.label({
			Name = "Icon",
			Size = UDim2.new(1, 0, 0.68, 0),
			Text = "",
			MaxTextSize = 30,
			Parent = button,
		})
		Ui.label({
			Name = "Name",
			Size = UDim2.new(1, 0, 0.32, 0),
			Position = UDim2.fromScale(0, 0.68),
			Text = "",
			MaxTextSize = 12,
			Parent = button,
		})
		-- The kit outline doubles as the selection ring: yellow and thicker when picked.
		slotStrokes[i] = button:FindFirstChildOfClass("UIStroke") :: UIStroke
		button.Activated:Connect(function()
			if not state or not state.inventory[i] then
				return
			end
			selected = Selection.toggle(selected, i, 2)
			Sfx.play("ui.pop")
			renderSlots()
			renderStatus()
		end)
		slotButtons[i] = button
	end

	local hud = {}

	hud.notice = showNotice
	hud.bagSize = bagSize

	function hud.tryMix()
		if not state then
			return
		end
		if state.isBrewing then
			hud.notice(L.t("notice.AlreadyBrewing"))
			return
		end
		if state.hasEgg then
			Sfx.play("ui.boop")
			hud.notice(L.t("notice.EggPending"))
			return
		end
		if #selected < 2 then
			Sfx.play("ui.boop")
			hud.notice(L.t("notice.selectTwo"))
			return
		end
		callbacks.onMix(selected[1], selected[2])
		selected = {}
		renderSlots()
	end

	mixButton.Activated:Connect(hud.tryMix)
	equipNowButton.Activated:Connect(function()
		if equipNowId then
			Sfx.play("equip.on")
			callbacks.onEquip(Slots.slotOf(equipNowId) or "Follower", equipNowId)
			resultFrame.Visible = false
		end
	end)
	for index, box in { boxA, boxB } do
		box.Activated:Connect(function()
			if selected[index] then
				table.remove(selected, index)
				renderSlots()
				renderStatus()
			end
		end)
	end

	function hud.setGuide(text: string?)
		guideLabel.Visible = text ~= nil
		guideLabel.Text = text or ""
	end

	-- Called a few times per second with whether the player stands next to the cauldron.
	function hud.setNearCauldron(near: boolean)
		if near == nearCauldron then
			return
		end
		nearCauldron = near
		PanelGate.setNear(panelGate, near)
		-- Arriving with nothing picked: pre-select a good pair (a new recipe if the bag has one).
		if near and state and #selected < 2 and not state.isBrewing then
			local pair = Tutorial.suggestPair(state.inventory, state.guidePartners)
			if pair then
				selected = pair
			end
		end
		renderSlots()
		renderStatus()
	end

	-- The mix show started (BrewStarted): the panel stays shut until it is over.
	function hud.beginShow()
		PanelGate.mixStarted(panelGate, os.clock())
	end

	-- The show's result (card, egg flight) is out; the show ends once the screen is quiet.
	function hud.resultShown()
		PanelGate.resultShown(panelGate)
	end

	-- The player pressed the Mix prompt.
	function hud.promptMix()
		PanelGate.prompt(panelGate)
		hud.setNearCauldron(true)
	end

	function hud.isNearCauldron(): boolean
		return nearCauldron
	end

	function hud.getState(): ClientState?
		return state
	end

	function hud.showCountdown(n: number)
		countdownLabel.Text = tostring(n)
		countdownLabel.Visible = true
		countdownScale.Scale = 1.8
		TweenService:Create(countdownScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.delay(0.9, function()
			if countdownLabel.Text == tostring(n) then
				countdownLabel.Visible = false
			end
		end)
	end

	-- Keep the coin counter still until the reveal flies the reward in.
	function hud.holdCoins(hold: boolean)
		holdCoins = hold
		if not hold then
			render()
		end
	end

	for kind, tab in itemTabs do
		tab.Activated:Connect(function()
			Sfx.play("ui.click")
			itemsKind = kind
			renderItems()
		end)
	end

	itemsButton.Activated:Connect(function()
		if itemsPanel.Visible then
			hidePanel(itemsPanel)
		else
			renderItems()
			showPanel(itemsPanel)
		end
	end)

	settingsButton.Activated:Connect(function()
		if settingsPanel.Visible then
			hidePanel(settingsPanel)
		else
			-- Saved values once; after that the sliders keep their own (newer) values.
			if not volumesLoaded and state then
				volumesLoaded = true
				local saved = SoundCatalog.sanitizeVolumes(state.volumes)
				for name, v in saved do
					volumeLevels[name] = v
				end
			end
			for _, name in SoundCatalog.SETTINGS do
				volumeLevels[name] = volumeLevels[name] or SoundCatalog.DEFAULT_SETTINGS[name]
				showVolume(name)
			end
			showPanel(settingsPanel)
		end
	end)

	bookButton.Activated:Connect(function()
		if bookPanel.Visible then
			hidePanel(bookPanel)
		else
			setBookPage(bookPage)
			showPanel(bookPanel)
		end
	end)

	-- Opens the shop; with an ingredient id, that row is highlighted and scrolled into view.
	function hud.openShop(selectedIngredient: string?)
		renderShop()
		showPanel(shopPanel)
		for id, button in shopBuyButtons do
			local row = button.Parent :: Frame
			local stroke = row:FindFirstChild("Selected") :: UIStroke?
			if stroke then
				stroke.Enabled = id == selectedIngredient
			end
			if id == selectedIngredient then
				shopList.CanvasPosition = Vector2.new(
					0,
					math.max(0, row.AbsolutePosition.Y - shopList.AbsolutePosition.Y + shopList.CanvasPosition.Y - 10)
				)
			end
		end
	end

	function hud.closeShop()
		hidePanel(shopPanel)
	end

	-- Closes whichever HUD panel is open (the Boutique / character screen opened over it).
	function hud.closePanels()
		if openPanel then
			hidePanel(openPanel)
		end
	end

	function hud.setState(newState: ClientState)
		local oldInventory = if state then state.inventory else {}
		local changed = #oldInventory ~= #newState.inventory
		for i, id in newState.inventory do
			if oldInventory[i] ~= id then
				changed = true
			end
		end
		state = newState
		if reduceEffects ~= newState.reduceEffects then
			reduceEffects = newState.reduceEffects
			showReduce(reduceEffects)
		end
		if noSnowballs ~= newState.noSnowballs then
			noSnowballs = newState.noSnowballs == true
			showNoSnowballs(noSnowballs)
		end
		if changed then
			-- Slot numbers shift when items are removed, so old picks may point at other items.
			selected = {}
		end
		if newState.isBrewing then
			brewEndsAt = os.clock() + newState.brewSecondsLeft
			-- The bar fills by a tween (no per-frame code): from where it is now to full.
			local total = Config.BREW_SECONDS
			local left = math.max(0, newState.brewSecondsLeft)
			brewFill.Size = UDim2.fromScale(math.clamp(1 - left / total, 0, 1), 1)
			TweenService
				:Create(brewFill, TweenInfo.new(left, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) })
				:Play()
		end
		render()
	end

	------------------------------------------------------------------ "+1" flights (FlyTarget)
	-- A new item's icon flies on a curve to where it now lives; the target pops, "+1" rises,
	-- and Items/Book keep a red "new" dot until opened (docs/mix-efektleri-tasarim.md section 3).
	local arrivals: FlyTarget.Counter = {}
	local newDots: { [GuiObject]: Frame } = {}
	for _, button in { itemsButton, bookButton } do
		newDots[button] = Ui.make("Frame", {
			Name = "NewDot",
			Size = UDim2.fromOffset(14, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -4, 0, 4),
			BackgroundColor3 = Color3.fromRGB(235, 60, 70),
			Visible = false,
			ZIndex = 6,
			Parent = button,
		})
		Ui.corner(newDots[button], 7)
		button.Activated:Connect(function()
			newDots[button].Visible = false
		end)
	end

	local function guiScale(): number
		return (gui:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	end

	local function centerOf(object: GuiObject): Vector2
		return (object.AbsolutePosition + object.AbsoluteSize / 2) / guiScale()
	end

	local function targetObject(target: FlyTarget.Target): GuiObject
		if target.kind == "slot" then
			return slotButtons[target.index :: number] or bag
		elseif target.kind == "book" then
			return bookButton
		elseif target.kind == "items" or target.kind == "wardrobe" then
			return itemsButton
		end
		return bag
	end

	local function pop(object: GuiObject)
		local scale = object:FindFirstChild("FlyPop") :: UIScale?
		if not scale then
			scale = Ui.make("UIScale", { Name = "FlyPop", Parent = object }) :: UIScale
		end
		local s = scale :: UIScale
		local up = TweenService:Create(s, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.2 })
		up.Completed:Once(function()
			TweenService:Create(s, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		end)
		up:Play()
	end

	local function risePlus(object: GuiObject, count: number)
		local at = centerOf(object)
		local plus = Ui.label({
			Size = UDim2.fromOffset(60, 30),
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(at.X, at.Y - object.AbsoluteSize.Y / (2 * guiScale())),
			Text = "+" .. count,
			TextColor3 = GOLD, -- over the world: gold with an ink outline
			MaxTextSize = 24, -- at least 18 pt on phones (4.9)
			ZIndex = 10,
			Parent = gui,
		})
		local plusStroke = Ui.make("UIStroke", { Thickness = 2, Parent = plus })
		TweenService:Create(plusStroke, TweenInfo.new(0.6), { Transparency = 1 }):Play()
		local t = TweenService:Create(
			plus,
			TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = plus.Position - UDim2.fromOffset(0, 36), TextTransparency = 1 }
		)
		t:Play()
		t.Completed:Once(function()
			plus:Destroy()
		end)
	end

	local function arrive(target: FlyTarget.Target)
		local object = targetObject(target)
		pop(object)
		risePlus(object, FlyTarget.arrive(arrivals, FlyTarget.key(target), os.clock()))
		local dot = newDots[object]
		if dot then
			dot.Visible = true
		end
		if target.kind == "slot" then
			local stroke = slotStrokes[target.index :: number]
			if stroke and not stroke.Enabled then
				stroke.Enabled = true
				task.delay(0.4, function()
					renderSlots() -- back to the real selection outline
				end)
			end
		end
	end

	-- Moves `icon` from `from` to `to` (GUI offsets) on the curve, then calls `done`.
	local function flyIcon(icon: TextLabel, from: Vector2, to: Vector2, seconds: number, done: () -> ())
		local progress = Instance.new("NumberValue")
		local a, b = { x = from.X, y = from.Y }, { x = to.X, y = to.Y }
		local lift = math.clamp((to - from).Magnitude * 0.35, 40, 160)
		progress.Changed:Connect(function(t: number)
			local x, y = FlyTarget.curve(a, b, lift, t)
			icon.Position = UDim2.fromOffset(x, y)
		end)
		local tween = TweenService:Create(
			progress,
			TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Value = 1 }
		)
		tween.Completed:Once(function()
			progress:Destroy()
			done()
		end)
		tween:Play()
	end

	-- Plays the flight for `itemId` from screen point `from` (GUI offsets; nil = screen centre).
	function hud.flyItem(itemId: string, plan: FlyTarget.Plan, from: Vector2?)
		local start = from or (gui.AbsoluteSize / guiScale()) / 2
		local first = targetObject(plan.targets[1])
		local icon = Ui.label({
			Size = UDim2.fromOffset(48, 48),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(start.X, start.Y),
			Text = FlyTarget.icon(itemId),
			MaxTextSize = 40,
			ZIndex = 11,
			Parent = gui,
		})
		Sfx.play("ui.whoosh")
		flyIcon(icon, start, centerOf(first), 0.5, function()
			if plan.bounce then
				-- Bag full: knock on the bag, then fall back to where it came from.
				pop(first)
				flyIcon(icon, centerOf(first), start, 0.4, function()
					icon:Destroy()
				end)
				return
			end
			icon:Destroy()
			for _, target in plan.targets do
				arrive(target)
			end
		end)
	end

	-- Where a result flies (category and "new" decided by the server).
	function hud.planFor(itemId: string, category: string?, isNewForPlayer: boolean): FlyTarget.Plan
		local info = Catalog.Results[itemId]
		local kind = category or (if info then info.kind else "Ingredient")
		local used = if state then #state.inventory else 0
		return FlyTarget.resolve(kind :: any, { used = used, max = bagSize() }, isNewForPlayer)
	end

	-- Coins fly from the result card into the counter, which then counts up.
	local function flyCoins(amount: number)
		Sfx.coin(amount)
		local pieces = math.clamp(math.floor(amount / 10), 4, 12)
		local from = resultFrame.AbsolutePosition + resultFrame.AbsoluteSize / 2
		local to = coinsPill.AbsolutePosition + coinsPill.AbsoluteSize / 2
		local guiScale = (gui:FindFirstChildOfClass("UIScale") :: UIScale).Scale
		for k = 1, pieces do
			task.delay(k * 0.06, function()
				local coin = Ui.label({
					Size = UDim2.fromOffset(34, 34),
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(
						from.X / guiScale + math.random(-60, 60),
						from.Y / guiScale + math.random(-20, 20)
					),
					Text = "🪙",
					MaxTextSize = 34,
					ZIndex = 9,
					Parent = gui,
				})
				local t = TweenService:Create(
					coin,
					TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Position = UDim2.fromOffset(to.X / guiScale, to.Y / guiScale) }
				)
				t:Play()
				t.Completed:Once(function()
					coin:Destroy()
					Sfx.play("coin.small")
				end)
			end)
		end
		-- Count the label up while the coins arrive.
		local startCoins = shownCoins
		task.delay(0.5, function()
			-- Read the target now: the server's state update arrives right after the result.
			local finalCoins = if state then state.coins else startCoins
			local steps = 20
			for step = 1, steps do
				shownCoins = math.floor(startCoins + (finalCoins - startCoins) * step / steps)
				coinsLabel.Text = tostring(shownCoins)
				task.wait(0.03)
			end
			hud.holdCoins(false)
		end)
	end

	-- Result card, played from Shared.Reveal's timeline: new discovery ~2.2 s, known ~0.8 s.
	-- A tap anywhere (not on a button) skips straight to the "+1" flight.
	local revealId = 0
	local skipReveal: (() -> ())? = nil
	UserInputService.InputBegan:Connect(function(input, processed)
		local isTap = input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		if isTap and not processed and skipReveal then
			skipReveal()
		end
	end)

	local function showModel(resultId: string)
		viewportWorld:ClearAllChildren()
		local model = Models.spawnAt(resultId, CFrame.new(), 4, viewportWorld)
		if not model then
			return
		end
		local spin = 0
		local id = revealId
		local conn
		conn = RunService.RenderStepped:Connect(function(dt: number)
			if id ~= revealId or not resultFrame.Visible or not model.Parent then
				conn:Disconnect()
				return
			end
			spin += dt * 1.2 -- slow turn
			model:PivotTo(CFrame.Angles(0, spin, 0))
		end)
	end

	local function typeName(fullTitle: string, seconds: number)
		local letters = {}
		for _, code in utf8.codes(fullTitle) do
			table.insert(letters, utf8.char(code))
		end
		local id = revealId
		task.spawn(function()
			local each = seconds / math.max(#letters, 1)
			for i = 1, #letters do
				if id ~= revealId or not resultFrame.Visible then
					return
				end
				resultTitle.Text = table.concat(letters, "", 1, i)
				task.wait(each)
			end
		end)
	end

	function hud.showResult(outcome: {
		resultId: string,
		isNewDiscovery: boolean,
		reward: number,
		beginnersLuck: boolean?,
		equipNow: boolean?,
		autoEquipped: boolean?,
		category: string?,
		isFirstInServer: boolean?,
		shiny: boolean?,
	})
		local info = Catalog.Results[outcome.resultId]
		if not info then
			hud.holdCoins(false)
			return
		end
		revealId += 1
		local id = revealId
		local isGloop = outcome.resultId == Catalog.GLOOP
		local isNew = outcome.isNewDiscovery and not isGloop
		local timeline = Reveal.timeline(isNew, info.rarity, false)

		local fullTitle = if isGloop
			then L.t("result.gloopTitle")
			else L.t("result.title", { name = L.result(outcome.resultId) })
		resultTitle.Text = ""
		rarityBand.Text = string.upper(L.t("rarity." .. info.rarity))
		rarityBand.BackgroundColor3 = RARITY_COLORS[info.rarity]
		rarityBand.Visible = not isGloop
		if outcome.shiny and not isGloop then
			-- End game (G16): the Shiny version of a known recipe.
			resultSub.Text = L.t("result.shiny")
			resultSub.TextColor3 = UiKit.C.purpleText
			resultStroke.Color = GOLD
		elseif isNew then
			resultSub.Text = if outcome.beginnersLuck
				then L.t("result.beginnersLuck", { reward = outcome.reward })
				else L.t("result.newDiscovery", { reward = outcome.reward })
			resultSub.TextColor3 = UiKit.C.purpleText
			resultStroke.Color = GOLD
		else
			resultSub.Text = if isGloop then L.t("result.notRecipe") else L.t("result.added")
			resultSub.TextColor3 = Ui.Colors.textDim
			resultStroke.Color = RARITY_COLORS[info.rarity]
		end
		local bannerKey = Reveal.bannerKey(isNew, outcome.isFirstInServer == true)
		bannerLabel.Text = if bannerKey then L.t(bannerKey) else ""
		bannerLabel.Visible = false

		local buttonKey = PetEquip.cardButton(
			outcome.resultId,
			outcome.autoEquipped == true,
			if state then state.wearing[Slots.slotOf(outcome.resultId) or ""] else nil
		)
		equipNowId = if buttonKey then outcome.resultId else nil
		equipNowButton.Text = if buttonKey then L.t(buttonKey) else ""
		equipNowButton.Visible = buttonKey ~= nil

		resultScale.Scale = 0
		resultFrame.Position = RESULT_POSITION
		resultFrame.Visible = true
		showModel(outcome.resultId)

		local coinsDone = false
		local function payCoins()
			if coinsDone then
				return
			end
			coinsDone = true
			if isNew and outcome.reward > 0 and state then
				flyCoins(outcome.reward)
			else
				hud.holdCoins(false)
			end
		end

		local flown = false
		local function fly()
			if flown or id ~= revealId then
				return
			end
			flown = true
			skipReveal = nil
			payCoins()
			resultTitle.Text = fullTitle
			local plan = hud.planFor(outcome.resultId, outcome.category, isNew)
			hud.flyItem(outcome.resultId, plan, centerOf(resultFrame))
			if outcome.autoEquipped then
				hud.notice(L.t("pet.joined", { name = L.result(outcome.resultId) }))
			end
			if buttonKey then
				-- The card waits a while for the Equip / "Wear it now!" button.
				task.delay(6, function()
					if id == revealId then
						resultFrame.Visible = false
					end
				end)
				return
			end
			local shrink = TweenService:Create(
				resultScale,
				TweenInfo.new(Reveal.SHRINK_SECONDS, Enum.EasingStyle.Back, Enum.EasingDirection.In),
				{ Scale = 0 }
			)
			shrink.Completed:Once(function()
				if id == revealId then
					resultFrame.Visible = false
				end
			end)
			shrink:Play()
		end

		local steps: { [string]: () -> () } = {
			shake = function()
				local id2 = revealId
				task.spawn(function()
					local stop = os.clock() + Reveal.SHAKE_SECONDS
					while os.clock() < stop and id2 == revealId do
						local px = Reveal.SHAKE_PIXELS
						resultFrame.Position = RESULT_POSITION
							+ UDim2.fromOffset(math.random(-px, px), math.random(-px, px))
						task.wait(0.03)
					end
					resultFrame.Position = RESULT_POSITION
				end)
			end,
			card = function()
				local step = Reveal.step(timeline, "card") :: Reveal.Step
				-- 0 -> 1.15 -> 1: Back easing overshoots and settles.
				TweenService:Create(
					resultScale,
					TweenInfo.new(step.duration, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Scale = 1 }
				):Play()
			end,
			name = function()
				typeName(fullTitle, (Reveal.step(timeline, "name") :: Reveal.Step).duration)
				if isNew then
					task.delay(0.4, payCoins)
				end
			end,
			banner = function()
				if bannerLabel.Text == "" then
					return
				end
				bannerLabel.Visible = true
				bannerScale.Scale = 0.4
				TweenService:Create(bannerScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end,
			fly = fly,
		}
		for _, step in timeline.steps do
			task.delay(step.at, function()
				if id == revealId and (step.name == "fly" or not flown) then
					steps[step.name]()
				end
			end)
		end
		skipReveal = function()
			if id ~= revealId then
				return
			end
			resultScale.Scale = 1
			for _, step in Reveal.skip(timeline, 0) do
				steps[step.name]()
			end
		end
	end

	-- Hides or shows the whole HUD (the first-visit tour hides it).
	-- A result card is on screen (progress moments wait for it).
	function hud.isPanelOpen(): boolean
		return openPanel ~= nil or cauldronPanel.Visible
	end

	function hud.isBusy(): boolean
		return resultFrame.Visible
	end

	function hud.setVisible(visible: boolean)
		gui.Enabled = visible
	end

	-- Skips the result card on screen straight to its "+1" flight (no-op when none is showing).
	function hud.skipCard()
		if skipReveal then
			skipReveal()
		end
	end

	-- "Secret element found!": a gold ribbon with the element pops in under the top bar, then fades.
	local secretRibbon = Ui.label({
		Size = UDim2.fromOffset(420, 56),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Rotation = -2,
		BackgroundTransparency = 0,
		BackgroundColor3 = GOLD,
		TextColor3 = Color3.fromRGB(70, 40, 0),
		Text = "",
		Visible = false,
		MaxTextSize = 30,
		ZIndex = 12,
		Parent = gui,
	})
	Ui.corner(secretRibbon, 12)
	local secretScale = Ui.make("UIScale", { Parent = secretRibbon })
	local secretShown = 0
	function hud.secretFound(elementId: string)
		local info = Catalog.IngredientInfo[elementId]
		secretShown += 1
		local mine = secretShown
		secretRibbon.Text = string.format("%s %s", if info then info.icon else "✨", L.t("secret.found"))
		secretRibbon.Visible = true
		secretRibbon.TextTransparency = 0
		secretRibbon.BackgroundTransparency = 0
		secretScale.Scale = 0.3
		TweenService:Create(secretScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.delay(2.4, function()
			if secretShown ~= mine then
				return
			end
			local fade = TweenInfo.new(0.4)
			TweenService:Create(secretRibbon, fade, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			task.delay(0.45, function()
				if secretShown == mine then
					secretRibbon.Visible = false
				end
			end)
		end)
	end

	local announceQueue: { string } = {}
	local announcing = false
	function hud.announce(text: string)
		table.insert(announceQueue, text)
		if announcing then
			return
		end
		announcing = true
		task.spawn(function()
			while #announceQueue > 0 do
				announceLabel.Text = table.remove(announceQueue, 1) :: string
				announceLabel.Visible = true
				task.wait(4)
			end
			announceLabel.Visible = false
			announcing = false
		end)
	end

	-- Panel gate and the brew countdown text, ten times a second (not every frame: the bar itself
	-- fills by a tween, see hud.setState). Display only; the server decides when a brew is done.
	task.spawn(function()
		while gui.Parent do
			PanelGate.update(panelGate, os.clock(), resultFrame.Visible or announcing)
			local brewing = state ~= nil and state.isBrewing
			cauldronPanel.Visible = PanelGate.canOpen(panelGate, nearCauldron) and not brewing and openPanel == nil
			brewBar.frame.Visible = brewing
			if brewing then
				local left = math.max(0, brewEndsAt - os.clock())
				statusLabel.Text = if left > 0
					then L.t("status.brewing", { seconds = math.ceil(left) })
					else L.t("status.almostDone")
			end
			task.wait(0.1)
		end
	end)

	render()
	return hud
end

return Hud
