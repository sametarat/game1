--!strict
-- Small helpers for building UI in code. Everything is laid out in "design pixels" for an
-- 800x450 screen and scaled with a UIScale, so it fits phones, tablets and desktops alike.

local UiKit = require(script.Parent.UiKit)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UiLayout = require(ReplicatedStorage.Shared.UiLayout)

local Ui = {}

Ui.BASE_WIDTH = UiLayout.BASE[1]
Ui.BASE_HEIGHT = UiLayout.BASE[2]
Ui.MIN_SCALE = UiLayout.MIN_SCALE
Ui.MAX_SCALE = UiLayout.MAX_SCALE

Ui.Font = UiKit.Font

-- The kit palette (G17a, docs/ARAYUZ.md) under the names the screens already use: light
-- panels with ink text instead of the old dark panels with white text.
Ui.Colors = {
	panel = UiKit.C.ground,
	panelLight = UiKit.C.white,
	slotEmpty = UiKit.C.track,
	text = UiKit.C.ink,
	textDim = UiKit.C.textDim,
	accent = UiKit.C.yellow,
	good = UiKit.C.green,
	bad = UiKit.C.red,
	blue = UiKit.C.purple,
	ink = UiKit.C.ink,
	white = UiKit.C.white,
	pink = UiKit.C.pink,
	purpleText = UiKit.C.purpleText,
}

-- Generic creator: Ui.make("Frame", { Size = ..., Parent = ... }).
-- Rarity colours, shared by the HUD, the billboard and the reveal.
Ui.RarityColors = {
	Common = UiKit.C.common,
	Rare = UiKit.C.rare,
	Epic = UiKit.C.epic,
} :: { [string]: Color3 }

function Ui.make(className: string, props: { [string]: any }): any
	local inst = Instance.new(className)
	local parent = props.Parent
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function Ui.corner(parent: Instance, radius: number?)
	Ui.make("UICorner", { CornerRadius = UDim.new(0, radius or 10), Parent = parent })
end

-- A coloured outline (selection, rarity). Kit buttons and cards already have their ink outline
-- and Roblox draws only one UIStroke per object, so on those this returns a stand-in: turning it
-- on paints the outline in `color`, turning it off brings the ink outline back.
function Ui.stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local own = parent:FindFirstChildOfClass("UIStroke")
	if not own then
		return Ui.make("UIStroke", {
			Color = color,
			Thickness = thickness,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = parent,
		})
	end
	local stroke = own :: UIStroke
	local inkThickness = stroke.Thickness
	local enabled = true
	local current: Color3 = color
	local function apply()
		stroke.Color = if enabled then current else UiKit.C.ink
		stroke.Thickness = if enabled then math.max(thickness, inkThickness) else inkThickness
	end
	apply()
	local proxy = setmetatable({}, {
		__index = function(_, key): any
			if key == "Enabled" then
				return enabled
			elseif key == "Color" then
				return current
			end
			return (stroke :: any)[key]
		end,
		__newindex = function(_, key, value)
			if key == "Enabled" then
				enabled = value == true
				apply()
			elseif key == "Color" then
				current = value :: Color3
				apply()
			else
				(stroke :: any)[key] = value
			end
		end,
	})
	return proxy :: any
end

function Ui.padding(parent: Instance, pixels: number)
	local p = UDim.new(0, pixels)
	Ui.make("UIPadding", { PaddingLeft = p, PaddingRight = p, PaddingTop = p, PaddingBottom = p, Parent = parent })
end

function Ui.label(props: { [string]: any }): TextLabel
	local label = Ui.make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Ui.Font,
		TextColor3 = Ui.Colors.text,
		TextScaled = true,
	})
	for key, value in props do
		if key ~= "MaxTextSize" and key ~= "Parent" then
			(label :: any)[key] = value
		end
	end
	Ui.make("UITextSizeConstraint", { MaxTextSize = props.MaxTextSize or 28, Parent = label })
	label.Parent = props.Parent
	return label
end

-- Buttons are kit buttons (outline, hard shadow, press) and at least UiLayout.MIN_TARGET design
-- px on their short side (44 px on a phone; tests/uilayout.spec checks every fixed size).
function Ui.button(props: { [string]: any }): TextButton
	return UiKit.button(props)
end

-- Ink outline + hard shadow on a panel or card frame.
function Ui.chunky(frame: GuiObject)
	UiKit.chunky(frame)
end

-- Keeps the UIScale matched to the screen size.
function Ui.bindScale(scale: UIScale)
	UiKit.bindScale(scale)
end

function Ui.rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

return Ui
