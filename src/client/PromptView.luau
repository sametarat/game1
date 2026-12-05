--!strict
-- In-world prompts in the design kit's style (G17a, docs/ARAYUZ.md "Dünya içi istemler"): a white
-- card with an ink outline, a dark key box ("E", the gamepad button, or a hand on touch screens)
-- and the action name. Every prompt of this game is made with Style = Custom (PromptView.style)
-- and drawn here when Roblox shows it; on touch screens the whole card is the button (>= 48 px).

local ProximityPromptService = game:GetService("ProximityPromptService")
local Players = game:GetService("Players")

local UiKit = require(script.Parent.UiKit)

local PromptView = {}

local CARD_HEIGHT = 52 -- px on screen: a comfortable tap target
local KEY_SIZE = 38

-- Prompts made by this game use the custom look.
function PromptView.style(prompt: ProximityPrompt)
	prompt.Style = Enum.ProximityPromptStyle.Custom
end

local function keyText(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): string
	if inputType == Enum.ProximityPromptInputType.Touch then
		return "👆"
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		local name = prompt.GamepadKeyCode.Name
		return (string.gsub(name, "^Button", ""))
	end
	local key = prompt.KeyboardKeyCode
	return key.Name
end

local function build(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType, parent: Instance): BillboardGui
	local text = prompt.ActionText .. (if prompt.ObjectText ~= "" then " " .. prompt.ObjectText else "")
	local width = math.clamp(70 + utf8.len(text) :: number * 10, 130, 320)
	local gui = UiKit.make("BillboardGui", {
		Name = "KitPrompt",
		Adornee = prompt.Parent,
		Size = UDim2.fromOffset(width, CARD_HEIGHT + UiKit.DEPTH),
		StudsOffset = Vector3.new(0, 2.5, 0),
		AlwaysOnTop = true,
		ResetOnSpawn = false,
		Active = true, -- the card takes taps
		Parent = parent,
	})
	local card = UiKit.make("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = UiKit.C.white,
		AutoButtonColor = false,
		Text = "",
		Parent = gui,
	})
	UiKit.corner(card, 12)
	UiKit.chunky(card)
	local key = UiKit.make("TextLabel", {
		Size = UDim2.fromOffset(KEY_SIZE, KEY_SIZE),
		Position = UDim2.fromOffset(6, (CARD_HEIGHT - KEY_SIZE) / 2),
		BackgroundColor3 = UiKit.C.ink,
		TextColor3 = UiKit.C.white,
		Font = UiKit.Font,
		TextScaled = true,
		Text = keyText(prompt, inputType),
		Parent = card,
	})
	UiKit.corner(key, 9)
	UiKit.make("UIPadding", {
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 4),
		Parent = key,
	})
	UiKit.make("TextLabel", {
		Size = UDim2.new(1, -(KEY_SIZE + 20), 0, CARD_HEIGHT - 14),
		Position = UDim2.fromOffset(KEY_SIZE + 14, 7),
		BackgroundTransparency = 1,
		TextColor3 = UiKit.C.ink,
		Font = UiKit.Font,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		Parent = card,
	})
	-- Touch and mouse: tapping the card triggers the prompt (the key still works).
	card.Activated:Connect(function()
		prompt:InputHoldBegin()
		prompt:InputHoldEnd()
	end)
	return gui
end

function PromptView.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	ProximityPromptService.PromptShown:Connect(
		function(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
			if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
				return
			end
			local holder = UiKit.make("Folder", { Name = "KitPrompt" })
			holder.Parent = playerGui
			local gui = build(prompt, inputType, holder)
			-- Texts can change while shown (an ingredient spawn refills).
			local function refresh()
				gui:Destroy()
				gui = build(prompt, inputType, holder)
			end
			local changed = prompt.Changed:Connect(function(property: string)
				if property == "ActionText" or property == "ObjectText" then
					refresh()
				end
			end)
			prompt.PromptHidden:Once(function()
				changed:Disconnect()
				holder:Destroy()
			end)
		end
	)
end

return PromptView
