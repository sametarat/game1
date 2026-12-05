--!strict
-- Small helpers for building UI in code. Everything is laid out in "design pixels" for an
-- 800x450 screen and scaled with a UIScale, so it fits phones, tablets and desktops alike.

local Ui = {}

Ui.BASE_WIDTH = 800
Ui.BASE_HEIGHT = 450
Ui.MIN_SCALE = 0.7
Ui.MAX_SCALE = 1.6

Ui.Font = Enum.Font.FredokaOne

Ui.Colors = {
	panel = Color3.fromRGB(34, 32, 52),
	panelLight = Color3.fromRGB(56, 52, 84),
	slotEmpty = Color3.fromRGB(70, 68, 90),
	text = Color3.fromRGB(255, 255, 255),
	textDim = Color3.fromRGB(180, 178, 200),
	accent = Color3.fromRGB(255, 205, 60),
	good = Color3.fromRGB(90, 200, 110),
	bad = Color3.fromRGB(230, 80, 80),
	blue = Color3.fromRGB(80, 150, 240),
}

-- Generic creator: Ui.make("Frame", { Size = ..., Parent = ... }).
-- Rarity colours, shared by the HUD, the billboard and the reveal.
Ui.RarityColors = {
	Common = Color3.fromRGB(170, 170, 180),
	Rare = Color3.fromRGB(70, 150, 255),
	Epic = Color3.fromRGB(180, 90, 255),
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

function Ui.stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	return Ui.make("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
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

-- Buttons are at least 40 design pixels tall so they stay comfortable to tap on phones.
function Ui.button(props: { [string]: any }): TextButton
	local button = Ui.make("TextButton", {
		BackgroundColor3 = Ui.Colors.blue,
		Font = Ui.Font,
		TextColor3 = Ui.Colors.text,
		TextScaled = true,
		AutoButtonColor = true,
	})
	for key, value in props do
		if key ~= "MaxTextSize" and key ~= "Parent" then
			(button :: any)[key] = value
		end
	end
	Ui.corner(button, 10)
	Ui.make("UITextSizeConstraint", { MaxTextSize = props.MaxTextSize or 24, Parent = button })
	Ui.padding(button, 4)
	button.Parent = props.Parent
	return button
end

-- Keeps the UIScale matched to the screen size.
function Ui.bindScale(scale: UIScale)
	local camera = workspace.CurrentCamera
	local function update()
		local size = camera.ViewportSize
		local s = math.min(size.X / Ui.BASE_WIDTH, size.Y / Ui.BASE_HEIGHT)
		scale.Scale = math.clamp(s, Ui.MIN_SCALE, Ui.MAX_SCALE)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
end

function Ui.rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

return Ui
