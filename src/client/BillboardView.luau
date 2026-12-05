--!strict
-- Draws the giant discovery billboard on this client, in the player's language.
-- The server writes the feed (Shared.DiscoveryFeed snapshot, JSON) into the screen's "Feed"
-- attribute; new entries are shown one after another with a short flash and bounce.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local DiscoveryFeed = require(ReplicatedStorage.Shared.DiscoveryFeed)
local L = require(script.Parent.L)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local BillboardView = {}

local SHOW_SECONDS = 3
local MAX_QUEUE = 5 -- minimum time each new entry stays in the spotlight
local PIXELS_PER_STUD = 24
local SCREEN_COLOR = Color3.fromRGB(28, 22, 42)

local function headshot(userId: number): string
	-- Content id for the avatar head shot; no yielding call needed.
	return string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId)
end

function BillboardView.start(screen: BasePart)
	local gui = Ui.make("SurfaceGui", {
		Name = "DiscoveryBillboard",
		Adornee = screen,
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = PIXELS_PER_STUD,
		LightInfluence = 0,
		Brightness = 1, -- no extra glow (brightness rules, G8)
		ResetOnSpawn = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	local root = Ui.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = SCREEN_COLOR,
		Parent = gui,
	})

	-- Top: the spotlight (avatar, name, result).
	local spot = Ui.make("Frame", {
		Size = UDim2.new(1, -24, 0.58, -12),
		Position = UDim2.fromOffset(12, 12),
		BackgroundColor3 = Color3.fromRGB(48, 38, 72),
		Parent = root,
	})
	Ui.corner(spot, 18)
	local spotStroke = Ui.stroke(spot, Ui.Colors.accent, 6)
	local spotScale = Ui.make("UIScale", { Parent = spot })
	local avatar = Ui.make("ImageLabel", {
		Size = UDim2.fromScale(0.3, 0.9),
		Position = UDim2.fromScale(0.02, 0.05),
		BackgroundColor3 = Color3.fromRGB(80, 70, 110),
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		Parent = spot,
	})
	Ui.corner(avatar, 16)
	Ui.make("UIAspectRatioConstraint", { AspectRatio = 1, Parent = avatar })
	local headline = Ui.label({
		Size = UDim2.fromScale(0.62, 0.45),
		Position = UDim2.fromScale(0.35, 0.05),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = L.t("billboard.waiting"),
		MaxTextSize = 90, -- the default 28 px is tiny on a 26-stud screen
		Parent = spot,
	})
	local subline = Ui.label({
		Size = UDim2.fromScale(0.62, 0.42),
		Position = UDim2.fromScale(0.35, 0.52),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.Colors.accent,
		Text = "",
		MaxTextSize = 80,
		Parent = spot,
	})
	-- Confetti emojis around the spotlight frame, only during a new entry.
	local confetti: { TextLabel } = {}
	for i = 1, 8 do
		confetti[i] = Ui.label({
			Size = UDim2.fromOffset(40, 40),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((i - 0.5) / 8, if i % 2 == 0 then 0 else 1),
			Text = if i % 2 == 0 then "🎉" else "✨",
			Visible = false,
			Parent = spot,
		})
	end

	-- Bottom left: latest 3. Bottom right: top 3 of this session (big enough to read from the spawn).
	local function column(x: number, width: number, titleKey: string): { TextLabel }
		Ui.label({
			Size = UDim2.new(width, -12, 0.08, 0),
			Position = UDim2.new(x, 12, 0.6, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.Colors.textDim,
			Text = L.t(titleKey),
			MaxTextSize = 48,
			Parent = root,
		})
		local lines = {}
		for i = 1, DiscoveryFeed.RECENT_COUNT do
			lines[i] = Ui.label({
				Size = UDim2.new(width, -12, 0.095, 0),
				Position = UDim2.new(x, 12, 0.69 + (i - 1) * 0.1, 0),
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = "",
				MaxTextSize = 48,
				Parent = root,
			})
		end
		return lines
	end
	local recentLines = column(0, 0.58, "billboard.recentTitle")
	local topLines = column(0.58, 0.42, "billboard.topTitle")

	local snapshot: { recent: { DiscoveryFeed.Entry }, top: { DiscoveryFeed.Top } } = { recent = {}, top = {} }
	local lastShown = -1 -- -1 until the first snapshot: old entries are not replayed on join
	local queue: { DiscoveryFeed.Entry } = {}
	local showing = false

	local function entryText(entry: DiscoveryFeed.Entry): string
		if entry.kind == "hunt" or not entry.resultId then
			return L.t("billboard.recentHunt", { player = entry.name })
		end
		return L.t("billboard.recentLine", { player = entry.name, result = L.result(entry.resultId) })
	end

	local function renderLists()
		for i, line in recentLines do
			local entry = snapshot.recent[i]
			line.Text = if entry then entryText(entry) else ""
		end
		for i, line in topLines do
			local top = snapshot.top[i]
			line.Text = if top then L.t("billboard.topLine", { rank = i, player = top.name, count = top.count }) else ""
		end
	end

	local function spotlight(entry: DiscoveryFeed.Entry?)
		if not entry then
			avatar.Image = ""
			headline.Text = L.t("billboard.waiting")
			subline.Text = ""
			spotStroke.Color = Ui.Colors.accent
			return
		end
		avatar.Image = headshot(entry.userId)
		local color = Ui.RarityColors[entry.rarity or "Common"] or Ui.Colors.accent
		spotStroke.Color = color
		headline.Text = entry.name
		if entry.kind == "hunt" or not entry.resultId then
			subline.Text = L.t("billboard.hunt", { player = entry.name })
		else
			local icon = Catalog.IngredientInfo[Catalog.Results[entry.resultId].visual.base]
			subline.Text = L.t(
				"billboard.discovered",
				{ result = L.result(entry.resultId), icon = if icon then icon.icon else "" }
			)
		end
		subline.TextColor3 = color
	end

	local function celebrate(entry: DiscoveryFeed.Entry)
		spotlight(entry)
		Sfx.play("billboard.drop")
		local color = Ui.RarityColors[entry.rarity or "Common"] or Ui.Colors.accent
		-- Short, soft flash of the background (no light, no bloom) and a bounce.
		spot.BackgroundColor3 = color:Lerp(Color3.fromRGB(48, 38, 72), 0.4)
		TweenService:Create(spot, TweenInfo.new(0.8), { BackgroundColor3 = Color3.fromRGB(48, 38, 72) }):Play()
		spotScale.Scale = 0.85
		TweenService:Create(spotScale, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		for i, c in confetti do
			c.Visible = true
			c.Rotation = 0
			TweenService:Create(c, TweenInfo.new(1.5), { Rotation = if i % 2 == 0 then 30 else -30 }):Play()
		end
		task.delay(1.8, function()
			for _, c in confetti do
				c.Visible = false
			end
		end)
	end

	local function pump()
		if showing then
			return
		end
		showing = true
		task.spawn(function()
			-- A busy server must not leave the board minutes behind: keep only the newest few.
			while #queue > MAX_QUEUE do
				table.remove(queue, 1)
			end
			while #queue > 0 do
				celebrate(table.remove(queue, 1) :: DiscoveryFeed.Entry)
				task.wait(SHOW_SECONDS)
			end
			showing = false
		end)
	end

	local function onFeed()
		local raw = screen:GetAttribute("Feed")
		if type(raw) ~= "string" or raw == "" then
			return
		end
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
		if not ok or type(decoded) ~= "table" then
			return
		end
		snapshot = decoded
		renderLists()
		local newest = snapshot.recent[1]
		if lastShown < 0 then
			-- First look after joining: show the latest entry quietly.
			lastShown = if newest then newest.seq else 0
			spotlight(newest)
			return
		end
		for _, entry in DiscoveryFeed.unseen(snapshot.recent, lastShown) do
			table.insert(queue, entry)
			lastShown = entry.seq
		end
		pump()
	end

	screen:GetAttributeChangedSignal("Feed"):Connect(onFeed)
	onFeed()
	if lastShown < 0 then
		lastShown = 0
	end
end

return BillboardView
