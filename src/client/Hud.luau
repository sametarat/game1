--!strict
-- The whole player UI: coins, ingredient bag, mix button, brew progress, shop, items,
-- Discovery Book, result popup, announcements and short notices.
-- The UI only displays server state and sends requests; it never changes coins or items itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Inventory = require(ReplicatedStorage.Shared.Inventory)
local PlayerData = require(ReplicatedStorage.Shared.PlayerData)
local Recipes = require(ReplicatedStorage.Shared.Recipes)
local Selection = require(ReplicatedStorage.Shared.Selection)
local Ui = require(script.Parent.Ui)

type ClientState = PlayerData.ClientState

export type Callbacks = {
	onMix: (slotA: number, slotB: number) -> (),
	onBuy: (ingredientId: string) -> (),
	onSell: (resultId: string) -> (),
	onEquip: (resultId: string) -> (),
}

local Hud = {}

local SLOT_SIZE = Vector2.new(58, 50)
local SLOT_GAP = 6
local BAG_COLUMNS = 5
local SELL_CONFIRM_SECONDS = 3

local RARITY_COLORS: { [string]: Color3 } = {
	Common = Color3.fromRGB(200, 200, 210),
	Rare = Color3.fromRGB(90, 170, 255),
	Epic = Color3.fromRGB(200, 120, 255),
}

function Hud.create(callbacks: Callbacks)
	local player = Players.LocalPlayer
	local state: ClientState? = nil
	local selected: { number } = {}
	local brewEndsAt = 0
	local openPanel: Frame? = nil

	local gui = Ui.make("ScreenGui", {
		Name = "MixHud",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = gui }))

	------------------------------------------------------------------ top bar
	local coinsPill = Ui.make("Frame", {
		Size = UDim2.fromOffset(150, 44),
		Position = UDim2.fromOffset(10, 10),
		BackgroundColor3 = Ui.Colors.panel,
		BackgroundTransparency = 0.15,
		Parent = gui,
	})
	Ui.corner(coinsPill, 22)
	local coinsLabel = Ui.label({
		Size = UDim2.fromScale(1, 1),
		Text = "🪙 0",
		TextColor3 = Ui.Colors.accent,
		Parent = coinsPill,
	})
	Ui.padding(coinsLabel, 6)

	local topRight = Ui.make("Frame", {
		Size = UDim2.fromOffset(270, 44),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 8),
		Parent = topRight,
	})
	local itemsButton = Ui.button({
		Size = UDim2.fromOffset(120, 44),
		Text = "🎒 Items",
		BackgroundColor3 = Ui.Colors.panelLight,
		LayoutOrder = 1,
		Parent = topRight,
	})
	local bookButton = Ui.button({
		Size = UDim2.fromOffset(140, 44),
		Text = "📖 Book 0%",
		BackgroundColor3 = Ui.Colors.panelLight,
		LayoutOrder = 2,
		Parent = topRight,
	})

	------------------------------------------------------------------ bottom: bag + mix
	local bagWidth = BAG_COLUMNS * SLOT_SIZE.X + (BAG_COLUMNS - 1) * SLOT_GAP
	local bagHeight = 2 * SLOT_SIZE.Y + SLOT_GAP
	local bottom = Ui.make("Frame", {
		Size = UDim2.fromOffset(bagWidth + 16, bagHeight + 100),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		BackgroundTransparency = 1,
		Parent = gui,
	})

	local statusLabel = Ui.label({
		Size = UDim2.new(1, 0, 0, 24),
		Text = "",
		MaxTextSize = 20,
		Parent = bottom,
	})
	Ui.make("UIStroke", { Thickness = 1.5, Transparency = 0.3, Parent = statusLabel })

	local brewBar = Ui.make("Frame", {
		Size = UDim2.new(1, -16, 0, 8),
		Position = UDim2.fromOffset(8, 26),
		BackgroundColor3 = Ui.Colors.panel,
		Visible = false,
		Parent = bottom,
	})
	Ui.corner(brewBar, 4)
	local brewFill = Ui.make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Ui.Colors.good,
		Parent = brewBar,
	})
	Ui.corner(brewFill, 4)

	local mixButton = Ui.button({
		Size = UDim2.new(1, -16, 0, 44),
		Position = UDim2.fromOffset(8, 38),
		Text = "🧪 Mix!",
		BackgroundColor3 = Ui.Colors.good,
		Parent = bottom,
	})

	local bag = Ui.make("Frame", {
		Size = UDim2.fromOffset(bagWidth + 16, bagHeight + 12),
		Position = UDim2.fromOffset(0, 88),
		BackgroundColor3 = Ui.Colors.panel,
		BackgroundTransparency = 0.2,
		Parent = bottom,
	})
	Ui.corner(bag, 12)
	Ui.make("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 6),
		Parent = bag,
	})
	Ui.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(SLOT_SIZE.X, SLOT_SIZE.Y),
		CellPadding = UDim2.fromOffset(SLOT_GAP, SLOT_GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = bag,
	})

	local slotButtons: { TextButton } = {}
	local slotStrokes: { UIStroke } = {}

	------------------------------------------------------------------ popups
	local noticeLabel = Ui.label({
		Size = UDim2.fromOffset(420, 28),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(bagHeight + 116)),
		TextColor3 = Ui.Colors.bad,
		Text = "",
		Visible = false,
		MaxTextSize = 22,
		Parent = gui,
	})
	Ui.make("UIStroke", { Thickness = 2, Parent = noticeLabel })

	local announceLabel = Ui.label({
		Size = UDim2.fromOffset(520, 36),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 62),
		BackgroundColor3 = Ui.Colors.panel,
		BackgroundTransparency = 0.2,
		TextColor3 = Ui.Colors.accent,
		Text = "",
		Visible = false,
		MaxTextSize = 22,
		Parent = gui,
	})
	Ui.corner(announceLabel, 12)
	Ui.padding(announceLabel, 6)

	local resultFrame = Ui.make("Frame", {
		Size = UDim2.fromOffset(340, 96),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.38),
		BackgroundColor3 = Ui.Colors.panel,
		Visible = false,
		Parent = gui,
	})
	Ui.corner(resultFrame, 16)
	local resultStroke = Ui.stroke(resultFrame, Ui.Colors.accent, 3)
	local resultTitle = Ui.label({
		Size = UDim2.new(1, -16, 0, 44),
		Position = UDim2.fromOffset(8, 8),
		Text = "",
		MaxTextSize = 32,
		Parent = resultFrame,
	})
	local resultSub = Ui.label({
		Size = UDim2.new(1, -16, 0, 30),
		Position = UDim2.fromOffset(8, 56),
		Text = "",
		TextColor3 = Ui.Colors.accent,
		MaxTextSize = 22,
		Parent = resultFrame,
	})

	------------------------------------------------------------------ panels
	local function makePanel(title: string): (Frame, ScrollingFrame, TextLabel)
		local panel = Ui.make("Frame", {
			Size = UDim2.fromOffset(560, 340),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			BackgroundColor3 = Ui.Colors.panel,
			Visible = false,
			ZIndex = 5,
			Parent = gui,
		})
		Ui.corner(panel, 16)
		local titleLabel = Ui.label({
			Size = UDim2.new(1, -80, 0, 40),
			Position = UDim2.fromOffset(16, 8),
			Text = title,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 5,
			Parent = panel,
		})
		local close = Ui.button({
			Size = UDim2.fromOffset(44, 44),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 6),
			Text = "X",
			BackgroundColor3 = Ui.Colors.bad,
			ZIndex = 5,
			Parent = panel,
		})
		close.Activated:Connect(function()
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
		if openPanel and openPanel ~= panel then
			openPanel.Visible = false
		end
		panel.Visible = true
		openPanel = panel
	end

	local function hidePanel(panel: Frame)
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

	-- Shop: fixed coin prices, always visible before buying.
	local shopPanel, shopList = makePanel("🛒 Ingredient Shop")
	Ui.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = shopList })
	local shopBuyButtons: { [string]: TextButton } = {}
	for order, id in Recipes.Ingredients do
		local info = Recipes.IngredientInfo[id]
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
			Text = info.displayName,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 5,
			Parent = row,
		})
		local buy = Ui.button({
			Size = UDim2.fromOffset(150, 40),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Text = string.format("Buy  %d 🪙", info.price),
			BackgroundColor3 = Ui.Colors.good,
			ZIndex = 5,
			Parent = row,
		})
		buy.Activated:Connect(function()
			callbacks.onBuy(id)
		end)
		shopBuyButtons[id] = buy
	end

	local itemsPanel, itemsList = makePanel("🎒 Your Items")
	Ui.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = itemsList })

	local bookPanel, bookList, bookTitle = makePanel("📖 Discovery Book")
	Ui.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(164, 58),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = bookList,
	})

	------------------------------------------------------------------ rendering
	local function renderSlots()
		local inventory = if state then state.inventory else {}
		for i = 1, Inventory.MAX_SLOTS do
			local button = slotButtons[i]
			local id = inventory[i]
			if id then
				local info = Recipes.IngredientInfo[id]
				button.Text = info.displayName
				button.BackgroundColor3 = Ui.rgb(info.color):Lerp(Color3.new(0, 0, 0), 0.25)
			else
				button.Text = ""
				button.BackgroundColor3 = Ui.Colors.slotEmpty
			end
			slotStrokes[i].Enabled = table.find(selected, i) ~= nil
		end
	end

	local function renderStatus()
		if not state then
			statusLabel.Text = "Loading..."
			return
		end
		if state.isBrewing then
			return -- the brew loop writes the status
		end
		if #state.inventory < 2 then
			statusLabel.Text = "Collect ingredients around the map!"
		elseif #selected < 2 then
			statusLabel.Text = "Tap two ingredients, then mix at the cauldron"
		else
			local a = Recipes.IngredientInfo[state.inventory[selected[1]]]
			local b = Recipes.IngredientInfo[state.inventory[selected[2]]]
			statusLabel.Text = string.format("%s + %s = ???", a.displayName, b.displayName)
		end
	end

	local function renderItems()
		clearList(itemsList)
		if not state then
			return
		end
		local ids = {}
		for id in state.collection do
			table.insert(ids, id)
		end
		table.sort(ids, function(x, y)
			return Recipes.Results[x].displayName < Recipes.Results[y].displayName
		end)
		if #ids == 0 then
			Ui.label({
				Size = UDim2.new(1, -12, 0, 40),
				Text = "Nothing yet. Mix two ingredients at the cauldron!",
				TextColor3 = Ui.Colors.textDim,
				ZIndex = 5,
				Parent = itemsList,
			})
			return
		end
		for order, id in ids do
			local info = Recipes.Results[id]
			local count = state.collection[id]
			local row = rowFrame(itemsList, order)
			Ui.label({
				Size = UDim2.new(1, -290, 0, 26),
				Position = UDim2.fromOffset(10, 4),
				Text = string.format("%s  x%d", info.displayName, count),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
				Parent = row,
			})
			Ui.label({
				Size = UDim2.new(1, -290, 0, 18),
				Position = UDim2.fromOffset(10, 30),
				Text = string.format("%s · %s", info.rarity, info.kind),
				TextColor3 = RARITY_COLORS[info.rarity],
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
				Parent = row,
			})
			local isEquipped = state.equipped == id
			local equip = Ui.button({
				Size = UDim2.fromOffset(120, 40),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -150, 0.5, 0),
				Text = if isEquipped then "Unequip" else "Equip",
				BackgroundColor3 = if isEquipped then Ui.Colors.panel else Ui.Colors.blue,
				ZIndex = 5,
				Parent = row,
			})
			equip.Activated:Connect(function()
				callbacks.onEquip(if isEquipped then "" else id)
			end)
			-- Two taps to sell, so nothing is sold by accident.
			local sellText = string.format("Sell +%d 🪙", info.sellValue)
			local sell = Ui.button({
				Size = UDim2.fromOffset(134, 40),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				Text = sellText,
				BackgroundColor3 = Ui.Colors.accent,
				TextColor3 = Ui.Colors.panel,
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
					sell.Text = "Tap to confirm"
					task.delay(SELL_CONFIRM_SECONDS, function()
						if sell.Parent and armedAt == now then
							sell.Text = sellText
						end
					end)
				end
			end)
		end
	end

	local function renderBook()
		clearList(bookList)
		local discovered = if state then state.discovered else {}
		local entries = Recipes.getBookEntries(discovered)
		local found = 0
		for order, entry in entries do
			if entry.found then
				found += 1
			end
			local cell = Ui.make("Frame", {
				BackgroundColor3 = if entry.found then Ui.Colors.panelLight else Ui.Colors.slotEmpty,
				LayoutOrder = order,
				ZIndex = 5,
				Parent = bookList,
			})
			Ui.corner(cell, 10)
			if entry.found and entry.resultId then
				Ui.stroke(cell, RARITY_COLORS[Recipes.Results[entry.resultId].rarity], 2)
			end
			Ui.label({
				Size = UDim2.new(1, -10, 0, 30),
				Position = UDim2.fromOffset(5, 4),
				Text = entry.displayName,
				TextColor3 = if entry.found then Ui.Colors.text else Ui.Colors.textDim,
				MaxTextSize = 20,
				ZIndex = 5,
				Parent = cell,
			})
			Ui.label({
				Size = UDim2.new(1, -10, 0, 18),
				Position = UDim2.fromOffset(5, 36),
				Text = entry.ingredients,
				TextColor3 = Ui.Colors.textDim,
				MaxTextSize = 14,
				ZIndex = 5,
				Parent = cell,
			})
		end
		local percent = if state then state.completion else 0
		bookTitle.Text = string.format("📖 Discovery Book  %d/%d (%d%%)", found, #entries, percent)
	end

	local function renderShop()
		local coins = if state then state.coins else 0
		for id, button in shopBuyButtons do
			local affordable = coins >= Recipes.IngredientInfo[id].price
			button.BackgroundColor3 = if affordable then Ui.Colors.good else Ui.Colors.slotEmpty
		end
	end

	local function render()
		if state then
			coinsLabel.Text = "🪙 " .. state.coins
			bookButton.Text = string.format("📖 Book %d%%", state.completion)
		end
		renderSlots()
		renderStatus()
		renderShop()
		if itemsPanel.Visible then
			renderItems()
		end
		if bookPanel.Visible then
			renderBook()
		end
	end

	------------------------------------------------------------------ slots + mix
	for i = 1, Inventory.MAX_SLOTS do
		local button = Ui.button({
			Text = "",
			BackgroundColor3 = Ui.Colors.slotEmpty,
			LayoutOrder = i,
			MaxTextSize = 18,
			Parent = bag,
		})
		slotStrokes[i] = Ui.stroke(button, Ui.Colors.accent, 3)
		slotStrokes[i].Enabled = false
		button.Activated:Connect(function()
			if not state or not state.inventory[i] then
				return
			end
			selected = Selection.toggle(selected, i, 2)
			renderSlots()
			renderStatus()
		end)
		slotButtons[i] = button
	end

	local hud = {}

	function hud.notice(text: string)
		noticeLabel.Text = text
		noticeLabel.Visible = true
		local shownText = text
		task.delay(2.5, function()
			if noticeLabel.Text == shownText then
				noticeLabel.Visible = false
			end
		end)
	end

	function hud.tryMix()
		if not state then
			return
		end
		if state.isBrewing then
			hud.notice("Your potion is still brewing!")
			return
		end
		if #selected < 2 then
			hud.notice("Tap two ingredients in your bag first.")
			return
		end
		callbacks.onMix(selected[1], selected[2])
		selected = {}
		renderSlots()
	end

	mixButton.Activated:Connect(hud.tryMix)

	itemsButton.Activated:Connect(function()
		if itemsPanel.Visible then
			hidePanel(itemsPanel)
		else
			renderItems()
			showPanel(itemsPanel)
		end
	end)

	bookButton.Activated:Connect(function()
		if bookPanel.Visible then
			hidePanel(bookPanel)
		else
			renderBook()
			showPanel(bookPanel)
		end
	end)

	function hud.openShop()
		renderShop()
		showPanel(shopPanel)
	end

	function hud.closeShop()
		hidePanel(shopPanel)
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
		if changed then
			-- Slot numbers shift when items are removed, so old picks may point at other items.
			selected = {}
		end
		if newState.isBrewing then
			brewEndsAt = os.clock() + newState.brewSecondsLeft
		end
		render()
	end

	function hud.showResult(outcome: { resultId: string, isNewDiscovery: boolean, reward: number })
		local info = Recipes.Results[outcome.resultId]
		if not info then
			return
		end
		resultTitle.Text = if outcome.resultId == Recipes.GLOOP
			then "Splat! You made Gloop"
			else "You made " .. info.displayName .. "!"
		if outcome.isNewDiscovery then
			resultSub.Text = string.format("⭐ NEW DISCOVERY!  +%d 🪙", outcome.reward)
			resultStroke.Color = Ui.Colors.accent
		else
			resultSub.Text = if outcome.resultId == Recipes.GLOOP
				then "Not a recipe... try another pair!"
				else "Added to your items"
			resultStroke.Color = RARITY_COLORS[info.rarity]
		end
		resultFrame.Visible = true
		local shown = resultTitle.Text
		task.delay(3, function()
			if resultTitle.Text == shown then
				resultFrame.Visible = false
			end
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

	-- Brew progress bar and countdown (display only; the server decides when it is done).
	RunService.Heartbeat:Connect(function()
		local brewing = state ~= nil and state.isBrewing
		brewBar.Visible = brewing
		if brewing then
			local total = PlayerData.getBrewDuration(1)
			local left = math.max(0, brewEndsAt - os.clock())
			brewFill.Size = UDim2.fromScale(1 - left / total, 1)
			statusLabel.Text = if left > 0 then string.format("Brewing... %ds", math.ceil(left)) else "Almost done..."
		end
	end)

	render()
	return hud
end

return Hud
