--!strict
-- Progression on screen (G16, kit look G17a): the level pill (number disc, title, XP bar) at
-- the top centre, the 3 goal cards at the left edge, the level / upgrades panel, level badges over every player's head and the
-- short moments (goal done, level up, zone opened). Display only: the server decides XP, goals,
-- levels and upgrades (PlayerData); this file only shows them and sends upgrade requests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ClientStateTypes = require(ReplicatedStorage.Shared.ClientState)
local Progression = require(ReplicatedStorage.Shared.Progression)
local L = require(script.Parent.L)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local UiKit = require(script.Parent.UiKit)
local UiLayout = require(ReplicatedStorage.Shared.UiLayout)

type ClientState = ClientStateTypes.ClientState

local ProgressView = {}

local GOLD = Color3.fromRGB(255, 200, 40)
local GOALS_OPEN_SECONDS = 10 * 60 -- on phones the goal list stays open this long, then folds
local BADGE_DISTANCE = 60

-- Icon per goal kind (emoji, no words).
local GOAL_ICONS: { [string]: string } = {
	collect = "🧺",
	mix = "🧪",
	discover = "🔍",
	rarity = "💎",
	egg = "🥚",
	sell = "💰",
	unlock = "🔓",
}

export type Options = {
	isBusy: () -> boolean, -- a reveal / result card is on screen: moments wait
	isPanelOpen: () -> boolean, -- a HUD panel is open: the goals list steps aside (G16b)
	onBuyUpgrade: (kind: string) -> (),
	playUnlock: (zone: string, done: () -> ()) -> (), -- Client.ZoneGatesView cinematic
}

export type News = {
	xp: number,
	coins: number,
	levelUps: { number },
	zones: { string },
	goalsDone: { { id: string, kind: string, param: string?, coins: number } },
}

function ProgressView.create(options: Options)
	local player = Players.LocalPlayer
	local state: ClientState? = nil
	local startedAt = os.clock()

	local gui = Ui.make("ScreenGui", {
		Name = "MixProgress",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 2,
		Parent = player:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = gui }))

	------------------------------------------------------------------ level pill (docs/arayuz/Main.png)
	local H = UiLayout.HUD
	local bar = Ui.button({
		Size = UDim2.fromOffset(H.level.w, H.level.h),
		Text = "",
		BackgroundColor3 = UiKit.C.white,
		Radius = UiKit.RADIUS.pill,
		Parent = gui,
	})
	local levelLabel = Ui.label({
		Size = UDim2.fromOffset(34, 34),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 2, 0.5, -2),
		BackgroundTransparency = 0,
		BackgroundColor3 = UiKit.C.purpleText,
		TextColor3 = UiKit.C.white,
		Text = "",
		MaxTextSize = 18,
		Parent = bar,
	})
	UiKit.corner(levelLabel, UiKit.RADIUS.pill)
	UiKit.outline(levelLabel, 2)
	local titleLabel = Ui.label({
		Size = UDim2.new(1, -48, 0, 16),
		Position = UDim2.fromOffset(42, 1),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 14,
		Parent = bar,
	})
	local xpBar = UiKit.progressBar({
		Size = UDim2.new(1, -52, 0, 10),
		Position = UDim2.fromOffset(42, 20),
		Parent = bar,
	})
	local xpLabel = Ui.label({ Size = UDim2.fromOffset(0, 0), Text = "", Visible = false, Parent = bar })

	------------------------------------------------------------------ goals (left edge)
	local goalsFrame = Ui.make("Frame", {
		Size = UDim2.fromOffset(H.goals.w, H.goals.header + 3 * (H.goals.row + H.goals.gap)),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	-- Ink title strip ("Goals 1/3"); the whole strip is the fold button (48 px tall to tap).
	local goalsHeader = Ui.make("TextButton", {
		Size = UDim2.new(1, 0, 0, H.goals.header),
		BackgroundTransparency = 1,
		Text = "",
		Parent = goalsFrame,
	})
	local headerStrip = Ui.make("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		Position = UDim2.fromOffset(0, 7),
		BackgroundColor3 = UiKit.C.ink,
		Parent = goalsHeader,
	})
	UiKit.corner(headerStrip, 10)
	local headerText = Ui.label({
		Size = UDim2.new(1, -60, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		Text = "",
		TextColor3 = UiKit.C.white,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 18,
		Parent = headerStrip,
	})
	local headerCount = Ui.label({
		Size = UDim2.new(0, 50, 1, 0),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 0),
		Text = "",
		TextColor3 = UiKit.C.headerText,
		TextXAlignment = Enum.TextXAlignment.Right,
		MaxTextSize = 14,
		Parent = headerStrip,
	})
	-- Icon tint per goal kind (the kit's soft icon grounds).
	local ICON_GROUND: { [string]: Color3 } = {
		rarity = Color3.fromRGB(220, 235, 255),
		egg = Color3.fromRGB(241, 230, 255),
		unlock = Color3.fromRGB(223, 255, 233),
	}
	local goalRows: { Frame } = {}
	for i = 1, 3 do
		local row = UiKit.card({
			Size = UDim2.new(1, 0, 0, H.goals.row),
			Position = UDim2.fromOffset(0, H.goals.header + H.goals.gap + (i - 1) * (H.goals.row + H.goals.gap)),
			Parent = goalsFrame,
		})
		UiKit.iconBox({
			Name = "Icon",
			Size = UDim2.fromOffset(30, 30),
			Position = UDim2.fromOffset(6, 5),
			Parent = row,
		})
		Ui.label({
			Name = "Text",
			Size = UDim2.new(1, -86, 0, 18),
			Position = UDim2.fromOffset(42, 4),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 14,
			Parent = row,
		})
		local goalBar = UiKit.progressBar({
			Size = UDim2.new(1, -86, 0, 8),
			Position = UDim2.fromOffset(42, 26),
			Parent = row,
		})
		goalBar.fill.Name = "Fill"
		goalBar.frame.Name = "Bar"
		Ui.label({
			Name = "Count",
			Size = UDim2.fromOffset(38, 36),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 2),
			Text = "",
			MaxTextSize = 14,
			Parent = row,
		})
		goalRows[i] = row
	end

	-- Places the pill and the goals for the current screen (Shared.UiLayout.hud).
	local function layout()
		local scale = math.max(UiKit.scale, 0.01)
		local w, h = gui.AbsoluteSize.X / scale, gui.AbsoluteSize.Y / scale
		if w <= 0 or h <= 0 then
			return
		end
		local rects = UiLayout.hud(w, h, Progression.MAX_BAG)
		bar.Position = UDim2.fromOffset(rects.level.x, rects.level.y)
		goalsFrame.Position = UDim2.fromOffset(rects.goalsHeader.x, rects.goalsHeader.y)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	-- Phones fold the list after the first minutes; it opens with one tap on the header.
	local goalsOpen = true
	local userToggled = false
	local function layoutGoals()
		for _, row in goalRows do
			row.Visible = goalsOpen
		end
		headerText.Text = L.t("goals.title") .. (if goalsOpen then "  ▾" else "  ▸")
	end
	goalsHeader.Activated:Connect(function()
		Sfx.play("ui.click")
		userToggled = true
		goalsOpen = not goalsOpen
		layoutGoals()
	end)
	task.delay(GOALS_OPEN_SECONDS, function()
		if UserInputService.TouchEnabled and not userToggled then
			goalsOpen = false
			layoutGoals()
		end
	end)
	layoutGoals()

	local function goalText(goal: ClientStateTypes.Goal): string
		local zone = if goal.param and goal.kind == "unlock" then L.t("zone." .. goal.param) else ""
		return L.t("goal." .. goal.id, { zone = zone })
	end

	------------------------------------------------------------------ level / upgrades panel
	local panel = Ui.make("Frame", {
		Size = UDim2.fromOffset(380, 300),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Ui.Colors.panel,
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	})
	Ui.corner(panel, 22)
	Ui.chunky(panel) -- kit: ink outline + hard shadow (G17a)
	UiKit.popOnShow(panel)
	local panelTitle = Ui.label({
		Size = UDim2.new(1, -60, 0, 36),
		Position = UDim2.fromOffset(12, 6),
		Text = "",
		TextColor3 = UiKit.C.purpleText,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 24,
		ZIndex = 11,
		Parent = panel,
	})
	local closeButton = Ui.button({
		Size = UDim2.fromOffset(48, 48),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 6),
		Text = "✕",
		BackgroundColor3 = Ui.Colors.bad,
		Radius = UiKit.RADIUS.pill,
		ZIndex = 11,
		Parent = panel,
	})
	local infoLines: { TextLabel } = {}
	for i = 1, 4 do
		infoLines[i] = Ui.label({
			Size = UDim2.new(1, -24, 0, 20),
			Position = UDim2.fromOffset(12, 40 + (i - 1) * 22),
			Text = "",
			TextColor3 = if i == 1 then Ui.Colors.text else Ui.Colors.textDim,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 16,
			ZIndex = 11,
			Parent = panel,
		})
	end
	Ui.label({
		Size = UDim2.new(1, -24, 0, 24),
		Position = UDim2.fromOffset(12, 132),
		Text = L.t("upgrade.title"),
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 18,
		ZIndex = 11,
		Parent = panel,
	})
	type UpgradeRow = { name: TextLabel, desc: TextLabel, buy: TextButton }
	local upgradeRows: { [string]: UpgradeRow } = {}
	for i, kind in { "fastMix", "bigBag" } do
		local row = Ui.make("Frame", {
			Size = UDim2.new(1, -24, 0, 50),
			Position = UDim2.fromOffset(12, 158 + (i - 1) * 56),
			BackgroundColor3 = Ui.Colors.panelLight,
			ZIndex = 11,
			Parent = panel,
		})
		Ui.corner(row, 10)
		local name = Ui.label({
			Size = UDim2.new(1, -150, 0, 26),
			Position = UDim2.fromOffset(8, 2),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 16,
			ZIndex = 12,
			Parent = row,
		})
		local desc = Ui.label({
			Size = UDim2.new(1, -150, 0, 20),
			Position = UDim2.fromOffset(8, 27),
			Text = "",
			TextColor3 = Ui.Colors.textDim,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 13,
			ZIndex = 12,
			Parent = row,
		})
		local buy = Ui.button({
			Size = UDim2.fromOffset(132, 48),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0.5, 0),
			Text = "",
			BackgroundColor3 = Ui.Colors.good,
			MaxTextSize = 16,
			ZIndex = 12,
			Parent = row,
		})
		buy.Activated:Connect(function()
			local s = state
			if not s or not s.progress then
				return
			end
			local tier = (s.progress.upgrades :: any)[kind] or 0
			local price = Progression.upgradePrice(kind, tier)
			if not price or s.coins < price then
				Sfx.play("ui.boop")
				return
			end
			Sfx.play("ui.click")
			options.onBuyUpgrade(kind)
		end)
		upgradeRows[kind] = { name = name, desc = desc, buy = buy }
	end
	Ui.label({
		Size = UDim2.new(1, -24, 0, 18),
		Position = UDim2.fromOffset(12, 272),
		Text = L.t("upgrade.passNote"),
		TextColor3 = Ui.Colors.textDim,
		MaxTextSize = 12,
		ZIndex = 11,
		Parent = panel,
	})
	bar.Activated:Connect(function()
		Sfx.play(if panel.Visible then "ui.close" else "ui.open")
		panel.Visible = not panel.Visible
	end)
	closeButton.Activated:Connect(function()
		Sfx.play("ui.close")
		panel.Visible = false
	end)

	------------------------------------------------------------------ banner (moments)
	local banner = Ui.label({
		Size = UDim2.fromOffset(360, 44),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 40),
		BackgroundTransparency = 0,
		BackgroundColor3 = GOLD,
		TextColor3 = Ui.Colors.text,
		Text = "",
		Visible = false,
		MaxTextSize = 24,
		ZIndex = 8,
		Parent = gui,
	})
	Ui.corner(banner, 22)
	UiKit.chunky(banner)
	local bannerScale = Ui.make("UIScale", { Parent = banner })

	local function showBanner(text: string, seconds: number)
		banner.Text = text
		banner.Visible = true
		bannerScale.Scale = 0.6
		TweenService:Create(bannerScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.wait(seconds)
		banner.Visible = false
	end

	------------------------------------------------------------------ level badges
	-- A small "⭐ 7" over every player's head, from the server's MixerLevel attribute.
	local function badgeFor(other: Player)
		local function attach(character: Model)
			local head = character:WaitForChild("Head", 10) :: BasePart?
			if not head then
				return
			end
			local badge = Ui.make("BillboardGui", {
				Name = "LevelBadge",
				Size = UDim2.fromOffset(56, 24),
				StudsOffset = Vector3.new(0, 2.9, 0),
				MaxDistance = BADGE_DISTANCE,
				AlwaysOnTop = false,
				Adornee = head,
				Parent = head,
			})
			local label = Ui.label({
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 0.25,
				BackgroundColor3 = Ui.Colors.panel,
				TextColor3 = GOLD,
				Text = "",
				MaxTextSize = 18,
				Parent = badge,
			})
			Ui.corner(label, 12)
			-- An earned title (G18f) goes after the level: "⭐ 7 · ❄️ Winter Wizard". Only fixed
			-- texts from Strings, never anything a player typed.
			local function update()
				local level = other:GetAttribute("MixerLevel")
				local title = other:GetAttribute("Title")
				local titleKey = if type(title) == "string" then "title." .. title else nil
				local hasTitle = titleKey ~= nil and L.has(titleKey)
				label.Text = if type(level) == "number"
					then "⭐ " .. level .. (if hasTitle then "  ❄️ " .. L.t(titleKey :: string) else "")
					else ""
				badge.Size = UDim2.fromOffset(if hasTitle then 190 else 56, 24)
				badge.Enabled = type(level) == "number"
			end
			local conn = other:GetAttributeChangedSignal("MixerLevel"):Connect(update)
			local titleConn = other:GetAttributeChangedSignal("Title"):Connect(update)
			badge.Destroying:Once(function()
				conn:Disconnect()
				titleConn:Disconnect()
			end)
			update()
		end
		other.CharacterAdded:Connect(attach)
		if other.Character then
			task.spawn(attach, other.Character)
		end
	end
	for _, other in Players:GetPlayers() do
		badgeFor(other)
	end
	Players.PlayerAdded:Connect(badgeFor)

	------------------------------------------------------------------ rendering
	local function render()
		local s = state
		if not s or not s.progress then
			return
		end
		local p = s.progress
		levelLabel.Text = tostring(p.level)
		titleLabel.Text = L.t(Progression.titleFor(p.level))
		local share = if p.need > 0 then math.clamp(p.into / p.need, 0, 1) else 1
		TweenService:Create(xpBar.fill, TweenInfo.new(0.4), { Size = UDim2.fromScale(share, 1) }):Play()
		xpLabel.Text = if p.level >= Progression.MAX_LEVEL then "⭐" else p.into .. " / " .. p.need
		local done = 0
		for _, goal in p.goals do
			if goal.have >= goal.target then
				done += 1
			end
		end
		headerCount.Text = done .. "/" .. #p.goals

		for i, row in goalRows do
			local goal = p.goals[i]
			local icon = row:FindFirstChild("Icon") :: TextLabel
			local text = row:FindFirstChild("Text") :: TextLabel
			local count = row:FindFirstChild("Count") :: TextLabel
			local goalFill = (row:FindFirstChild("Bar") :: Frame):FindFirstChild("Fill") :: Frame
			if goal then
				icon.Text = GOAL_ICONS[goal.kind] or "⭐"
				icon.BackgroundColor3 = ICON_GROUND[goal.kind] or UiKit.C.ground
				text.Text = goalText(goal)
				count.Text = goal.have .. "/" .. goal.target
				goalFill.Size = UDim2.fromScale(math.clamp(goal.have / math.max(goal.target, 1), 0, 1), 1)
				-- The kit marks the zone-unlock goal with a warm ground.
				row.BackgroundColor3 = if goal.kind == "unlock" then UiKit.C.goalHighlight else UiKit.C.white
			else
				icon.Text, text.Text, count.Text = "", "", ""
				goalFill.Size = UDim2.fromScale(0, 1)
			end
		end

		panelTitle.Text = L.t("progress.panelTitle", { level = p.level })
		infoLines[1].Text = L.t("progress.titleLine", { title = L.t(Progression.titleFor(p.level)) })
		infoLines[2].Text = if p.level >= Progression.MAX_LEVEL
			then L.t("progress.maxLine")
			else L.t("progress.xpLine", { into = p.into, need = p.need })
		infoLines[3].Text = if p.level >= Progression.MAX_LEVEL
			then ""
			else L.t("progress.nextReward", { coins = Progression.levelCoins(p.level + 1) })
		local nextZone, need, level = Progression.nextLock(p.unlockedZones)
		infoLines[4].Text = if nextZone
			then L.t(
				"progress.nextZone",
				{ zone = L.t("zone." .. nextZone), need = need, have = p.discoveries, level = level }
			)
			else L.t("progress.allZones")

		for kind, row in upgradeRows do
			local tier = (p.upgrades :: any)[kind] or 0
			local max = Progression.maxTier(kind)
			local price = Progression.upgradePrice(kind, tier)
			row.name.Text = L.t("upgrade." .. kind, { tier = tier, max = max })
			if kind == "fastMix" then
				local factor = Progression.UPGRADES.fastMix.factors[math.min(tier + 1, max)]
				row.desc.Text = L.t("upgrade.fastMixDesc", { percent = math.floor(factor * 100 + 0.5) })
			else
				row.desc.Text = L.t("upgrade.bigBagDesc", { slots = Progression.bagSize(math.min(tier + 1, max)) })
			end
			if price then
				row.buy.Text = L.t("upgrade.buy", { price = price })
				row.buy.BackgroundColor3 = if s.coins >= price then Ui.Colors.good else Ui.Colors.slotEmpty
			else
				row.buy.Text = L.t("upgrade.max")
				row.buy.BackgroundColor3 = Ui.Colors.slotEmpty
			end
			-- Pass owners already brew at the floor: no Fast Mix for sale (G16b, server refuses too).
			if kind == "fastMix" and s.quickBrew then
				row.desc.Text = L.t("upgrade.passCovers")
				row.buy.Text = L.t("upgrade.max")
				row.buy.BackgroundColor3 = Ui.Colors.slotEmpty
			end
		end
	end

	------------------------------------------------------------------ moments
	local queue: { News } = {}
	local running = false
	local function waitQuiet()
		local waited = 0
		while options.isBusy() and waited < 15 do
			waited += task.wait(0.25)
		end
	end
	local function runQueue()
		if running then
			return
		end
		running = true
		task.spawn(function()
			while #queue > 0 do
				local news = table.remove(queue, 1) :: News
				waitQuiet()
				for _, zone in news.zones do
					local done = false
					options.playUnlock(zone, function()
						done = true
					end)
					local waited = 0
					while not done and waited < 8 do
						waited += task.wait(0.1)
					end
					Sfx.play("discovery.reward")
					showBanner(L.t("progress.zoneOpened", { zone = L.t("zone." .. zone) }), 2.5)
				end
				for _, goal in news.goalsDone do
					Sfx.play("coin.small")
					showBanner(L.t("goals.done", { coins = goal.coins }) .. "  " .. goalText(goal :: any), 1.8)
				end
				for _, level in news.levelUps do
					Sfx.play("level.up")
					TweenService:Create(bar, TweenInfo.new(0.2), { BackgroundColor3 = GOLD }):Play()
					task.delay(0.6, function()
						TweenService:Create(bar, TweenInfo.new(0.6), { BackgroundColor3 = UiKit.C.white }):Play()
					end)
					showBanner(L.t("progress.levelUp", { level = level, coins = Progression.levelCoins(level) }), 2.2)
					local title = Progression.titleFor(level)
					if title ~= Progression.titleFor(level - 1) then
						showBanner(L.t("progress.newTitle", { title = L.t(title) }), 2.2)
					end
				end
			end
			running = false
		end)
	end

	local view = {}

	function view.setState(newState: ClientState)
		state = newState
		render()
	end

	function view.onNews(news: News)
		if type(news) ~= "table" then
			return
		end
		if #news.zones == 0 and #news.goalsDone == 0 and #news.levelUps == 0 then
			return -- XP only: the bar fills with the next state
		end
		table.insert(queue, news)
		runQueue()
	end

	-- The goals list would cover the right edge of centred HUD panels (and swallow their taps).
	task.spawn(function()
		while gui.Parent do
			goalsFrame.Visible = not options.isPanelOpen()
			task.wait(0.25)
		end
	end)

	function view.setVisible(visible: boolean)
		gui.Enabled = visible
	end

	function view.sessionSeconds(): number
		return os.clock() - startedAt
	end

	return view
end

return ProgressView
