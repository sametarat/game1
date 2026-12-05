--!strict
-- Character screen and Boutique (G12, docs/TASARIM.md "Butik ve satışlar").
--   * Character screen: a turning 3D preview, 7 round slots around it and a strip of everything
--     the player can wear. Drag a card: the fitting slot glows, the others fade, the card is
--     pulled in near a slot ("magnet"), a pop and sparkles when it lands, a shake on a wrong slot.
--     On touch screens the same works as tap the card, then tap the slot.
--   * Boutique: one tab per slot plus Extras. "Try on" and "Buy" are separate buttons at opposite
--     ends of each card. Real prices only: no timers, no "x left", no pop-up offers.
--   * Try on: the item is shown on your own character for a while, only on your screen.
-- The server decides everything (ownership, slot fit, coins); this file only asks.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService") -- preview turn (only while open)
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local BoutiqueCards = require(ReplicatedStorage.Shared.BoutiqueCards)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local ClientStateTypes = require(ReplicatedStorage.Shared.ClientState)
local Config = require(ReplicatedStorage.Shared.Config)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Products = require(ReplicatedStorage.Shared.Products)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Slots = require(ReplicatedStorage.Shared.Slots)
local L = require(script.Parent.L)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local UiKit = require(script.Parent.UiKit)

type ClientState = ClientStateTypes.ClientState

export type Deps = {
	onWear: (slot: string, itemId: string) -> (),
	onBuyCoins: (itemId: string) -> (),
	onEvent: (step: string, itemId: string?) -> (), -- boutique funnel (analytics only)
	previewMix: (itemId: string) -> (), -- shows a Mix Effect burst at the cauldron (try on)
	closeOtherPanels: () -> (),
	notice: (text: string) -> (), -- the HUD's notice line (above every panel)
}

local BoutiqueView = {}

local TRY_SECONDS = 20
local MAGNET_PIXELS = 70 -- a dragged card is pulled into a slot this close
local DRAG_START_PIXELS = 8
local ROBUX_COLOR = Color3.fromRGB(70, 200, 120)
local COIN_COLOR = Ui.Colors.accent -- coin buttons (yellow, ink text); prices on white cards use purpleText
local TRY_FOLDER = "TryOn"

local player = Players.LocalPlayer

local function swatchColor(id: string): Color3
	local item = Products.get(id)
	if item then
		return Ui.rgb(item.look.colors[1])
	end
	local info = Catalog.Results[id]
	return if info then Ui.rgb(info.visual.color) else Ui.Colors.slotEmpty
end

function BoutiqueView.create(deps: Deps)
	local state: ClientState? = nil
	local gui = Ui.make("ScreenGui", {
		Name = "Boutique",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 2,
		Parent = player:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = gui }))
	-- Dragged cards live in their own unscaled layer so they follow the finger exactly.
	local dragGui = Ui.make("ScreenGui", {
		Name = "BoutiqueDrag",
		ResetOnSpawn = false,
		DisplayOrder = 3,
		Parent = player:WaitForChild("PlayerGui"),
	})

	-- (The "Me" and Boutique buttons live in the HUD's menu column since G17a: Client.Hud.)

	-- A kit panel (G17a): the title in a coloured ribbon on the top edge, the round close button
	-- on the corner (docs/arayuz/Butik.png, Karakter.png).
	local function panel(title: string, ribbonColor: Color3): (Frame, TextButton)
		local frame = Ui.make("Frame", {
			Size = UDim2.fromOffset(660, 400),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundColor3 = Ui.Colors.panel,
			Visible = false,
			ZIndex = 10,
			Parent = gui,
		})
		Ui.corner(frame, 22)
		Ui.chunky(frame) -- kit: ink outline + hard shadow (G17a)
		UiKit.popOnShow(frame)
		UiKit.ribbon(frame, title, ribbonColor, UiKit.C.ink)
		local close = Ui.button({
			Size = UDim2.fromOffset(48, 48),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 14, 0, -14),
			Text = "X",
			BackgroundColor3 = Ui.Colors.bad,
			Radius = UiKit.RADIUS.pill,
			ZIndex = 10,
			Parent = frame,
		})
		return frame, close
	end

	------------------------------------------------------------------ try on (own character)
	local trying: { id: string, slot: string, token: number }? = nil
	local tryToken = 0
	local tryBanner = Ui.make("Frame", {
		Size = UDim2.fromOffset(330, 44),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 60),
		BackgroundColor3 = Ui.Colors.panel,
		BackgroundTransparency = 0.1,
		Visible = false,
		Parent = gui,
	})
	Ui.corner(tryBanner, 14)
	local tryLabel = Ui.label({
		Size = UDim2.new(1, -130, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		Text = L.t("character.trying"),
		MaxTextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = tryBanner,
	})
	local stopTry = Ui.button({
		Size = UDim2.fromOffset(116, 48),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -4, 0.5, 0),
		Text = L.t("character.stopTry"),
		BackgroundColor3 = Ui.Colors.panelLight,
		MaxTextSize = 16,
		Parent = tryBanner,
	})

	-- Hides (locally) what the server built in the tried slot, so the tried item shows instead.
	local function hideWorn(slot: string?, hidden: boolean)
		local character = player.Character
		local folder = character and character:FindFirstChild("Cosmetics")
		for _, model in if folder then folder:GetChildren() else {} do
			local visible = not hidden or model.Name ~= slot
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = if visible then 0 else 1
				elseif d:IsA("Trail") then
					d.Enabled = visible
				end
			end
		end
	end

	local refreshPreview: () -> ()

	local function endTry()
		if not trying then
			return
		end
		hideWorn(trying.slot, false)
		trying = nil
		tryBanner.Visible = false
		local character = player.Character
		if character then
			Cosmetics.clear(character, TRY_FOLDER)
		end
		refreshPreview()
	end
	stopTry.Activated:Connect(function()
		Sfx.play("ui.click")
		endTry()
	end)

	local function tryOn(id: string)
		local item = Products.get(id)
		local character = player.Character
		if not item or not character then
			return
		end
		endTry()
		deps.onEvent("ItemTried", id)
		tryToken += 1
		local token = tryToken
		trying = { id = id, slot = item.slot, token = token }
		tryLabel.Text = L.t("character.trying") .. " · " .. L.item(id)
		tryBanner.Visible = true
		if item.slot == "MixEffect" then
			deps.previewMix(id)
		else
			hideWorn(item.slot, true)
			Cosmetics.apply(character, { [item.slot] = id }, TRY_FOLDER)
		end
		refreshPreview()
		task.delay(TRY_SECONDS, function()
			if trying and trying.token == token then
				endTry()
			end
		end)
	end
	player.CharacterAdded:Connect(function()
		trying = nil
		tryBanner.Visible = false
	end)

	------------------------------------------------------------------ character screen
	local charPanel, charClose = panel(L.t("character.title"), UiKit.C.green)
	local CENTER = Vector2.new(175, 190)
	local RADIUS = 140
	local viewport = Ui.make("ViewportFrame", {
		Size = UDim2.fromOffset(200, 220),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CENTER.X, CENTER.Y),
		BackgroundColor3 = Color3.fromRGB(36, 26, 82), -- the kit's dark stage (Karakter.png)
		Ambient = Color3.fromRGB(200, 200, 210),
		LightColor = Color3.fromRGB(255, 255, 255),
		ZIndex = 10,
		Parent = charPanel,
	})
	Ui.corner(viewport, 100)
	local worldModel = Ui.make("WorldModel", { Parent = viewport })
	local viewCamera = Ui.make("Camera", { FieldOfView = 40, Parent = viewport })
	viewport.CurrentCamera = viewCamera
	local previewModel: Model? = nil
	local spin = 0
	local spinConn: RBXScriptConnection? = nil

	function refreshPreview()
		if not charPanel.Visible then
			return
		end
		if previewModel then
			previewModel:Destroy()
			previewModel = nil
		end
		local character = player.Character
		if not character then
			return
		end
		local wasArchivable = character.Archivable
		character.Archivable = true
		local ok, clone = pcall(function()
			return character:Clone()
		end)
		character.Archivable = wasArchivable
		if not ok or not clone then
			return
		end
		for _, d in clone:GetDescendants() do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.LocalTransparencyModifier = 0
			end
		end
		local tried = clone:FindFirstChild(TRY_FOLDER)
		if tried then
			tried:Destroy()
		end
		-- What is worn, with the tried item in its slot (particles do not show in a viewport;
		-- the item's colours do).
		local wearing = table.clone(if state then state.wearing else {})
		if trying then
			wearing[trying.slot] = trying.id
		end
		clone:PivotTo(CFrame.new())
		Cosmetics.apply(clone, wearing)
		clone.Parent = worldModel
		previewModel = clone
		viewCamera.CFrame = CFrame.lookAt(Vector3.new(0, 1.2, -9.5), Vector3.new(0, 0.6, 0))
	end

	local slotButtons: { [string]: TextButton } = {}
	local slotScales: { [string]: UIScale } = {}
	local slotStrokes: { [string]: UIStroke } = {}
	local slotHomes: { [string]: UDim2 } = {}
	for i, slot in Slots.ORDER do
		local angle = math.rad(-90 + (i - 1) * 360 / #Slots.ORDER)
		local at = CENTER + Vector2.new(math.cos(angle), math.sin(angle)) * RADIUS
		local home = UDim2.fromOffset(at.X, at.Y)
		local button = Ui.button({
			Size = UDim2.fromOffset(62, 62),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = home,
			Text = Slots.ICONS[slot],
			BackgroundColor3 = Ui.Colors.slotEmpty,
			ZIndex = 11,
			MaxTextSize = 28,
			Parent = charPanel,
		})
		Ui.corner(button, 31)
		slotScales[slot] = Ui.make("UIScale", { Parent = button })
		local stroke = Ui.stroke(button, Ui.Colors.accent, 3)
		stroke.Enabled = false
		slotStrokes[slot] = stroke
		Ui.label({
			Size = UDim2.new(1, 20, 0, 16),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, 1),
			Text = L.t("slot." .. slot),
			MaxTextSize = 13,
			ZIndex = 11,
			Parent = button,
		})
		slotButtons[slot] = button
		slotHomes[slot] = home
	end

	-- Right side, top: the Mixer Level card (docs/arayuz/Karakter.png): yellow level disc,
	-- title, XP bar and what the next level brings.
	local levelCard = Ui.make("Frame", {
		Size = UDim2.fromOffset(300, 92),
		Position = UDim2.fromOffset(345, 34),
		BackgroundColor3 = Color3.fromRGB(36, 26, 82),
		ZIndex = 10,
		Parent = charPanel,
	})
	UiKit.corner(levelCard, UiKit.RADIUS.card)
	UiKit.chunky(levelCard)
	local levelDisc = Ui.label({
		Size = UDim2.fromOffset(60, 60),
		Position = UDim2.fromOffset(10, 12),
		BackgroundTransparency = 0,
		BackgroundColor3 = UiKit.C.yellow,
		Text = "",
		MaxTextSize = 30,
		ZIndex = 11,
		Parent = levelCard,
	})
	UiKit.corner(levelDisc, UiKit.RADIUS.pill)
	UiKit.outline(levelDisc)
	local levelTitle = Ui.label({
		Size = UDim2.new(1, -92, 0, 24),
		Position = UDim2.fromOffset(82, 8),
		Text = "",
		TextColor3 = UiKit.C.white,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 20,
		ZIndex = 11,
		Parent = levelCard,
	})
	local levelBar = UiKit.progressBar({
		Size = UDim2.new(1, -96, 0, 14),
		Position = UDim2.fromOffset(82, 38),
		ZIndex = 11,
		Parent = levelCard,
	})
	local levelNext = Ui.label({
		Size = UDim2.new(1, -92, 0, 18),
		Position = UDim2.fromOffset(82, 58),
		Text = "",
		TextColor3 = UiKit.C.headerText,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 13,
		ZIndex = 11,
		Parent = levelCard,
	})
	-- Right side, bottom: three tiles (discoveries, zones open, bag slots).
	local tiles: { TextLabel } = {}
	for i, color in { Color3.fromRGB(255, 246, 214), Color3.fromRGB(223, 255, 233), Color3.fromRGB(255, 228, 240) } do
		local tile = Ui.label({
			Size = UDim2.fromOffset(94, 52),
			Position = UDim2.fromOffset(345 + (i - 1) * 103, 262),
			BackgroundTransparency = 0,
			BackgroundColor3 = color,
			Text = "",
			TextWrapped = true,
			MaxTextSize = 16,
			ZIndex = 10,
			Parent = charPanel,
		})
		UiKit.corner(tile, UiKit.RADIUS.card)
		UiKit.chunky(tile)
		tiles[i] = tile
	end
	local function renderBen()
		local p = state and state.progress
		if not p then
			return
		end
		levelDisc.Text = tostring(p.level)
		levelTitle.Text = L.t("progress.panelTitle", { level = p.level })
		levelBar.set(if p.need > 0 then p.into / p.need else 1)
		levelNext.Text = if p.level >= Progression.MAX_LEVEL
			then L.t("progress.maxLine")
			else L.t("progress.xpLine", { into = p.into, need = p.need })
		local zones = 0
		for _ in p.unlockedZones do
			zones += 1
		end
		tiles[1].Text = L.t("character.tileDiscoveries", { have = p.discoveries, total = (state :: any).recipeCount })
		tiles[2].Text = L.t("character.tileZones", { have = zones, total = #Progression.ZONE_ORDER })
		tiles[3].Text = L.t("character.tileBag", { slots = p.bagSize })
	end

	-- Right side, middle: what is selected, what to do, and the way to the Boutique.
	local infoLabel = Ui.label({
		Size = UDim2.fromOffset(300, 64),
		Position = UDim2.fromOffset(345, 136),
		Text = L.t("character.hint"),
		TextWrapped = true,
		MaxTextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 10,
		Parent = charPanel,
	})
	local takeOffButton = Ui.button({
		Size = UDim2.fromOffset(140, 48),
		Position = UDim2.fromOffset(345, 204),
		Text = L.t("character.takeOff"),
		BackgroundColor3 = Ui.Colors.panelLight,
		Visible = false,
		ZIndex = 10,
		Parent = charPanel,
	})
	local toBoutique = Ui.button({
		Size = UDim2.fromOffset(150, 48),
		Position = UDim2.fromOffset(495, 204),
		Text = L.t("boutique.title"),
		BackgroundColor3 = Ui.Colors.blue,
		ZIndex = 10,
		Parent = charPanel,
	})

	local strip = Ui.make("ScrollingFrame", {
		Size = UDim2.fromOffset(630, 70),
		Position = UDim2.fromOffset(15, 322),
		BackgroundColor3 = Ui.Colors.panelLight,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		ZIndex = 10,
		Parent = charPanel,
	})
	Ui.corner(strip, 10)
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = strip,
	})
	Ui.padding(strip, 4)
	local stripEmpty = Ui.label({
		Size = UDim2.fromOffset(600, 56),
		Text = L.t("character.stripEmpty"),
		MaxTextSize = 18,
		ZIndex = 10,
		Visible = false,
		Parent = strip,
	})

	local selectedId: string? = nil
	local selectedSlot: string? = nil -- a filled slot that was tapped (Take off)

	local function showHighlight(itemId: string?)
		local h = BoutiqueCards.slotHighlight(itemId)
		for slot, button in slotButtons do
			slotStrokes[slot].Enabled = h[slot] == "fit"
			button.BackgroundTransparency = if h[slot] == "fade" then 0.65 else 0
		end
	end

	local function renderSlots()
		for slot, button in slotButtons do
			local id = state and state.wearing[slot]
			button.BackgroundColor3 = if id then swatchColor(id) else Ui.Colors.slotEmpty
		end
	end

	local function sparkle(at: Vector2)
		for i = 1, 6 do
			local dot = Ui.make("Frame", {
				Size = UDim2.fromOffset(10, 10),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(at.X, at.Y),
				BackgroundColor3 = Ui.Colors.accent,
				Parent = dragGui,
			})
			Ui.corner(dot, 5)
			local angle = i * math.pi / 3
			TweenService:Create(dot, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(at.X + math.cos(angle) * 44, at.Y + math.sin(angle) * 44),
				BackgroundTransparency = 1,
			}):Play()
			task.delay(0.5, function()
				dot:Destroy()
			end)
		end
	end

	local function shake(slot: string)
		local button = slotButtons[slot]
		local home = slotHomes[slot]
		task.spawn(function()
			for _, dx in { -8, 8, -6, 6, -3, 0 } do
				button.Position = home + UDim2.fromOffset(dx, 0)
				task.wait(0.04)
			end
			button.Position = home
		end)
		infoLabel.Text = L.t("character.wrongSlot")
		Sfx.play("ui.boop")
	end

	local function wearInto(slot: string, id: string)
		if Slots.slotOf(id) ~= slot then
			shake(slot)
			return
		end
		Sfx.play("equip.on")
		local button = slotButtons[slot]
		sparkle(button.AbsolutePosition + button.AbsoluteSize / 2)
		slotScales[slot].Scale = 1.25
		TweenService:Create(slotScales[slot], TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		deps.onWear(slot, id)
		selectedId = nil
		showHighlight(nil)
		infoLabel.Text = L.item(id)
	end

	local function select(id: string?)
		selectedId = id
		selectedSlot = nil
		takeOffButton.Visible = false
		showHighlight(id)
		infoLabel.Text = if id then L.item(id) .. "\n" .. L.t("character.hint") else L.t("character.hint")
	end

	for slot, button in slotButtons do
		button.Activated:Connect(function()
			if selectedId then
				wearInto(slot, selectedId)
				return
			end
			local id = state and state.wearing[slot]
			Sfx.play("ui.click")
			selectedSlot = if id then slot else nil
			takeOffButton.Visible = id ~= nil
			infoLabel.Text = if id then L.t("slot." .. slot) .. ": " .. L.item(id) else L.t("character.empty")
		end)
	end
	takeOffButton.Activated:Connect(function()
		if selectedSlot then
			Sfx.play("equip.off")
			deps.onWear(selectedSlot, "")
			takeOffButton.Visible = false
			infoLabel.Text = L.t("character.hint")
			selectedSlot = nil
		end
	end)

	-- Dragging.
	local drag: { id: string, card: GuiObject, start: Vector2, ghost: Frame?, input: InputObject? }? = nil
	local magnetSlot: string? = nil

	local function nearestSlot(point: Vector2): (string?, Vector2?)
		local best, bestCenter, bestDistance = nil, nil, MAGNET_PIXELS
		for slot, button in slotButtons do
			local center = button.AbsolutePosition + button.AbsoluteSize / 2
			local d = (center - point).Magnitude
			if d < bestDistance then
				best, bestCenter, bestDistance = slot, center, d
			end
		end
		return best, bestCenter
	end

	local function setMagnet(slot: string?)
		if magnetSlot == slot then
			return
		end
		if magnetSlot then
			TweenService:Create(slotScales[magnetSlot], TweenInfo.new(0.12), { Scale = 1 }):Play()
		end
		magnetSlot = slot
		if slot then
			TweenService:Create(slotScales[slot], TweenInfo.new(0.12), { Scale = 1.15 }):Play()
		end
	end

	local function endDrag(point: Vector2?)
		local d = drag
		drag = nil
		setMagnet(nil)
		if not d then
			return
		end
		if d.ghost then
			d.ghost:Destroy()
			local slot = if point then nearestSlot(point) else nil
			if slot then
				wearInto(slot, d.id)
			else
				showHighlight(nil)
			end
		else
			-- A tap: select the card (then tap a slot).
			Sfx.play("ui.click")
			select(if selectedId == d.id then nil else d.id)
		end
	end

	UserInputService.InputChanged:Connect(function(input)
		local d = drag
		if not d then
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseMovement and kind ~= Enum.UserInputType.Touch then
			return
		end
		local point = Vector2.new(input.Position.X, input.Position.Y)
		if not d.ghost then
			if (point - d.start).Magnitude < DRAG_START_PIXELS then
				return
			end
			local ghost = d.card:Clone() :: Frame
			ghost.Size = UDim2.fromOffset(d.card.AbsoluteSize.X, d.card.AbsoluteSize.Y)
			ghost.AnchorPoint = Vector2.new(0.5, 0.5)
			ghost.ZIndex = 50
			ghost.Parent = dragGui
			d.ghost = ghost
			showHighlight(d.id)
			strip.ScrollingEnabled = false
		end
		local slot, center = nearestSlot(point)
		local fits = slot ~= nil and Slots.slotOf(d.id) == slot
		setMagnet(if fits then slot else nil)
		local shown = if fits and center then point:Lerp(center, 0.6) else point
		local ghost = d.ghost :: Frame
		ghost.Position = UDim2.fromOffset(shown.X, shown.Y)
	end)
	UserInputService.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if drag and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
			strip.ScrollingEnabled = true
			endDrag(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)

	local function renderStrip()
		for _, child in strip:GetChildren() do
			if child:IsA("GuiObject") and child ~= stripEmpty then
				child:Destroy()
			end
		end
		local list: { string } = if state then BoutiqueCards.wearables(state.owned, state.collection) else {}
		stripEmpty.Visible = #list == 0
		for order, id in list do
			local card = Ui.make("TextButton", {
				Size = UDim2.fromOffset(110, 58),
				BackgroundColor3 = swatchColor(id),
				AutoButtonColor = false,
				Text = "",
				LayoutOrder = order,
				ZIndex = 11,
				Parent = strip,
			})
			Ui.corner(card, 10)
			Ui.label({
				Size = UDim2.new(1, -6, 0, 22),
				Position = UDim2.fromOffset(3, 2),
				Text = Slots.ICONS[Slots.slotOf(id) or "Hat"],
				MaxTextSize = 18,
				ZIndex = 11,
				Parent = card,
			})
			Ui.label({
				Size = UDim2.new(1, -6, 0, 30),
				Position = UDim2.fromOffset(3, 24),
				Text = L.item(id),
				TextWrapped = true,
				MaxTextSize = 14,
				TextStrokeTransparency = 0.4,
				ZIndex = 11,
				Parent = card,
			})
			if selectedId == id then
				Ui.stroke(card, Ui.Colors.accent, 3)
			end
			card.InputBegan:Connect(function(input)
				local kind = input.UserInputType
				if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
					drag = { id = id, card = card, start = Vector2.new(input.Position.X, input.Position.Y) }
				end
			end)
		end
	end

	local function openCharacter()
		deps.closeOtherPanels()
		charPanel.Visible = true
		Sfx.play("ui.open")
		select(nil)
		renderSlots()
		renderStrip()
		renderBen()
		refreshPreview()
		if not spinConn then
			spinConn = RunService.RenderStepped:Connect(function(dt: number)
				local model = previewModel
				if model and charPanel.Visible then
					spin += dt * 0.6
					model:PivotTo(CFrame.Angles(0, spin, 0))
				end
			end)
		end
	end
	local function closeCharacter()
		if charPanel.Visible then
			Sfx.play("ui.close")
		end
		charPanel.Visible = false
		select(nil)
		if spinConn then
			spinConn:Disconnect()
			spinConn = nil
		end
		if previewModel then
			previewModel:Destroy()
			previewModel = nil
		end
	end
	charClose.Activated:Connect(closeCharacter)
	local function toggleCharacter()
		if charPanel.Visible then
			closeCharacter()
		else
			openCharacter()
		end
	end

	------------------------------------------------------------------ boutique
	local shopPanel, shopClose = panel(L.t("boutique.title"), UiKit.C.pink)
	local renderShop: () -> ()
	-- Tabs down the left side (docs/arayuz/Butik.png), cards on the right.
	local tabsRow = Ui.make("Frame", {
		Size = UDim2.fromOffset(140, 340),
		Position = UDim2.fromOffset(16, 34),
		BackgroundTransparency = 1,
		ZIndex = 10,
		Parent = shopPanel,
	})
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = tabsRow,
	})
	Ui.label({
		Size = UDim2.new(1, -184, 0, 18),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 168, 1, -8),
		Text = L.t("boutique.footer"),
		TextColor3 = UiKit.C.textDim,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 13,
		ZIndex = 10,
		Parent = shopPanel,
	})
	local grid = Ui.make("ScrollingFrame", {
		Size = UDim2.fromOffset(480, 328),
		Position = UDim2.fromOffset(168, 34),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 10,
		Parent = shopPanel,
	})
	local gridLayout = Ui.make("UIGridLayout", {
		CellPadding = UDim2.fromOffset(8, 8),
		CellSize = UDim2.fromOffset(148, 186),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	local currentTab = "Hat"
	local tabButtons: { [string]: TextButton } = {}

	-- Coin purchase confirmation ("Yes" and "Not now" far apart).
	local confirm = Ui.make("Frame", {
		Size = UDim2.fromOffset(420, 170),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Ui.Colors.panelLight,
		Visible = false,
		ZIndex = 30,
		Parent = shopPanel,
	})
	Ui.corner(confirm, 14)
	Ui.stroke(confirm, COIN_COLOR, 2)
	local confirmLabel = Ui.label({
		Size = UDim2.new(1, -24, 0, 80),
		Position = UDim2.fromOffset(12, 10),
		Text = "",
		TextWrapped = true,
		MaxTextSize = 22,
		ZIndex = 30,
		Parent = confirm,
	})
	local confirmYes = Ui.button({
		Size = UDim2.fromOffset(150, 48),
		Position = UDim2.fromOffset(16, 106),
		Text = L.t("boutique.yes"),
		BackgroundColor3 = Ui.Colors.good,
		ZIndex = 30,
		Parent = confirm,
	})
	local confirmNo = Ui.button({
		Size = UDim2.fromOffset(150, 48),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 106),
		Text = L.t("boutique.no"),
		BackgroundColor3 = Ui.Colors.slotEmpty,
		ZIndex = 30,
		Parent = confirm,
	})
	local confirmId: string? = nil
	confirmYes.Activated:Connect(function()
		local id = confirmId
		confirm.Visible = false
		confirmId = nil
		if id then
			-- No click here: the purchase sound comes when the server confirms ("Bought").
			deps.onEvent("PurchaseStarted", id)
			deps.onBuyCoins(id)
		end
	end)
	confirmNo.Activated:Connect(function()
		Sfx.play("ui.click")
		confirm.Visible = false
		confirmId = nil
	end)

	-- While a Roblox purchase window is open (and until the new state arrives) every Robux button
	-- is locked, so a stale screen can never sell something twice (e.g. a set after a piece).
	local purchasing = false
	local function unlockPurchases()
		purchasing = false
		if shopPanel.Visible then
			renderShop()
		end
	end
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(_userId, _productId, wasPurchased)
		if not wasPurchased then
			unlockPurchases()
		end
		-- Bought: view.setState unlocks once the server's new state has arrived.
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function()
		task.delay(1, unlockPurchases)
	end)

	local function promptRobux(key: string)
		local id = Config.ProductIds[key] or 0
		if id == 0 or purchasing or not Products.isActive(key) then
			return
		end
		purchasing = true
		task.delay(30, function()
			if purchasing then
				unlockPurchases() -- safety: never stay locked
			end
		end)
		renderShop()
		deps.onEvent("PurchaseStarted", if Products.get(key) then key else nil)
		pcall(function()
			MarketplaceService:PromptProductPurchase(player, id)
		end)
	end

	local function cardFrame(order: number, color: Color3): Frame
		local frame = Ui.make("Frame", {
			BackgroundColor3 = Ui.Colors.panelLight,
			LayoutOrder = order,
			ZIndex = 10,
			Parent = grid,
		})
		Ui.corner(frame, 12)
		local top = Ui.make("Frame", {
			Size = UDim2.new(1, 0, 0, 52),
			BackgroundColor3 = color,
			ZIndex = 10,
			Parent = frame,
		})
		Ui.corner(top, 12)
		Ui.chunky(frame)
		return frame
	end

	local function textOn(parent: Instance, y: number, h: number, text: string, color: Color3?, size: number?)
		return Ui.label({
			Size = UDim2.new(1, -10, 0, h),
			Position = UDim2.fromOffset(5, y),
			Text = text,
			TextWrapped = true,
			TextColor3 = color or Ui.Colors.text,
			MaxTextSize = size or 16,
			ZIndex = 11,
			Parent = parent,
		})
	end

	-- Bottom action button of a card.
	local function bottomButton(parent: Instance, text: string, color: Color3, enabled: boolean): TextButton
		local b = Ui.button({
			Size = UDim2.new(1, -12, 0, 48),
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -6),
			Text = text,
			BackgroundColor3 = color,
			AutoButtonColor = enabled,
			MaxTextSize = 18,
			ZIndex = 11,
			Parent = parent,
		})
		if not enabled then
			b.BackgroundTransparency = 0.4
			b.TextTransparency = 0.3
		end
		return b
	end

	local function itemCard(order: number, item: any)
		local s = state :: ClientState
		local card = BoutiqueCards.card(item, s, Config.ProductIds)
		local frame = cardFrame(order, Ui.rgb(item.look.colors[1]))
		textOn(frame, 4, 22, Slots.ICONS[item.slot], nil, 20)
		-- "Try on" at the top (never next to Buy, which is at the bottom).
		local try = Ui.button({
			Size = UDim2.fromOffset(72, 48),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 4),
			Text = L.t("boutique.try"),
			BackgroundColor3 = Ui.Colors.panel,
			MaxTextSize = 14,
			ZIndex = 12,
			Parent = frame,
		})
		try.Activated:Connect(function()
			Sfx.play("ui.click")
			tryOn(item.id)
		end)
		textOn(frame, 56, 36, L.item(item.id), nil, 16)
		if card.status == "worn" or card.status == "owned" then
			textOn(frame, 92, 22, L.t("boutique.owned"), Ui.Colors.good, 16)
			local worn = card.status == "worn"
			local b =
				bottomButton(frame, L.t(if worn then "character.takeOff" else "character.wear"), Ui.Colors.blue, true)
			b.Activated:Connect(function()
				Sfx.play(if worn then "equip.off" else "equip.on")
				deps.onWear(item.slot, if worn then "" else item.id)
			end)
		elseif card.status == "locked" then
			local rule = Products.ACHIEVEMENTS[item.achievement :: string]
			local p = card.progress
			local need = if p then p.need else (rule and (rule :: any).eggs or 0)
			textOn(
				frame,
				92,
				36,
				L.t("boutique.locked", { how = L.t("achievement." .. (item.achievement :: string), { count = need }) }),
				Ui.Colors.textDim,
				13
			)
			if p then
				textOn(
					frame,
					130,
					30,
					L.t("boutique.progress", { have = p.have, need = p.need }),
					Ui.Colors.purpleText,
					18
				)
			end
		elseif card.priceType == "coin" and s.progress ~= nil and s.progress.level < Progression.itemLevel(item.id) then
			-- G16: some coin cosmetics open with the Mixer Level; the price is shown already.
			textOn(frame, 92, 22, L.t("boutique.coins", { price = card.price }), Ui.Colors.purpleText, 18)
			local b = bottomButton(
				frame,
				L.t("boutique.levelLocked", { level = Progression.itemLevel(item.id) }),
				Ui.Colors.slotEmpty,
				false
			)
			b.Activated:Connect(function()
				Sfx.play("ui.boop")
				deps.notice(L.t("notice.LevelLocked"))
			end)
		elseif card.priceType == "coin" then
			textOn(frame, 92, 22, L.t("boutique.coins", { price = card.price }), Ui.Colors.purpleText, 18)
			local affordable = card.affordable == true
			local b = bottomButton(
				frame,
				if affordable then L.t("boutique.buy") else L.t("shop.missing", { missing = card.price - s.coins }),
				COIN_COLOR,
				affordable
			)
			b.TextColor3 = Ui.Colors.text
			b.Activated:Connect(function()
				if not affordable then
					Sfx.play("ui.boop")
					deps.notice(L.t("notice.NotEnoughCoinsFor", { price = card.price, coins = s.coins }))
					return
				end
				Sfx.play("ui.click")
				confirmId = item.id
				confirmLabel.Text = L.t("boutique.confirmCoins", { item = L.item(item.id), price = item.price })
				confirm.Visible = true
			end)
		else
			textOn(frame, 92, 22, L.t("boutique.robux", { price = card.price }), ROBUX_COLOR, 18)
			local soon = card.status == "soon"
			local b = bottomButton(
				frame,
				L.t(if soon then "boutique.soon" else "boutique.buy"),
				ROBUX_COLOR,
				not soon and not purchasing
			)
			b.Activated:Connect(function()
				if not soon then
					Sfx.play("ui.click")
					promptRobux(item.id)
				end
			end)
		end
	end

	local function extrasCards()
		local s = state :: ClientState
		local order = 0
		local function wide(color: Color3): Frame
			order += 1
			return cardFrame(order, color)
		end
		-- Quick Cauldron (Game Pass).
		do
			local f = wide(ROBUX_COLOR)
			textOn(f, 6, 40, "⚡ " .. L.t("product.QuickBrew"), nil, 22)
			textOn(f, 56, 56, L.t("boutique.quickBrew"), Ui.Colors.textDim, 15)
			if s.quickBrew then
				textOn(f, 118, 40, L.t("boutique.owned"), Ui.Colors.good, 20)
			else
				local passId = Config.GamePassIds[Products.QUICK_BREW.id] or 0
				local b = bottomButton(
					f,
					if passId == 0
						then L.t("boutique.soon")
						else L.t("boutique.robux", { price = Products.QUICK_BREW.price }),
					ROBUX_COLOR,
					passId ~= 0 and not purchasing
				)
				b.Activated:Connect(function()
					if passId ~= 0 and not purchasing then
						purchasing = true
						task.delay(30, function()
							if purchasing then
								unlockPurchases()
							end
						end)
						Sfx.play("ui.click")
						deps.onEvent("PurchaseStarted", nil)
						pcall(function()
							MarketplaceService:PromptGamePassPurchase(player, passId)
						end)
					end
				end)
			end
		end
		-- Ingredient Pack (Developer Product, can be bought again).
		do
			local f = wide(Color3.fromRGB(240, 170, 90))
			textOn(f, 6, 40, "🎒 " .. L.t("product.IngredientPack"), nil, 22)
			textOn(f, 56, 56, L.t("boutique.pack"), Ui.Colors.textDim, 13)
			if s.stashCount > 0 then
				textOn(f, 112, 18, L.t("boutique.packWaiting", { count = s.stashCount }), Ui.Colors.purpleText, 13)
			end
			local id = Config.ProductIds[Products.INGREDIENT_PACK.id] or 0
			local b = bottomButton(
				f,
				if id == 0
					then L.t("boutique.soon")
					else L.t("boutique.robux", { price = Products.INGREDIENT_PACK.price }),
				ROBUX_COLOR,
				id ~= 0 and not purchasing
			)
			b.Activated:Connect(function()
				if id ~= 0 then
					Sfx.play("ui.click")
					promptRobux(Products.INGREDIENT_PACK.id)
				end
			end)
		end
		-- Whole sets on sale: the real sum of the pieces, only when none is owned.
		for _, set in BoutiqueCards.activeSets() do
			local offer = BoutiqueCards.setOffer(set, s.owned, Config.ProductIds)
			local first = Products.setItems(set)[1]
			local f = wide(Ui.rgb(first.look.colors[1]))
			textOn(f, 6, 40, L.t("set." .. set), nil, 22)
			if offer.status == "owned" then
				textOn(f, 56, 56, L.t("boutique.setOwned"), Ui.Colors.good, 16)
			elseif offer.status == "partly" then
				textOn(f, 56, 70, L.t("boutique.setPartly"), Ui.Colors.textDim, 15)
			else
				textOn(f, 56, 56, L.t("boutique.setDeal", { price = offer.price, sum = offer.sum }), ROBUX_COLOR, 16)
				local soon = offer.status == "soon"
				local b = bottomButton(
					f,
					L.t(if soon then "boutique.soon" else "boutique.setBuy"),
					ROBUX_COLOR,
					not soon and not purchasing
				)
				b.Activated:Connect(function()
					if not soon then
						Sfx.play("ui.click")
						promptRobux(Products.setProductKey(set))
					end
				end)
			end
		end
	end

	function renderShop()
		for _, child in grid:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for tab, b in tabButtons do
			local open = tab == currentTab
			b.BackgroundColor3 = if open
				then UiKit.C.purpleText
				elseif tab == "Extras" then UiKit.C.yellow
				else UiKit.C.white
			b.TextColor3 = if open then UiKit.C.white else UiKit.C.ink
		end
		if not state then
			return
		end
		if currentTab == "Extras" then
			gridLayout.CellSize = UDim2.fromOffset(304, 186)
			extrasCards()
		else
			gridLayout.CellSize = UDim2.fromOffset(148, 186)
			for order, item in BoutiqueCards.itemsFor(currentTab) do
				itemCard(order, item)
			end
		end
	end

	for order, tab in BoutiqueCards.TABS do
		local b = Ui.button({
			Size = UDim2.fromOffset(140, 48),
			Text = if tab == "Extras"
				then L.t("boutique.tabExtras")
				else Slots.ICONS[tab] .. " " .. L.t("slot." .. tab),
			BackgroundColor3 = Ui.Colors.panelLight,
			LayoutOrder = order,
			MaxTextSize = 16,
			ZIndex = 10,
			Parent = tabsRow,
		})
		b.Activated:Connect(function()
			Sfx.play("ui.click")
			currentTab = tab
			confirm.Visible = false
			renderShop()
		end)
		tabButtons[tab] = b
	end

	local function openBoutique(tab: string?)
		deps.closeOtherPanels()
		closeCharacter()
		if tab and table.find(BoutiqueCards.TABS, tab) then
			currentTab = tab
		end
		confirm.Visible = false
		shopPanel.Visible = true
		Sfx.play("ui.open")
		deps.onEvent("BoutiqueOpened", nil)
		renderShop()
	end
	local function closeBoutique()
		if shopPanel.Visible then
			Sfx.play("ui.close")
		end
		shopPanel.Visible = false
		confirm.Visible = false
	end
	shopClose.Activated:Connect(closeBoutique)
	toBoutique.Activated:Connect(function()
		openBoutique(nil)
	end)

	------------------------------------------------------------------ public
	local view = {}

	-- Only what the Boutique shows (collecting an ingredient must not rebuild every card).
	local function shopKey(s: ClientState): string
		local parts = { tostring(s.coins), tostring(s.stashCount), tostring(s.quickBrew) }
		for _, slot in Slots.ORDER do
			table.insert(parts, s.wearing[slot] or "")
		end
		for _, item in Products.Items do
			table.insert(parts, if s.owned[item.id] then "1" else "0")
		end
		for key, p in s.achievements do
			table.insert(parts, key .. p.have)
		end
		return table.concat(parts, ",")
	end
	local lastShopKey = ""

	-- Set price tags on the mannequins: what is true for this player (local labels only).
	local function updateMannequinTags(s: ClientState)
		local world = workspace:FindFirstChild("MixWorld")
		local boutique = world and world:FindFirstChild("Boutique")
		if not boutique then
			return
		end
		for _, d in boutique:GetDescendants() do
			local set = d:GetAttribute("SetTag")
			if d:IsA("TextLabel") and type(set) == "string" then
				local offer = BoutiqueCards.setOffer(set, s.owned, Config.ProductIds)
				local key = if offer.status == "deal"
					then "boutique.robux"
					elseif offer.status == "owned" then "boutique.owned"
					elseif offer.status == "partly" then "boutique.tagPieces"
					else "boutique.soon"
				d:SetAttribute("TextParams", if offer.status == "deal" then '{"price":' .. offer.price .. "}" else "")
				d:SetAttribute("TextKey", key)
			end
		end
	end

	function view.setState(newState: ClientState)
		local wearingChanged = not state
		if state then
			for _, slot in Slots.ORDER do
				if state.wearing[slot] ~= newState.wearing[slot] then
					wearingChanged = true
				end
			end
		end
		state = newState
		local key = shopKey(newState)
		local shopChanged = key ~= lastShopKey
		lastShopKey = key
		if shopChanged then
			purchasing = false -- a purchase has landed (or anything else changed): unlock
			pcall(updateMannequinTags, newState)
		end
		if trying and newState.owned[trying.id] then
			endTry() -- bought it: the real one replaces the preview
		end
		if charPanel.Visible then
			renderSlots()
			renderStrip()
			renderBen()
			if wearingChanged then
				-- The server rebuilds the visuals a moment after the state arrives.
				task.delay(0.3, refreshPreview)
			end
		end
		if shopChanged and shopPanel.Visible and not confirm.Visible then
			renderShop()
		end
	end

	view.openBoutique = openBoutique
	view.openCharacter = openCharacter
	view.toggleCharacter = toggleCharacter
	function view.toggleBoutique()
		if shopPanel.Visible then
			closeBoutique()
		else
			openBoutique(nil)
		end
	end
	view.tryOn = tryOn

	function view.closeAll()
		closeBoutique()
		closeCharacter()
	end

	function view.isOpen(): boolean
		return shopPanel.Visible or charPanel.Visible
	end

	return view
end

return BoutiqueView
