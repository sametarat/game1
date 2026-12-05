--!strict
-- Giving Kar Dede a gift on this client (G18i, docs/arayuz/KarDedeHediye.png).
--  * Next to Kar Dede (winter only) a "You can give" strip opens above the bag: ingredients from
--    the bag and creatures you have spares of. Tap a card to pick it, tap again to give
--    (no accidental gifts). Last copies and worn items stay faded with the reason on the card.
--  * Everyone sees the show, bigger with rarity: a speech bubble always; Common: rosy cheeks and
--    the creature flies to the tree; Rare: the hat flies up and spins, the tree lights ripple;
--    Epic: the creature goes up over the plaza and bursts into snow; Gloop: a sneeze that blows
--    the carrot nose off (it comes back).
--  * Named ornaments hang on the tree from its "Ornaments" attribute (server-filtered names).
-- Display only: the server (GameService.onGiveKarDede) checks and pays everything.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local CommunityTree = require(ReplicatedStorage.Shared.CommunityTree)
local Effects = require(script.Parent.Effects)
local EventsClient = require(script.Parent.EventsClient)
local KarDedeGift = require(ReplicatedStorage.Shared.KarDedeGift)
local KarDedeGrowth = require(ReplicatedStorage.Shared.KarDedeGrowth)
local L = require(script.Parent.L)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local UiKit = require(script.Parent.UiKit)
local UiLayout = require(ReplicatedStorage.Shared.UiLayout)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)

local KarDedeGiftView = {}

export type Options = {
	world: Instance,
	give: (source: string, value: any) -> (),
	giveSnowball: () -> (), -- makes Kar Dede grow (G18j)
	isPanelOpen: () -> boolean,
}
export type View = {
	setState: (state: any) -> (),
	show: (info: any) -> (),
	grew: (info: any) -> (),
}

local CARD_W, CARD_H = 96, 104
local NEAR = WinterLook.KAR_DEDE_RADIUS + 12 -- studs from Kar Dede's centre (server allows a bit more)

local reduced = false
function KarDedeGiftView.setReduceEffects(on: boolean)
	reduced = on
end

local function fxFolder(): Instance
	local folder = workspace:FindFirstChild("KarDedeFx")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "KarDedeFx"
		folder.Parent = workspace
	end
	return folder :: Instance
end

local function ball(size: number, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(size, size, size)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = color
	return p
end

local function colorOf(itemId: string): Color3
	local info = Catalog.Results[itemId]
	if info then
		return Ui.rgb(info.visual.color)
	end
	local ingredient = Catalog.IngredientInfo[itemId]
	return if ingredient then Ui.rgb(ingredient.color) else Color3.new(1, 1, 1)
end

-- A ball that flies on an arc from `from` to `to`, then calls `done` (task loop, no per-frame hook).
local function fly(from: Vector3, to: Vector3, color: Color3, size: number, seconds: number, done: (() -> ())?)
	local p = ball(size, color)
	p.Position = from
	p.Parent = fxFolder()
	task.spawn(function()
		local t = 0
		local lift = math.min((to - from).Magnitude * 0.3, 10)
		while t < seconds do
			local a = t / seconds
			p.Position = from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * lift, 0)
			t += task.wait(1 / 30)
		end
		p:Destroy()
		if done then
			done()
		end
	end)
end

local function puff(at: Vector3, size: number, color: Color3?)
	local p = ball(0.6, color or Color3.fromRGB(WinterLook.SNOW[1], WinterLook.SNOW[2], WinterLook.SNOW[3]))
	p.Material = Enum.Material.Snow
	p.Position = at
	p.Transparency = 0.2
	p.Parent = fxFolder()
	local tween =
		TweenService:Create(p, TweenInfo.new(0.45), { Size = Vector3.new(size, size, size), Transparency = 1 })
	tween.Completed:Connect(function()
		p:Destroy()
	end)
	tween:Play()
end

function KarDedeGiftView.create(options: Options): View
	local player = Players.LocalPlayer
	local state: any = nil
	local picked: string? = nil -- "bag:3" or "result:SharkCat"

	------------------------------------------------------------------ world lookups
	local function winterFolder(): Instance?
		local events = options.world:FindFirstChild("Events")
		return events and events:FindFirstChild(WinterLook.EVENT)
	end
	local function karDede(): Model?
		local folder = winterFolder()
		local m = folder and folder:FindFirstChild("KarDede")
		return if m and m:IsA("Model") then m else nil
	end
	local function tree(): Model?
		local folder = winterFolder()
		local m = folder and folder:FindFirstChild("ChristmasTree")
		return if m and m:IsA("Model") then m else nil
	end
	local function headOf(model: Model): Vector3
		local cf, size = model:GetBoundingBox()
		return cf.Position + Vector3.new(0, size.Y / 2 - 3, 0)
	end
	local function treeBase(model: Model): Vector3
		return model:GetPivot().Position - Vector3.new(0, CommunityTree.TRUNK_HEIGHT / 2, 0)
	end

	------------------------------------------------------------------ the gift strip
	local gui = Ui.make("ScreenGui", {
		Name = "KarDedeGift",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 3,
		Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = gui }))
	local panel = UiKit.card({
		Size = UDim2.fromOffset(620, 160),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = UiKit.C.ink,
		Parent = gui,
	})
	local hint = UiKit.card({
		Size = UDim2.fromOffset(330, 40),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 0, -10),
		Parent = panel,
	})
	Ui.label({
		Size = UDim2.new(1, -16, 1, -UiKit.DEPTH),
		Position = UDim2.fromOffset(8, 0),
		Text = L.t("karGift.hint"),
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 15,
		Parent = hint,
	})
	-- "What happens?": a "?" button that shows the rarity list (cream note, like the kit).
	local infoButton = UiKit.button({
		Size = UDim2.fromOffset(48, 48),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 0, -6),
		Text = "?",
		BackgroundColor3 = UiKit.C.yellow,
		Parent = panel,
	})
	local info = UiKit.card({
		Size = UDim2.fromOffset(260, 130),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -56, 0, -6),
		BackgroundColor3 = UiKit.C.cream,
		Visible = false,
		Parent = panel,
	})
	Ui.label({
		Size = UDim2.new(1, -16, 0, 22),
		Position = UDim2.fromOffset(8, 4),
		Text = L.t("karGift.whatTitle"),
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 17,
		Parent = info,
	})
	Ui.label({
		Size = UDim2.new(1, -16, 1, -34),
		Position = UDim2.fromOffset(8, 26),
		Text = L.t("karGift.what"),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = UiKit.C.textDim,
		MaxTextSize = 14,
		Parent = info,
	})
	infoButton.Activated:Connect(function()
		Sfx.play("ui.click")
		info.Visible = not info.Visible
	end)
	Ui.label({
		Size = UDim2.new(0.5, -12, 0, 26),
		Position = UDim2.fromOffset(12, 6),
		Text = L.t("karGift.title"),
		TextColor3 = UiKit.C.white,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 18,
		Parent = panel,
	})
	local leftLabel = Ui.label({
		Size = UDim2.new(0.5, -12, 0, 26),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 6),
		Text = "",
		TextColor3 = UiKit.C.headerText,
		TextXAlignment = Enum.TextXAlignment.Right,
		MaxTextSize = 16,
		Parent = panel,
	})
	local strip = Ui.make("ScrollingFrame", {
		Size = UDim2.new(1, -20, 0, CARD_H + 12),
		Position = UDim2.fromOffset(10, 36),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		Parent = panel,
	})
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = strip,
	})
	local empty = Ui.label({
		Size = UDim2.new(1, -20, 0, 40),
		Position = UDim2.fromOffset(10, 70),
		Text = L.t("karGift.empty"),
		TextColor3 = UiKit.C.headerText,
		MaxTextSize = 16,
		Visible = false,
		Parent = panel,
	})

	local function layout()
		local scale = math.max(UiKit.scale, 0.01)
		local w, h = gui.AbsoluteSize.X / scale, gui.AbsoluteSize.Y / scale
		if w <= 0 or h <= 0 then
			return
		end
		local bag = UiLayout.hud(w, h, Progression.MAX_BAG).bag
		panel.Size = UDim2.fromOffset(math.min(620, w - 40), 160)
		panel.Position = UDim2.fromOffset(w / 2, bag.y - 10)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	local render: () -> ()

	local function card(order: number, key: string, itemId: string, count: number?, problem: string?)
		local isPicked = picked == key
		local button = UiKit.button({
			Size = UDim2.fromOffset(CARD_W, CARD_H),
			Text = "",
			BackgroundColor3 = if problem then UiKit.C.textDim elseif isPicked then UiKit.C.yellow else UiKit.C.white,
			LayoutOrder = order,
			Parent = strip,
		})
		local tier = KarDedeGift.tierOf(itemId)
		if tier == "Rare" or tier == "Epic" then
			UiKit.outline(button, 4).Color = Ui.RarityColors[tier] or UiKit.C.ink
		end
		local icon = Catalog.IngredientInfo[itemId]
		local dot = Ui.make("Frame", {
			Size = UDim2.fromOffset(34, 34),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 10),
			BackgroundColor3 = colorOf(itemId),
			BackgroundTransparency = if problem then 0.5 else 0,
			Parent = button,
		})
		UiKit.corner(dot, UiKit.RADIUS.pill)
		UiKit.outline(dot, 2)
		if icon then
			Ui.label({ Size = UDim2.fromScale(1, 1), Text = icon.icon, MaxTextSize = 20, Parent = dot })
		end
		Ui.label({
			Size = UDim2.new(1, -6, 0, 36),
			Position = UDim2.fromOffset(3, 48),
			Text = if problem
				then L.t(if problem == "GiftWorn" then "karGift.worn" else "karGift.lastCopy")
				elseif isPicked then L.t("karGift.again")
				else (if icon then L.ingredient(itemId) else L.result(itemId)),
			TextWrapped = true,
			MaxTextSize = 14,
			Parent = button,
		})
		if count and count > 1 then
			local badge = UiKit.pill({
				Size = UDim2.fromOffset(34, 20),
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 4, 0, -6),
				BackgroundColor3 = Ui.RarityColors[tier or "Common"] or UiKit.C.purple,
				Parent = button,
			})
			Ui.label({ Size = UDim2.fromScale(1, 1), Text = "x" .. count, MaxTextSize = 13, Parent = badge })
		end
		button.Activated:Connect(function()
			if problem then
				Sfx.play("ui.click")
				return
			end
			Sfx.play("ui.click")
			if picked == key then
				picked = nil
				local source, value = string.match(key, "^(%a+):(.+)$")
				if source == "bag" then
					options.give("bag", tonumber(value))
				elseif source == "result" then
					options.give("result", value)
				end
			else
				picked = key
			end
			render()
		end)
	end

	render = function()
		for _, child in strip:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
		local s = state
		if not s then
			return
		end
		local left = if type(s.karGiftsLeft) == "number" then s.karGiftsLeft else 0
		leftLabel.Text = L.t("karGift.left", { used = KarDedeGift.DAILY_LIMIT - left, limit = KarDedeGift.DAILY_LIMIT })
		local order = 0
		-- A snowball first (G18j): it makes Kar Dede grow and is not one of the 15 daily gifts.
		local balls = player:GetAttribute("Snowballs")
		if type(balls) == "number" and balls > 0 then
			order += 1
			local key = "snowball:1"
			local isPicked = picked == key
			local b = UiKit.button({
				Size = UDim2.fromOffset(CARD_W, CARD_H),
				Text = "",
				BackgroundColor3 = if isPicked then UiKit.C.yellow else Color3.fromRGB(215, 235, 255),
				LayoutOrder = order,
				Parent = strip,
			})
			Ui.label({
				Size = UDim2.new(1, 0, 0, 44),
				Position = UDim2.fromOffset(0, 6),
				Text = "⛄",
				MaxTextSize = 32,
				Parent = b,
			})
			Ui.label({
				Size = UDim2.new(1, -6, 0, 36),
				Position = UDim2.fromOffset(3, 52),
				Text = if isPicked then L.t("karGift.again") else L.t("karDede.grow"),
				TextWrapped = true,
				MaxTextSize = 14,
				Parent = b,
			})
			local badge = UiKit.pill({
				Size = UDim2.fromOffset(34, 20),
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 4, 0, -6),
				BackgroundColor3 = UiKit.C.rare,
				Parent = b,
			})
			Ui.label({ Size = UDim2.fromScale(1, 1), Text = "x" .. balls, MaxTextSize = 13, Parent = badge })
			b.Activated:Connect(function()
				Sfx.play("ui.click")
				if picked == key then
					picked = nil
					options.giveSnowball()
				else
					picked = key
				end
				render()
			end)
		end
		local worn: { [string]: boolean } = {}
		for _, id in s.wearing or {} do
			worn[id] = true
		end
		-- Creatures and gear first (the fun shows), rarest first; then the bag.
		local results = {}
		for id, count in s.collection or {} do
			if KarDedeGift.tierOf(id) and type(count) == "number" and count > 0 then
				table.insert(results, id)
			end
		end
		local rank = { Epic = 1, Rare = 2, Common = 3, Gloop = 4 }
		table.sort(results, function(a, b)
			local ra, rb = rank[KarDedeGift.tierOf(a) or ""] or 9, rank[KarDedeGift.tierOf(b) or ""] or 9
			return if ra ~= rb then ra < rb else a < b
		end)
		for _, id in results do
			order += 1
			local count = s.collection[id]
			card(order, "result:" .. id, id, count, KarDedeGift.resultProblem(count, worn[id] == true))
		end
		for slot, id in s.inventory or {} do
			if KarDedeGift.tierOf(id) == "ingredient" then
				order += 1
				card(order, "bag:" .. slot, id, nil, nil)
			end
		end
		empty.Visible = order == 0
	end
	player:GetAttributeChangedSignal("Snowballs"):Connect(function()
		if gui.Enabled then
			render()
		end
	end)

	-- Open next to Kar Dede, in winter, when no other panel is up.
	task.spawn(function()
		while true do
			local model = karDede()
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local near = false
			if model and root and EventsClient.isActive(WinterLook.EVENT) then
				local offset = root.Position - model:GetPivot().Position
				near = Vector3.new(offset.X, 0, offset.Z).Magnitude <= NEAR
			end
			local show = near and not options.isPanelOpen()
			if show ~= gui.Enabled then
				gui.Enabled = show
				picked = nil
				info.Visible = false
				if show then
					render()
				end
			end
			task.wait(0.25)
		end
	end)

	------------------------------------------------------------------ named ornaments on the tree
	local ornamentParts: { [number]: Part } = {}
	local function drawOrnaments(model: Model)
		local raw = model:GetAttribute("Ornaments")
		local ok, list = pcall(function()
			return HttpService:JSONDecode(if type(raw) == "string" then raw else "[]")
		end)
		if not ok or type(list) ~= "table" then
			return
		end
		local keep: { [number]: boolean } = {}
		local base = treeBase(model)
		for _, o in list do
			if type(o) == "table" and type(o.seq) == "number" and Catalog.isResult(o.itemId) then
				keep[o.seq] = true
				if not ornamentParts[o.seq] then
					local tierName = if type(o.tier) == "string" then o.tier else "Common"
					local size = KarDedeGift.ORNAMENT_SIZE[tierName] or 1.3
					local x, y, z = KarDedeGift.ornamentSpot(o.seq, tierName)
					local p = ball(size, colorOf(o.itemId))
					p.Name = "GiftOrnament"
					p.Reflectance = if tierName == "Common" then 0.1 else 0.3
					p.Position = base + Vector3.new(x, y, z)
					local tag = Ui.make("BillboardGui", {
						Size = UDim2.fromOffset(120, 22),
						StudsOffset = Vector3.new(0, size / 2 + 0.6, 0),
						MaxDistance = 40,
						Adornee = p,
						Parent = p,
					})
					local label = Ui.label({
						Size = UDim2.fromScale(1, 1),
						Text = if type(o.name) == "string" then o.name else "",
						MaxTextSize = 14,
						Parent = tag,
					})
					UiKit.worldText(label)
					p.Parent = fxFolder()
					ornamentParts[o.seq] = p
				end
			end
		end
		for seq, p in ornamentParts do
			if not keep[seq] then
				p:Destroy()
				ornamentParts[seq] = nil
			end
		end
	end
	local function clearOrnaments()
		for seq, p in ornamentParts do
			p:Destroy()
			ornamentParts[seq] = nil
		end
	end
	EventsClient.watch(WinterLook.EVENT, function(on: boolean)
		if not on then
			clearOrnaments()
			return
		end
		local events = options.world:WaitForChild("Events", 30)
		local folder = events and events:WaitForChild(WinterLook.EVENT, 30)
		local model = folder and folder:WaitForChild("ChristmasTree", 30)
		if model and model:IsA("Model") then
			model:GetAttributeChangedSignal("Ornaments"):Connect(function()
				drawOrnaments(model)
			end)
			drawOrnaments(model)
			model.Destroying:Connect(clearOrnaments)
		end
	end)

	------------------------------------------------------------------ the show
	local function bubble(model: Model, text: string, seconds: number)
		local old = model:FindFirstChild("GiftBubble")
		if old then
			old:Destroy()
		end
		local anchor = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
		if not anchor then
			return
		end
		local gui3d = Ui.make("BillboardGui", {
			Name = "GiftBubble",
			Size = UDim2.fromOffset(220, 56),
			StudsOffsetWorldSpace = headOf(model) - anchor.Position + Vector3.new(0, 6, 0),
			MaxDistance = 50, -- not over the billboard from the spawn (map review G18h)
			AlwaysOnTop = false,
			Adornee = anchor,
			Parent = model,
		})
		local card3d = UiKit.card({ Size = UDim2.fromScale(1, 1), Parent = gui3d })
		Ui.label({
			Size = UDim2.new(1, -12, 1, -UiKit.DEPTH),
			Position = UDim2.fromOffset(6, 0),
			Text = text,
			MaxTextSize = 24,
			Parent = card3d,
		})
		UiKit.pop(card3d)
		task.delay(seconds, function()
			gui3d:Destroy()
		end)
	end

	-- Shows can overlap (two gifts in a row): every effect returns parts to the pose they had
	-- when the model was built (remembered on first use), and the same effect never runs twice
	-- at once on one model.
	local function homeCFrame(part: BasePart): CFrame
		local home = part:GetAttribute("HomeCFrame")
		if typeof(home) == "CFrame" then
			return home
		end
		part:SetAttribute("HomeCFrame", part.CFrame)
		return part.CFrame
	end
	local function claim(model: Model, effect: string, seconds: number): boolean
		local key = "Playing" .. effect
		if model:GetAttribute(key) then
			return false
		end
		model:SetAttribute(key, true)
		task.delay(seconds, function()
			model:SetAttribute(key, nil)
		end)
		return true
	end

	local function blush(model: Model)
		if not claim(model, "Blush", 2.3) then
			return
		end
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part.Name == "Cheek" then
				local was = part.Color
				part.Color = Color3.fromRGB(255, 110, 160)
				task.delay(2.2, function()
					part.Color = was
				end)
			end
		end
	end

	local function hatFly(model: Model)
		if not claim(model, "Hat", 1.7) then
			return
		end
		local hat: { BasePart } = {}
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and (part.Name == "HatTop" or part.Name == "HatBrim") then
				table.insert(hat, part)
			end
		end
		local start: { CFrame } = {}
		for i, part in hat do
			start[i] = homeCFrame(part)
		end
		task.spawn(function()
			local seconds, t = 1.6, 0
			while t < seconds do
				local a = t / seconds
				local up = math.sin(a * math.pi) * 5
				for i, part in hat do
					part.CFrame = CFrame.new(0, up, 0) * start[i] * CFrame.Angles(math.rad(a * 720), 0, 0)
				end
				t += task.wait(1 / 30)
			end
			for i, part in hat do
				part.CFrame = start[i]
			end
		end)
	end

	local function rippleLights(model: Model)
		local beams: { Beam } = {}
		for _, d in model:GetDescendants() do
			if d:IsA("Beam") and d.Enabled then
				table.insert(beams, d)
			end
		end
		task.spawn(function()
			for step = 1, if reduced then 2 else 6 do
				for i, b in beams do
					b.Enabled = (i + step) % 3 ~= 0
				end
				task.wait(0.2)
			end
			for _, b in beams do
				b.Enabled = true
			end
		end)
	end

	local function sneeze(model: Model)
		local nose = model:FindFirstChild("Nose") :: BasePart?
		local head = headOf(model)
		Sfx.play("kis.sneeze", { at = head }) -- Kar Dede's own voice (silent until recorded)
		for i = 1, if reduced then 3 else 8 do
			local angle = i * math.pi * 2 / 8
			puff(head + Vector3.new(math.cos(angle) * 4, -1, math.sin(angle) * 4), 5)
		end
		if nose and claim(model, "Sneeze", 1.9) then
			local start = homeCFrame(nose)
			local floor = (model:GetPivot().Position.Y - model:GetExtentsSize().Y / 2) + 0.3
			local fall = TweenService:Create(nose, TweenInfo.new(0.5, Enum.EasingStyle.Bounce), {
				CFrame = CFrame.new(start.Position.X, floor, start.Position.Z) * CFrame.Angles(0, 0, math.rad(90)),
			})
			fall:Play()
			task.delay(1.4, function()
				TweenService:Create(nose, TweenInfo.new(0.35, Enum.EasingStyle.Back), { CFrame = start }):Play()
			end)
		end
	end

	local function snowShower(at: Vector3)
		local count = if reduced then 8 else 24
		for i = 1, count do
			task.delay(math.random() * 0.8, function()
				local from = at + Vector3.new(math.random(-20, 20), math.random(0, 6), math.random(-20, 20))
				fly(from, from - Vector3.new(0, 30, 0), Color3.fromRGB(235, 245, 255), 0.6, 1.6, nil)
			end)
			if i % 6 == 0 then
				task.wait()
			end
		end
	end

	local function show(infoValue: any)
		if type(infoValue) ~= "table" or type(infoValue.tier) ~= "string" or type(infoValue.itemId) ~= "string" then
			return
		end
		local model = karDede()
		if not model then
			return
		end
		local tier, itemId = infoValue.tier, infoValue.itemId
		local head = headOf(model)
		local giver = Players:GetPlayerByUserId(infoValue.userId or 0)
		local giverRoot = giver and giver.Character and giver.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local from = if giverRoot then giverRoot.Position else head + Vector3.new(0, 0, 6)
		local color = colorOf(itemId)
		-- The gift flies from the giver to Kar Dede first.
		fly(from, head, color, 1.2, 0.6, function()
			if tier == "snowball" then
				puff(head - Vector3.new(0, 4, 0), 5)
			elseif tier == "ingredient" then
				bubble(model, L.t("karGift.hmm"), 2)
				Sfx.play("ui.click")
				puff(head, 4, Color3.fromRGB(255, 240, 200))
			elseif tier == "Gloop" then
				bubble(model, L.t("karGift.achoo"), 2.4)
				sneeze(model)
			elseif tier == "Common" then
				bubble(model, L.t("karGift.love"), 2.4)
				blush(model)
			elseif tier == "Rare" then
				bubble(model, L.t("karGift.dance"), 2.4)
				hatFly(model)
				local t = tree()
				if t then
					rippleLights(t)
				end
			elseif tier == "Epic" then
				bubble(model, L.t("karGift.wow"), 3)
				Sfx.play("kis.laugh", { at = head })
				local sky = Vector3.new(0, head.Y + 30, 0)
				fly(head, sky, color, 2, 1.2, function()
					Effects.mixBurst("RainbowMix", false, sky)
					Sfx.play("level.up")
					snowShower(sky)
				end)
			end
			-- Creatures then fly on to their ornament spot on the tree.
			local t = tree()
			if t and (tier == "Common" or tier == "Rare") then
				task.delay(1.2, function()
					local base = treeBase(t)
					local spot = base + Vector3.new(0, CommunityTree.TIERS[2].y, 0)
					fly(head, spot, color, 1.2, 1, nil)
				end)
			end
		end)
	end

	------------------------------------------------------------------ Kar Dede's height (G18j)
	-- HUD card under the tree card: "Kar Dede: 3/5", a bar and the next height's gift.
	local cardGui = Ui.make("ScreenGui", {
		Name = "KarDedeCard",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 2,
		Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = cardGui }))
	local H = UiLayout.HUD.eventCard
	local growCard = UiKit.card({ Size = UDim2.fromOffset(H.w, H.h), Parent = cardGui })
	local growTitle = Ui.label({
		Size = UDim2.new(1, -16, 0, 20),
		Position = UDim2.fromOffset(8, 4),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 16,
		Parent = growCard,
	})
	local growBar = UiKit.progressBar({
		Size = UDim2.new(1, -16, 0, 12),
		Position = UDim2.fromOffset(8, 27),
		Parent = growCard,
	})
	growBar.fill.BackgroundColor3 = UiKit.C.rare
	local growLine = Ui.label({
		Size = UDim2.new(1, -16, 0, 16),
		Position = UDim2.fromOffset(8, 42),
		Text = "",
		TextColor3 = UiKit.C.textDim,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 12,
		Parent = growCard,
	})
	local function layoutCard()
		local scale = math.max(UiKit.scale, 0.01)
		local w, h = cardGui.AbsoluteSize.X / scale, cardGui.AbsoluteSize.Y / scale
		if w > 0 and h > 0 then
			local r = UiLayout.hud(w, h, Progression.MAX_BAG).eventCard2
			growCard.Position = UDim2.fromOffset(r.x, r.y)
		end
	end
	cardGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutCard)
	layoutCard()
	local function giftText(step: number): string
		local g = KarDedeGrowth.GIFTS[step]
		if not g then
			return ""
		end
		local key = "karDede.gift" .. step
		return L.t(key, { coins = g.coins or 0, xp = g.xp or 0, snowflakes = g.snowflakes or 0 })
	end
	local function renderGrow()
		local folder = winterFolder()
		local step = folder and folder:GetAttribute("KarDedeStep")
		local points = folder and folder:GetAttribute("KarDedePoints")
		local goal = folder and folder:GetAttribute("KarDedeGoal")
		if type(step) ~= "number" or type(points) ~= "number" or type(goal) ~= "number" then
			return
		end
		growTitle.Text = L.t("karDede.card", { step = step })
		if step >= KarDedeGrowth.MAX_STEP then
			growBar.set(1)
			growLine.Text = L.t("karDede.giant")
		else
			growBar.set(if goal > 0 then points / goal else 0)
			growLine.Text = L.t("karDede.next", { gift = giftText(step + 1) }) .. " · " .. points .. "/" .. goal
		end
	end
	EventsClient.watch(WinterLook.EVENT, function(on: boolean)
		cardGui.Enabled = on
		if not on then
			return
		end
		local events = options.world:WaitForChild("Events", 30)
		local folder = events and events:WaitForChild(WinterLook.EVENT, 30)
		if folder then
			folder.AttributeChanged:Connect(renderGrow)
			renderGrow()
		end
	end)
	task.spawn(function()
		while true do
			growCard.Visible = not options.isPanelOpen()
			task.wait(0.25)
		end
	end)

	-- The growth show: a shiver bubble, a snow burst around him and gift boxes raining on the
	-- plaza, one landing in front of you and popping open (the gift itself came from the server).
	local function grew(infoValue: any)
		local step = if type(infoValue) == "table" then infoValue.step else nil
		if type(step) ~= "number" then
			return
		end
		task.wait(0.2) -- the bigger model arrives
		local model = karDede()
		if model then
			bubble(model, L.t("karDede.brr"), 2.5)
			local head = headOf(model)
			for i = 1, if reduced then 4 else 10 do
				local angle = i * math.pi * 2 / 10
				puff(head + Vector3.new(math.cos(angle) * 6, -3 - (i % 3) * 3, math.sin(angle) * 6), 6)
			end
		end
		-- He shivers and grows: a heavy snow stomp and three rising notes of the tonal kit (G18l).
		local voiceAt = if model then headOf(model) else nil
		Sfx.play("kis.shiver", { at = voiceAt })
		Sfx.play("kis.stomp", { at = voiceAt })
		for i, key in { "egg.crack1", "egg.crack2", "egg.crack3" } do
			task.delay(0.25 * i, Sfx.play, key)
		end
		local colors = { UiKit.C.red, UiKit.C.yellow, UiKit.C.rare, UiKit.C.pink, UiKit.C.green }
		for i = 1, if reduced then 3 else 8 do
			local at = Vector3.new(math.random(-18, 18), 40, math.random(-18, 18))
			fly(at, at - Vector3.new(0, 36, 0), colors[i % #colors + 1], 1.4, 1.2, function()
				puff(at - Vector3.new(0, 36, 0), 3, colors[i % #colors + 1])
			end)
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local front = root.Position + root.CFrame.LookVector * 4
			fly(front + Vector3.new(0, 30, 0), front - Vector3.new(0, 2, 0), UiKit.C.red, 1.8, 1.2, function()
				puff(front - Vector3.new(0, 1.5, 0), 5, UiKit.C.yellow)
				Sfx.play("kis.giftOpen")
				task.delay(0.25, Sfx.play, "discovery.reward")
			end)
		end
		if step >= KarDedeGrowth.MAX_STEP then
			-- A giant: bells and the Epic fanfare instead of firework bangs (docs/SES.md).
			Sfx.play("kis.bellShake")
			task.delay(0.4, Sfx.play, "rarity.Epic")
			local top = (if model then headOf(model) else Vector3.new(0, 30, 0)) + Vector3.new(0, 12, 0)
			task.spawn(function()
				for _ = 1, 4 do
					Effects.mixBurst(
						"RainbowMix",
						false,
						top + Vector3.new(math.random(-8, 8), math.random(0, 6), math.random(-8, 8))
					)
					task.wait(0.45)
				end
			end)
		end
	end

	return {
		grew = grew,
		setState = function(newState: any)
			state = newState
			if gui.Enabled then
				render()
			end
		end,
		show = show,
	}
end

return KarDedeGiftView
