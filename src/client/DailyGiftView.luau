--!strict
-- Daily gift on this client (G18d): the "Get your gift" prompt on every DailyGiver (the plaza
-- gift box, or Kar Dede in winter), the 7-day panel with every gift shown in advance, and the
-- short box-opening show (the box shakes, the lid flies off, the gift rises). Kar Dede's arm
-- waves here too. Display only: the server checks the distance and the day.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local DailyGift = require(ReplicatedStorage.Shared.DailyGift)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)
local L = require(script.Parent.L)
local PromptView = require(script.Parent.PromptView)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local UiKit = require(script.Parent.UiKit)

local DailyGiftView = {}

export type Options = {
	world: Instance,
	claim: () -> (),
	closeOtherPanels: () -> (),
}

export type View = {
	setState: (daily: { day: number, ready: boolean, wait: number }?) -> (),
	showClaim: (claim: any) -> (),
	isOpen: () -> boolean,
	close: () -> (),
}

local CARD_W, CARD_H, GAP = 84, 118, 8

local function rewardIcon(r: DailyGift.Reward): string
	if r.kind == "coins" then
		return "🪙"
	elseif r.kind == "xp" then
		return "⭐"
	elseif r.kind == "pack" then
		return "🧪"
	end
	return "🎩"
end

local function rewardText(r: any): string -- DailyGift.Reward or the server's DailyClaim
	if r.kind == "coins" then
		return L.t("daily.coins", { amount = r.amount or 0 })
	elseif r.kind == "xp" then
		return L.t("daily.xp", { amount = r.amount or 0 })
	elseif r.kind == "pack" then
		return L.t("daily.pack")
	end
	return L.item(r.item or "")
end

local function duration(seconds: number): string
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	return L.t("daily.time", { h = h, m = m })
end

function DailyGiftView.create(options: Options): View
	local gui = Ui.make("ScreenGui", {
		Name = "DailyGift",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 4,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = gui }))
	local panelW = 7 * CARD_W + 6 * GAP + 40
	local panel = Ui.make("Frame", {
		Size = UDim2.fromOffset(panelW, 300),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = UiKit.C.ground,
		Visible = false,
		Parent = gui,
	})
	UiKit.corner(panel, 22)
	UiKit.chunky(panel)
	UiKit.popOnShow(panel)
	UiKit.ribbon(panel, L.t("daily.title"), UiKit.C.yellow, UiKit.C.ink)
	local close = Ui.button({
		Size = UDim2.fromOffset(48, 48),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 14, 0, -14),
		Text = "X",
		BackgroundColor3 = Ui.Colors.bad,
		Radius = UiKit.RADIUS.pill,
		ZIndex = 3,
		Parent = panel,
	})
	Ui.label({
		Size = UDim2.new(1, -40, 0, 20),
		Position = UDim2.fromOffset(20, 30),
		Text = L.t("daily.rule"),
		TextColor3 = UiKit.C.textDim,
		MaxTextSize = 15,
		Parent = panel,
	})

	-- Seven day cards, each with its fixed gift.
	local cards: { Frame } = {}
	local marks: { TextLabel } = {}
	for day, reward in DailyGift.REWARDS do
		local card = UiKit.card({
			Size = UDim2.fromOffset(CARD_W, CARD_H),
			Position = UDim2.fromOffset(20 + (day - 1) * (CARD_W + GAP), 60),
			Parent = panel,
		})
		Ui.label({
			Size = UDim2.new(1, 0, 0, 20),
			Position = UDim2.fromOffset(0, 4),
			Text = L.t("daily.day", { day = day }),
			MaxTextSize = 15,
			Parent = card,
		})
		Ui.label({
			Size = UDim2.fromOffset(44, 44),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 26),
			Text = rewardIcon(reward),
			MaxTextSize = 34,
			Parent = card,
		})
		Ui.label({
			Size = UDim2.new(1, -8, 0, 34),
			Position = UDim2.fromOffset(4, 72),
			Text = rewardText(reward),
			TextWrapped = true,
			MaxTextSize = 14,
			Parent = card,
		})
		marks[day] = Ui.label({
			Size = UDim2.fromOffset(26, 26),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 6, 0, -8),
			BackgroundTransparency = 0,
			BackgroundColor3 = UiKit.C.green,
			Text = "✓",
			MaxTextSize = 18,
			Visible = false,
			ZIndex = 3,
			Parent = card,
		})
		UiKit.corner(marks[day], UiKit.RADIUS.pill)
		UiKit.outline(marks[day], 2)
		cards[day] = card
	end

	local claimButton = Ui.button({
		Size = UDim2.fromOffset(260, 52),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 196),
		Text = L.t("daily.claim"),
		BackgroundColor3 = UiKit.C.green,
		MaxTextSize = 24,
		Parent = panel,
	})
	local waitLabel = Ui.label({
		Size = UDim2.new(1, -40, 0, 40),
		Position = UDim2.fromOffset(20, 200),
		Text = "",
		TextColor3 = UiKit.C.textDim,
		MaxTextSize = 18,
		Visible = false,
		Parent = panel,
	})

	-- The opening show, over the panel.
	local show = Ui.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = UiKit.C.ink,
		BackgroundTransparency = 0.35,
		Visible = false,
		ZIndex = 10,
		Parent = panel,
	})
	UiKit.corner(show, 22)
	local box = Ui.make("Frame", {
		Size = UDim2.fromOffset(90, 80),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -40),
		BackgroundColor3 = UiKit.C.pink,
		ZIndex = 11,
		Parent = show,
	})
	UiKit.corner(box, 10)
	UiKit.outline(box)
	Ui.make("Frame", {
		Size = UDim2.new(0, 16, 1, 0),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		BackgroundColor3 = UiKit.C.yellow,
		BorderSizePixel = 0,
		ZIndex = 12,
		Parent = box,
	})
	local lid = Ui.make("Frame", {
		Size = UDim2.fromOffset(104, 24),
		BackgroundColor3 = UiKit.C.pink,
		ZIndex = 13,
		Parent = show,
	})
	UiKit.corner(lid, 8)
	UiKit.outline(lid)
	local prize = Ui.label({
		Size = UDim2.fromOffset(300, 70),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Text = "",
		TextColor3 = UiKit.C.white,
		MaxTextSize = 30,
		ZIndex = 14,
		Parent = show,
	})
	local LID_HOME = UDim2.new(0.5, -52, 1, -128)
	local PRIZE_LOW = UDim2.new(0.5, 0, 1, -80)

	local daily: { day: number, ready: boolean, wait: number }? = nil
	local stateAt = os.clock()
	local claiming = false

	local function render()
		local d = daily
		if not d then
			return
		end
		-- Days of this row already taken: up to the day before the next one.
		local taken = if d.ready then d.day - 1 else (if d.day == 1 then DailyGift.DAYS else d.day - 1)
		if d.ready and d.day == 1 then
			taken = 0
		end
		for day, card in cards do
			marks[day].Visible = day <= taken
			local today = d.ready and day == d.day
			card.BackgroundColor3 = if today
				then UiKit.C.goalHighlight
				elseif day <= taken then UiKit.C.track
				else UiKit.C.white
		end
		claimButton.Visible = d.ready and not claiming
		waitLabel.Visible = not d.ready
		local left = math.max(0, d.wait - (os.clock() - stateAt))
		waitLabel.Text = L.t("daily.comeBack", { time = duration(left) })
	end

	local view = {} :: View

	local function open()
		options.closeOtherPanels()
		panel.Visible = true
		Sfx.play("ui.open")
		render()
	end
	function view.close()
		panel.Visible = false
	end
	function view.isOpen(): boolean
		return panel.Visible
	end
	close.Activated:Connect(function()
		Sfx.play("ui.close")
		view.close()
	end)
	claimButton.Activated:Connect(function()
		if claiming or not (daily and daily.ready) then
			return
		end
		claiming = true
		claimButton.Visible = false
		Sfx.play("ui.click")
		options.claim()
		task.delay(3, function()
			claiming = false -- no answer (too far): the button comes back
			render()
		end)
	end)

	function view.setState(d)
		daily = d
		stateAt = os.clock()
		if panel.Visible then
			render()
		end
	end

	function view.showClaim(claim: any)
		if type(claim) ~= "table" or type(claim.kind) ~= "string" then
			return
		end
		claiming = false
		if not panel.Visible then
			open()
		end
		show.Visible = true
		lid.Position = LID_HOME
		lid.Rotation = 0
		lid.BackgroundTransparency = 0
		box.Rotation = 0
		prize.Position = PRIZE_LOW
		prize.TextTransparency = 1
		prize.Text = (if claim.kind == "item" then "🎩 " else "") .. rewardText(claim)
		Sfx.play("kis.giftOpen")
		task.spawn(function()
			-- Shake.
			for i = 1, 6 do
				local angle = if i % 2 == 0 then -8 else 8
				box.Rotation = angle
				lid.Rotation = angle
				task.wait(0.06)
			end
			box.Rotation = 0
			-- Lid flies off, the gift rises.
			local info = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(lid, info, {
				Position = UDim2.new(0.5, 40, 0, -10),
				Rotation = 40,
				BackgroundTransparency = 1,
			}):Play()
			TweenService:Create(prize, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Position = UDim2.new(0.5, 0, 0.35, 0),
				TextTransparency = 0,
			}):Play()
			task.wait(1.8)
			show.Visible = false
			render()
		end)
	end

	-- Prompts on every gift giver, and Kar Dede's waving arm.
	local function waveArm(model: Model)
		local arm = model:WaitForChild("WaveArm", 10) :: BasePart?
		local shoulder = arm and arm:FindFirstChild("Shoulder") :: Attachment?
		if not arm or not shoulder then
			return
		end
		local pivot = shoulder.WorldCFrame
		local length = arm.Size.X
		task.spawn(function()
			local t = 0
			while model.Parent do
				local camera = workspace.CurrentCamera
				if camera and (camera.CFrame.Position - pivot.Position).Magnitude < 160 then
					t += 1 / 15
					local angle = math.rad(45 + math.sin(t * 5) * 20)
					arm.CFrame = pivot * CFrame.Angles(0, 0, angle) * CFrame.new(length / 2, 0, 0)
				end
				task.wait(1 / 15)
			end
		end)
	end
	local function watchGiver(model: Instance)
		if not model:IsA("Model") or model:GetAttribute("DailyGiver") ~= true then
			return
		end
		local target = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
		if not target or target:FindFirstChild("DailyPrompt") then
			return -- the box came back (winter ended): it still has its prompt
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "DailyPrompt"
		PromptView.style(prompt)
		prompt.ActionText = L.t("prompt.dailyGift")
		prompt.ObjectText = ""
		prompt.HoldDuration = 0
		prompt.RequiresLineOfSight = false
		local isKarDede = model.Name == "KarDede"
		prompt.MaxActivationDistance = Config.INTERACT_RANGE + (if isKarDede then WinterLook.KAR_DEDE_RADIUS else 0)
		prompt.Triggered:Connect(open)
		prompt.Parent = target
		if isKarDede then
			waveArm(model)
		end
	end
	for _, d in options.world:GetDescendants() do
		watchGiver(d)
	end
	options.world.DescendantAdded:Connect(function(d: Instance)
		-- Attributes are set before parenting, so they are there when a model arrives.
		task.defer(watchGiver, d)
	end)

	-- The "come back in" timer counts down while the panel is open.
	task.spawn(function()
		while true do
			if panel.Visible and daily and not daily.ready then
				render()
			end
			task.wait(30)
		end
	end)

	return view
end

return DailyGiftView
