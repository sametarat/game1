--!strict
-- The community tree on this client (G18c, docs/arayuz/KisHUD.png): a card on the right of the
-- HUD ("Tree: Ornaments", bar, "Next: garland · 140/240 snowflakes") and a short celebration
-- when the server moves the tree to a new stage: notice, bell sound, and fireworks over the tree
-- for the star. Display only: the server (TreeService) owns the count and the stage.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CommunityTree = require(ReplicatedStorage.Shared.CommunityTree)
local Effects = require(script.Parent.Effects)
local EventsClient = require(script.Parent.EventsClient)
local L = require(script.Parent.L)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local UiKit = require(script.Parent.UiKit)
local UiLayout = require(ReplicatedStorage.Shared.UiLayout)
local Products = require(ReplicatedStorage.Shared.Products)
local Progression = require(ReplicatedStorage.Shared.Progression)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)

local TreeView = {}

local FIREWORK_EFFECT = "RainbowMix" -- confetti colours of the Rainbow Mix Effect
local FIREWORKS = 6

export type Options = {
	world: Instance,
	notice: (text: string) -> (),
	isPanelOpen: () -> boolean,
}

export type View = {
	setSnowflakes: (n: number) -> (),
}

function TreeView.start(options: Options): View
	local gui = Ui.make("ScreenGui", {
		Name = "WinterCards",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 2,
		Enabled = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = gui }))
	local H = UiLayout.HUD.eventCard
	local card = UiKit.card({ Size = UDim2.fromOffset(H.w, H.h), Parent = gui })
	local title = Ui.label({
		Size = UDim2.new(1, -16, 0, 20),
		Position = UDim2.fromOffset(8, 4),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 16,
		Parent = card,
	})
	local bar = UiKit.progressBar({
		Size = UDim2.new(1, -16, 0, 12),
		Position = UDim2.fromOffset(8, 27),
		Parent = card,
	})
	bar.fill.BackgroundColor3 = UiKit.C.green
	local line = Ui.label({
		Size = UDim2.new(1, -16, 0, 16),
		Position = UDim2.fromOffset(8, 42),
		Text = "",
		TextColor3 = UiKit.C.textDim,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxTextSize = 12,
		Parent = card,
	})

	local function layout()
		local scale = math.max(UiKit.scale, 0.01)
		local w, h = gui.AbsoluteSize.X / scale, gui.AbsoluteSize.Y / scale
		if w <= 0 or h <= 0 then
			return
		end
		local r = UiLayout.hud(w, h, Progression.MAX_BAG).eventCard1
		card.Position = UDim2.fromOffset(r.x, r.y)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	local tree: Model? = nil
	local lastStage = 0

	local function render()
		local t = tree
		if not t then
			return
		end
		local stage = t:GetAttribute("Stage")
		local count = t:GetAttribute("Count")
		local need = t:GetAttribute("Need")
		local nextStage = t:GetAttribute("Next")
		if type(stage) ~= "number" or type(count) ~= "number" or type(need) ~= "number" then
			return
		end
		local name = CommunityTree.STAGES[stage] or "bare"
		title.Text = L.t("tree.card", { stage = L.t("tree.stage." .. name) })
		if type(nextStage) == "string" and nextStage ~= "" then
			line.Text = L.t("tree.next", { next = L.t("tree.stage." .. nextStage), have = count, need = need })
			bar.set(if need > 0 then count / need else 0)
		else
			line.Text = L.t("tree.done")
			bar.set(1)
		end
	end

	local function celebrate(stage: number)
		local name = CommunityTree.STAGES[stage]
		if not name or stage < 2 then
			return
		end
		options.notice(L.t("tree.celebrate." .. name))
		Sfx.play("kis.bellShake")
		local t = tree
		if stage == #CommunityTree.STAGES and t then
			-- Fireworks over the star, one after another.
			-- Two thirds up: the star itself is above the default camera view from the plaza.
			local top = t:GetPivot().Position + Vector3.new(0, CommunityTree.HEIGHT * 0.65, 0)
			task.spawn(function()
				for i = 1, FIREWORKS do
					local spread = Vector3.new(math.random(-12, 12), math.random(-4, 10), math.random(-12, 12))
					Effects.mixBurst(FIREWORK_EFFECT, false, top + spread)
					if i == 1 then
						Sfx.play("level.up")
					end
					task.wait(0.45)
				end
			end)
		end
	end

	local function attach(model: Model)
		tree = model
		lastStage = 0
		local function changed()
			local stage = model:GetAttribute("Stage")
			if type(stage) == "number" then
				-- The first value is only shown (joining a decorated tree is no new moment).
				if lastStage > 0 and stage > lastStage then
					celebrate(stage)
				end
				lastStage = stage
			end
			render()
		end
		model.AttributeChanged:Connect(changed)
		changed()
	end

	local hidePath = function() end -- set with the reward path panel below
	EventsClient.watch(WinterLook.EVENT, function(on: boolean)
		gui.Enabled = on
		if not on then
			hidePath()
			tree = nil
			return
		end
		local events = options.world:WaitForChild("Events", 30)
		local folder = events and events:WaitForChild(WinterLook.EVENT, 30)
		local model = folder and folder:WaitForChild("ChristmasTree", 30)
		if model and model:IsA("Model") and EventsClient.isActive(WinterLook.EVENT) then
			attach(model)
		end
	end)

	-- Winter reward path (G18f): tap the card. Four free milestones and your Snowflake count.
	local snowflakes = 0
	local open = Ui.make("TextButton", {
		Name = "OpenPath",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 3,
		Parent = card,
	})
	Ui.label({
		Size = UDim2.fromOffset(70, 18),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, 5),
		Text = L.t("winterPath.open"),
		TextColor3 = UiKit.C.purpleText,
		TextXAlignment = Enum.TextXAlignment.Right,
		MaxTextSize = 12,
		Parent = card,
	})
	local panel = UiKit.card({
		Name = "WinterPath",
		Size = UDim2.fromOffset(470, 250),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	})
	UiKit.ribbon(panel, L.t("winterPath.title"), UiKit.C.rareText, UiKit.C.white)
	local close = UiKit.button({
		Size = UDim2.fromOffset(48, 48),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -10, 0, 10),
		Text = "✕",
		BackgroundColor3 = UiKit.C.white,
		ZIndex = 13,
		Parent = panel,
	})
	local countLabel = Ui.label({
		Size = UDim2.new(1, -24, 0, 24),
		Position = UDim2.fromOffset(12, 30),
		Text = "",
		MaxTextSize = 20,
		ZIndex = 11,
		Parent = panel,
	})
	local steps: { { tile: Frame, state: TextLabel } } = {}
	local TILE = 104
	for i, step in Products.WINTER_PATH do
		local tile = UiKit.card({
			Size = UDim2.fromOffset(TILE, 124),
			Position = UDim2.fromOffset(12 + (i - 1) * (TILE + 10), 62),
			BackgroundColor3 = UiKit.C.track,
			ZIndex = 11,
			Parent = panel,
		})
		Ui.label({
			Size = UDim2.new(1, -8, 0, 24),
			Position = UDim2.fromOffset(4, 4),
			Text = L.t("winterPath.step", { need = step.need }),
			MaxTextSize = 18,
			ZIndex = 12,
			Parent = tile,
		})
		Ui.label({
			Size = UDim2.new(1, -8, 0, 48),
			Position = UDim2.fromOffset(4, 30),
			Text = if step.title
				then L.t("winterPath.titleTag") .. ":\n" .. L.t("title." .. step.reward)
				else L.item(step.reward),
			MaxTextSize = 16,
			TextWrapped = true,
			ZIndex = 12,
			Parent = tile,
		})
		local state = Ui.label({
			Size = UDim2.new(1, -8, 0, 30),
			Position = UDim2.new(0, 4, 1, -36),
			Text = "",
			MaxTextSize = 16,
			ZIndex = 12,
			Parent = tile,
		})
		table.insert(steps, { tile = tile, state = state })
	end
	Ui.label({
		Size = UDim2.new(1, -24, 0, 24),
		Position = UDim2.new(0, 12, 1, -40),
		Text = L.t("winterPath.free"),
		TextColor3 = UiKit.C.textDim,
		MaxTextSize = 16,
		ZIndex = 11,
		Parent = panel,
	})
	local function renderPath()
		countLabel.Text = L.t("winterPath.count", { n = snowflakes })
		for i, step in Products.WINTER_PATH do
			local done = snowflakes >= step.need
			steps[i].tile.BackgroundColor3 = if done then UiKit.C.green else UiKit.C.track
			steps[i].state.Text = if done
				then L.t("winterPath.got")
				else string.format("%d/%d", math.min(snowflakes, step.need), step.need)
		end
	end
	renderPath()
	hidePath = function()
		panel.Visible = false
	end
	open.Activated:Connect(function()
		if options.isPanelOpen() then
			return
		end
		Sfx.play("ui.click")
		renderPath()
		panel.Visible = true
		UiKit.pop(panel)
	end)
	close.Activated:Connect(function()
		Sfx.play("ui.click")
		panel.Visible = false
	end)

	-- Panels cover the card (like the goals list); the path closes when another panel opens.
	task.spawn(function()
		while true do
			local other = options.isPanelOpen()
			card.Visible = not other and not panel.Visible
			if other then
				panel.Visible = false
			end
			task.wait(0.25)
		end
	end)

	return {
		setSnowflakes = function(n: number)
			if n ~= snowflakes then
				snowflakes = n
				renderPath()
			end
		end,
	}
end

return TreeView
