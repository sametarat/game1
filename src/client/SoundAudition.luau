--!strict
-- Sound audition panel (G16c), Studio only: required by the client entry point only when
-- RunService:IsStudio(), so live games never load it. F8 opens it. One row per studio recording
-- key (Shared.SoundCatalog.STUDIO): a play button and a "pick" button per candidate. "Print picks"
-- writes `key = id` lines to the Output for the user to paste to the planner.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local SoundCatalog = require(ReplicatedStorage.Shared.SoundCatalog)
local Ui = require(script.Parent.Ui)
local UiKit = require(script.Parent.UiKit)

local SoundAudition = {}

-- Studio tool text: not shown to players, so it is not in Shared.Strings.
local TITLE = "Ses dinleme (F8)"
local PRINT = "Seçimleri yazdır"
local PICK = "Seç"

function SoundAudition.start()
	local gui = Ui.make("ScreenGui", {
		Name = "SoundAudition",
		ResetOnSpawn = false,
		DisplayOrder = 50,
		Enabled = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = gui }))
	local panel = Ui.make("Frame", {
		Size = UDim2.fromOffset(640, 400),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Ui.Colors.panel,
		Parent = gui,
	})
	Ui.corner(panel, 22)
	Ui.chunky(panel)
	UiKit.ribbon(panel, TITLE)
	local list = Ui.make("ScrollingFrame", {
		Size = UDim2.new(1, -24, 1, -96),
		Position = UDim2.fromOffset(12, 28),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	})
	Ui.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

	local picks: { [string]: number } = {}
	local keys = {}
	for key in SoundCatalog.STUDIO do
		table.insert(keys, key)
	end
	table.sort(keys)

	local current: Sound? = nil
	local function audition(id: number, key: string)
		if current then
			current:Destroy()
		end
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. id
		sound.Volume = (SoundCatalog.Sounds[key] and SoundCatalog.Sounds[key].volume) or 0.5
		local region = SoundCatalog.region(key)
		if region then
			sound.PlaybackRegionsEnabled = true
			sound.PlaybackRegion = NumberRange.new(0, region)
		end
		sound.Parent = SoundService
		sound:Play()
		current = sound
	end

	for order, key in keys do
		local studio = SoundCatalog.STUDIO[key]
		picks[key] = studio.ids[1]
		local row = Ui.make("Frame", {
			Size = UDim2.new(1, -10, 0, 52),
			BackgroundColor3 = Ui.Colors.panelLight,
			LayoutOrder = order,
			Parent = list,
		})
		Ui.corner(row, 10)
		Ui.label({
			Size = UDim2.fromOffset(150, 52),
			Position = UDim2.fromOffset(8, 0),
			Text = key,
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxTextSize = 16,
			Parent = row,
		})
		local pickButtons: { TextButton } = {}
		local function refresh()
			for i, button in pickButtons do
				button.BackgroundColor3 = if picks[key] == studio.ids[i] then Ui.Colors.good else Ui.Colors.slotEmpty
			end
		end
		for i, id in studio.ids do
			local x = 160 + (i - 1) * 146
			local play = Ui.button({
				Size = UDim2.fromOffset(70, 48),
				Position = UDim2.fromOffset(x, 2),
				Text = "▶ " .. i,
				BackgroundColor3 = Ui.Colors.accent,
				MaxTextSize = 16,
				Parent = row,
			})
			play.Activated:Connect(function()
				audition(id, key)
			end)
			local pick = Ui.button({
				Size = UDim2.fromOffset(66, 48),
				Position = UDim2.fromOffset(x + 74, 2),
				Text = PICK,
				MaxTextSize = 16,
				Parent = row,
			})
			pick.Activated:Connect(function()
				picks[key] = id
				refresh()
			end)
			pickButtons[i] = pick
		end
		refresh()
	end

	local printButton = Ui.button({
		Size = UDim2.fromOffset(220, 48),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Text = PRINT,
		BackgroundColor3 = Ui.Colors.good,
		Parent = panel,
	})
	printButton.Activated:Connect(function()
		local lines = { "-- Ses seçimleri (planlayıcıya yapıştır):" }
		for _, key in keys do
			table.insert(lines, key .. " = " .. picks[key])
		end
		print(table.concat(lines, "\n"))
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not processed and input.KeyCode == Enum.KeyCode.F8 then
			gui.Enabled = not gui.Enabled
		end
	end)
end

return SoundAudition
