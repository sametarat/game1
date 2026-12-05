--!strict
-- Draws the giant discovery billboard on this client, in the player's language.
-- The server writes the feed (Shared.DiscoveryFeed snapshot, JSON) into the screen's "Feed"
-- attribute. The board turns pages every 5-10 seconds (Shared.BillboardPages: latest discovery,
-- last mixes, slogan, top discoverers, server counter; empty ones skipped) with a slide. A new
-- discovery or egg hunt interrupts at once (so it is up during the finder's cinematic), with a
-- short flash and bounce; then the pages carry on.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BillboardPages = require(ReplicatedStorage.Shared.BillboardPages)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local DiscoveryFeed = require(ReplicatedStorage.Shared.DiscoveryFeed)
local L = require(script.Parent.L)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local BillboardView = {}

local SLIDE_SECONDS = 0.5
local PIXELS_PER_STUD = 24
local SCREEN_COLOR = Color3.fromRGB(28, 22, 42)

local function headshot(userId: number): string
	-- Content id for the avatar head shot; no yielding call needed.
	return string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId)
end

-- `parent`: where the SurfaceGui goes (default: the player's PlayerGui; the engine test passes
-- its own). Returns the SurfaceGui; the page loop ends when it is destroyed.
function BillboardView.start(screen: BasePart, parent: Instance?): SurfaceGui
	local gui = Ui.make("SurfaceGui", {
		Name = "DiscoveryBillboard",
		Adornee = screen,
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = PIXELS_PER_STUD,
		LightInfluence = 0,
		Brightness = 1, -- no extra glow (brightness rules, G8)
		ResetOnSpawn = false,
		Parent = parent or Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	local board = Ui.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = SCREEN_COLOR,
		ClipsDescendants = true,
		Parent = gui,
	})
	local pages: { [string]: Frame } = {}
	local function pageFrame(name: string): Frame
		local f = Ui.make("Frame", {
			Name = "Page_" .. name,
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(1, 0),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = board,
		})
		pages[name] = f
		return f
	end
	local root = pageFrame("discovery")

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

	-- Bottom: the 2 latest entries, big (the top discoverers have their own page).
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
		for i = 1, math.min(2, DiscoveryFeed.RECENT_COUNT) do
			lines[i] = Ui.label({
				Size = UDim2.new(width, -12, 0.14, 0),
				Position = UDim2.new(x, 12, 0.69 + (i - 1) * 0.155, 0),
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = "",
				MaxTextSize = 64,
				Parent = root,
			})
		end
		return lines
	end
	local recentLines = column(0, 1, "billboard.recentTitle")

	-- Text pages: a big title and up to 3 lines.
	local textPages: { [string]: { title: TextLabel, lines: { TextLabel } } } = {}
	for _, name in BillboardPages.ORDER do
		if name ~= "discovery" then
			local f = pageFrame(name)
			local slogan = name == "slogan"
			local title = Ui.label({
				Size = UDim2.new(1, -24, if slogan then 0.45 else 0.22, 0),
				Position = UDim2.new(0, 12, if slogan then 0.12 else 0.04, 0),
				TextColor3 = if slogan then Ui.Colors.accent else Ui.Colors.textDim,
				Text = "",
				MaxTextSize = if slogan then 160 else 70,
				Parent = f,
			})
			local lines = {}
			-- Mixes: 2 tall two-line boxes; counter: one tall box; top: 3 lines; slogan: 1 call.
			local count = if name == "top" then 3 elseif name == "mixes" then BillboardPages.MIX_LINES else 1
			local height = if slogan then 0.3 elseif name == "top" then 0.22 elseif name == "mixes" then 0.34 else 0.6
			local gap = if name == "mixes" then 0.36 else 0.24
			for i = 1, count do
				lines[i] = Ui.label({
					Size = UDim2.new(1, -24, height, 0),
					Position = UDim2.new(0, 12, if slogan then 0.6 else 0.28 + (i - 1) * gap, 0),
					TextXAlignment = if slogan or name == "counter"
						then Enum.TextXAlignment.Center
						else Enum.TextXAlignment.Left,
					TextWrapped = true,
					Text = "",
					MaxTextSize = if slogan or name == "counter" then 80 else 64,
					Parent = f,
				})
			end
			textPages[name] = { title = title, lines = lines }
		end
	end

	local snapshot: BillboardPages.Snapshot = { recent = {}, top = {} }
	local lastShown = -1 -- -1 until the first snapshot: old entries are not replayed on join
	local priority: { DiscoveryFeed.Entry } = {}
	local current: string? = nil
	local sloganShowings = 0

	local function entryText(entry: DiscoveryFeed.Entry): string
		if entry.kind == "tree" and entry.stage then
			return L.t("billboard.tree", { stage = L.t("tree.stage." .. entry.stage) })
		end
		if entry.kind == "snowman" and entry.stage then
			return L.t("billboard.snowman", { step = entry.stage })
		end
		if entry.kind == "unlock" and entry.zone then
			return L.t("billboard.recentUnlock", { player = entry.name, zone = L.t("zone." .. entry.zone) })
		end
		if entry.kind == "gift" and entry.resultId then
			return L.t("billboard.recentGift", { player = entry.name, result = L.result(entry.resultId) })
		end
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
		if current and textPages[current] then
			local page = textPages[current]
			local title, lines = BillboardPages.texts(current, snapshot, L.t, math.max(sloganShowings, 1))
			page.title.Text = title
			for i, line in page.lines do
				line.Text = lines[i] or ""
			end
		end
	end

	-- Slides the new page in from the right, the old one out to the left.
	local function showPage(name: string)
		if name == current then
			return
		end
		if name == "slogan" then
			sloganShowings += 1
		end
		local old = current and pages[current]
		current = name
		renderLists()
		local new = pages[name]
		new.Position = UDim2.fromScale(1, 0)
		new.Visible = true
		local info = TweenInfo.new(SLIDE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(new, info, { Position = UDim2.fromScale(0, 0) }):Play()
		if old then
			local tween = TweenService:Create(old, info, { Position = UDim2.fromScale(-1, 0) })
			tween.Completed:Connect(function()
				if current ~= nil and pages[current] ~= old then
					old.Visible = false
				end
			end)
			tween:Play()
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
		if entry.kind == "tree" and entry.stage then
			-- A whole-server moment: no avatar, the celebration line as the headline.
			avatar.Image = ""
			spotStroke.Color = Ui.RarityColors.Epic or Ui.Colors.accent
			headline.Text = L.t("tree.celebrate." .. entry.stage)
			subline.Text = L.t("billboard.tree", { stage = L.t("tree.stage." .. entry.stage) })
			subline.TextColor3 = Ui.Colors.accent
			return
		end
		if entry.kind == "snowman" and entry.stage then
			-- Kar Dede grew (G18j): a whole-server moment like the tree.
			avatar.Image = ""
			spotStroke.Color = Ui.RarityColors.Epic or Ui.Colors.accent
			headline.Text = L.t("billboard.snowman", { step = entry.stage })
			subline.Text = L.t("karDede.brr")
			subline.TextColor3 = Ui.Colors.accent
			return
		end
		avatar.Image = headshot(entry.userId)
		local color = Ui.RarityColors[entry.rarity or "Common"] or Ui.Colors.accent
		spotStroke.Color = color
		headline.Text = entry.name
		if entry.kind == "gift" and entry.resultId then
			subline.Text = L.t("billboard.gift", { result = L.result(entry.resultId) })
		elseif entry.kind == "unlock" and entry.zone then
			subline.Text = L.t("billboard.unlock", { zone = L.t("zone." .. entry.zone) })
		elseif entry.kind == "hunt" or not entry.resultId then
			subline.Text = L.t("billboard.hunt", { player = entry.name })
		else
			local icon = Catalog.IngredientInfo[Catalog.Results[entry.resultId].visual.base]
			subline.Text = L.t(
				"billboard.discovered",
				{ result = L.result(entry.resultId), icon = if icon then icon.icon else "" }
			)
		end
		-- Rarity colour only on the frame; the text stays bright for contrast.
		subline.TextColor3 = Ui.Colors.accent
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

	-- The page loop: a priority event jumps in at once; otherwise the next page every few
	-- seconds. Waits in short steps so an event never waits for a whole page.
	task.spawn(function()
		local shownAt = os.clock()
		while gui.Parent do
			local entry = BillboardPages.pop(priority)
			if entry then
				showPage("discovery")
				celebrate(entry)
				shownAt = os.clock()
				task.wait(BillboardPages.PRIORITY_SECONDS)
			elseif os.clock() - shownAt >= BillboardPages.secondsFor(current or "discovery") then
				showPage(BillboardPages.nextPage(current, snapshot))
				shownAt = os.clock()
			else
				task.wait(0.25)
			end
		end
	end)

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
			BillboardPages.push(priority, entry)
			lastShown = entry.seq
		end
	end

	screen:GetAttributeChangedSignal("Feed"):Connect(onFeed)
	showPage("discovery")
	onFeed()
	if lastShown < 0 then
		lastShown = 0
	end
	return gui
end

return BillboardView
