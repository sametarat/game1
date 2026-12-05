--!strict
-- The UI design kit's building blocks (G17a, docs/ARAYUZ.md "chunky candy"): ink outline, hard
-- "pressable" shadow, press animation, pills, progress bars, icon boxes, title ribbons and the
-- panel pop. Client.Ui uses these for every button and panel, so all screens share one look.
-- Colours, sizes and the screen scale come from Shared.UiLayout (tested with Lune).
--
-- The hard shadow: in Roblox a child always draws over its parent, so a shadow frame behind a
-- button would need a sibling (and break list layouts). Instead the button's own bottom DEPTH px
-- are drawn in ink with a UIGradient; with the ink outline this looks exactly like the kit's
-- offset shadow, and a press hides the strip while the face moves down onto it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UiLayout = require(ReplicatedStorage.Shared.UiLayout)

local UiKit = {}

UiKit.Font = Enum.Font.FredokaOne

local function hex(name: string): Color3
	local r, g, b = UiLayout.rgb(UiLayout.Palette[name])
	return Color3.fromRGB(r, g, b)
end

UiKit.C = {} :: { [string]: Color3 }
for name in UiLayout.Palette do
	UiKit.C[name] = hex(name)
end

UiKit.STROKE = 3 -- ink outline, design px (kit 3-6 at 1280 wide)
UiKit.DEPTH = 4 -- hard shadow, design px
UiKit.PRESS_SECONDS = 0.08
UiKit.RADIUS = { panel = 22, card = 12, button = 14, pill = 999 }

-- The screen scale (Shared.UiLayout.scale) of the last bound UIScale.
UiKit.scale = 1

local function make(className: string, props: { [string]: any }): any
	local inst = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end
UiKit.make = make

function UiKit.corner(parent: Instance, radius: number?)
	local r = radius or UiKit.RADIUS.card
	make("UICorner", {
		CornerRadius = if r >= UiKit.RADIUS.pill then UDim.new(0.5, 0) else UDim.new(0, r),
		Parent = parent,
	})
end

function UiKit.outline(parent: Instance, thickness: number?): UIStroke
	return make("UIStroke", {
		Color = UiKit.C.ink,
		Thickness = thickness or UiKit.STROKE,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
end

-- Text over the 3D world: white with an ink outline (readable on sky, grass and night).
function UiKit.worldText(label: TextLabel, thickness: number?)
	label.TextColor3 = UiKit.C.white
	make("UIStroke", {
		Color = UiKit.C.ink,
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Parent = label,
	})
end

-- Kit heading over the world or a dark screen (docs/ARAYUZ.md: Fredoka, white, ink outline and
-- a hard ink shadow below). Returns the label and its shadow (a copy one DEPTH lower, drawn
-- behind); keep their Text and TextTransparency together with UiKit.setTitle / fade.
function UiKit.title(props: { [string]: any }): (TextLabel, TextLabel)
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = UiKit.Font,
		TextColor3 = UiKit.C.white,
		TextScaled = true,
		ZIndex = 3,
	})
	local maxSize = props.MaxTextSize or 48
	for key, value in props do
		if key ~= "MaxTextSize" and key ~= "Parent" then
			(label :: any)[key] = value
		end
	end
	make("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 20, Parent = label })
	make("UIStroke", {
		Name = "Ink",
		Color = UiKit.C.ink,
		Thickness = 4,
		LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Parent = label,
	})
	local shadow = label:Clone()
	shadow.Name = "TitleShadow"
	shadow.TextColor3 = UiKit.C.ink
	shadow.ZIndex = label.ZIndex - 1
	shadow.Position = label.Position + UDim2.fromOffset(0, UiKit.DEPTH + 1)
	shadow.Parent = props.Parent
	label.Parent = props.Parent
	return label, shadow
end

-- Sets a title's text on the label and its shadow.
function UiKit.setTitle(label: TextLabel, shadow: TextLabel, text: string)
	label.Text = text
	shadow.Text = text
end

-- Height of an object in design px (for the shadow strip's share of it).
local function designHeight(obj: GuiObject): number
	if obj.Size.Y.Scale == 0 and obj.Size.Y.Offset > 0 then
		return obj.Size.Y.Offset
	end
	return obj.AbsoluteSize.Y / math.max(UiKit.scale, 0.01)
end

-- Ink outline + hard shadow strip on any frame or button. Returns the gradient (nil when the
-- object already has its own gradient, e.g. a rarity card: then only the outline is added).
function UiKit.chunky(obj: GuiObject, depth: number?): UIGradient?
	UiKit.outline(obj)
	if obj:FindFirstChildOfClass("UIGradient") then
		return nil
	end
	local d = depth or UiKit.DEPTH
	local gradient = make("UIGradient", { Name = "KitShadow", Rotation = 90, Parent = obj })
	gradient:SetAttribute("Depth", d)
	local function update()
		local h = designHeight(obj)
		local t = math.clamp(1 - d / math.max(h, d + 1), 0.05, 0.98)
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(t - 0.001, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(t, UiKit.C.ink),
			ColorSequenceKeypoint.new(1, UiKit.C.ink),
		})
	end
	obj:GetPropertyChangedSignal("Size"):Connect(update)
	obj:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	update()
	-- Text sits on the face, above the strip.
	local padding = obj:FindFirstChildOfClass("UIPadding")
	if padding then
		padding.PaddingBottom = UDim.new(0, padding.PaddingBottom.Offset + d)
	end
	return gradient
end

local function inLayout(obj: GuiObject): boolean
	local parent = obj.Parent
	return parent ~= nil and parent:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil
end

-- Press animation: the face goes down DEPTH px onto its shadow (0.08 s) and comes back.
function UiKit.pressable(button: GuiButton)
	local gradient = button:FindFirstChild("KitShadow") :: UIGradient?
	if not gradient then
		return
	end
	local g = gradient :: UIGradient
	local d = g:GetAttribute("Depth") :: number
	local down = false
	local moved = false
	local info = TweenInfo.new(UiKit.PRESS_SECONDS, Enum.EasingStyle.Quad)
	local function set(pressed: boolean)
		if pressed == down then
			return
		end
		down = pressed
		local share = d / math.max(designHeight(button), d + 1)
		TweenService:Create(g, info, { Offset = Vector2.new(0, if pressed then share else 0) }):Play()
		-- Outside list layouts the face really moves (bottom edge stays where it was).
		if pressed then
			moved = not inLayout(button)
		end
		if moved then
			local sign = if pressed then 1 else -1
			button.Position += UDim2.fromOffset(0, sign * d)
			button.Size -= UDim2.fromOffset(0, sign * d)
			if not pressed then
				moved = false
			end
		end
	end
	button.InputBegan:Connect(function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			set(true)
		end
	end)
	button.InputEnded:Connect(function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			set(false)
		end
	end)
	button.MouseLeave:Connect(function()
		set(false)
	end)
	button:GetPropertyChangedSignal("Visible"):Connect(function()
		if not button.Visible then
			set(false)
		end
	end)
end

-- A kit button: colour, ink outline, shadow and the press. Text in ink by default.
function UiKit.button(props: { [string]: any }): TextButton
	local button = make("TextButton", {
		BackgroundColor3 = UiKit.C.purple,
		Font = UiKit.Font,
		TextColor3 = UiKit.C.ink,
		TextScaled = true,
		AutoButtonColor = false,
	})
	for key, value in props do
		if key ~= "MaxTextSize" and key ~= "Parent" and key ~= "Radius" and key ~= "Depth" then
			(button :: any)[key] = value
		end
	end
	UiKit.corner(button, props.Radius or UiKit.RADIUS.button)
	make("UITextSizeConstraint", { MaxTextSize = props.MaxTextSize or 24, Parent = button })
	local p = UDim.new(0, 4)
	make("UIPadding", { PaddingLeft = p, PaddingRight = p, PaddingTop = p, PaddingBottom = p, Parent = button })
	UiKit.chunky(button, props.Depth)
	UiKit.pressable(button)
	button.Parent = props.Parent
	return button
end

-- A white card with outline and shadow (goal rows, result card, panels).
function UiKit.card(props: { [string]: any }): Frame
	local frame = make("Frame", { BackgroundColor3 = UiKit.C.white, BorderSizePixel = 0 })
	for key, value in props do
		if key ~= "Parent" and key ~= "Radius" and key ~= "Depth" then
			(frame :: any)[key] = value
		end
	end
	UiKit.corner(frame, props.Radius or UiKit.RADIUS.card)
	UiKit.chunky(frame, props.Depth)
	frame.Parent = props.Parent
	return frame
end

-- A round-ended pill (coins, level, tags).
function UiKit.pill(props: { [string]: any }): Frame
	props.Radius = UiKit.RADIUS.pill
	return UiKit.card(props)
end

export type Bar = { frame: Frame, fill: Frame, set: (fraction: number) -> () }

-- Progress bar: lilac track, green fill, thin ink outline.
function UiKit.progressBar(props: { [string]: any }): Bar
	local frame = make("Frame", {
		BackgroundColor3 = UiKit.C.track,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	})
	for key, value in props do
		if key ~= "Parent" then
			(frame :: any)[key] = value
		end
	end
	UiKit.corner(frame, UiKit.RADIUS.pill)
	UiKit.outline(frame, 2)
	local fill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = UiKit.C.green,
		BorderSizePixel = 0,
		ZIndex = frame.ZIndex,
		Parent = frame,
	})
	UiKit.corner(fill, UiKit.RADIUS.pill)
	frame.Parent = props.Parent
	return {
		frame = frame,
		fill = fill,
		set = function(fraction: number)
			fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
		end,
	}
end

-- Rounded square with a tinted ground and an icon glyph (goal icons, menu icons).
function UiKit.iconBox(props: { [string]: any }): TextLabel
	local box = make("TextLabel", {
		BackgroundColor3 = UiKit.C.ground,
		Font = UiKit.Font,
		TextColor3 = UiKit.C.ink,
		TextScaled = true,
		Text = "",
	})
	for key, value in props do
		if key ~= "Parent" then
			(box :: any)[key] = value
		end
	end
	UiKit.corner(box, 8)
	UiKit.outline(box, 2)
	local p = UDim.new(0, 4)
	make("UIPadding", { PaddingLeft = p, PaddingRight = p, PaddingTop = p, PaddingBottom = p, Parent = box })
	box.Parent = props.Parent
	return box
end

-- Title ribbon sitting on a panel's top edge ("MIX COMPUTER", "NEW DISCOVERY!").
function UiKit.ribbon(parent: GuiObject, text: string, color: Color3?, textColor: Color3?): TextLabel
	local label = make("TextLabel", {
		Name = "Ribbon",
		Size = UDim2.fromOffset(240, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 0),
		BackgroundColor3 = color or UiKit.C.purpleText,
		Font = UiKit.Font,
		TextColor3 = textColor or UiKit.C.white,
		TextSize = 26,
		Text = text,
		ZIndex = parent.ZIndex + 2,
		Parent = parent,
	})
	UiKit.corner(label, 12)
	local p = UDim.new(0, 16)
	make("UIPadding", { PaddingLeft = p, PaddingRight = p, Parent = label })
	UiKit.chunky(label)
	return label
end

-- Panel pop: scale 0.9 -> 1 in 0.18 s with Back easing (docs/ARAYUZ.md "Hareket").
function UiKit.pop(frame: GuiObject)
	local scale = frame:FindFirstChild("KitPop") :: UIScale?
	if not scale then
		scale = make("UIScale", { Name = "KitPop", Parent = frame })
	end
	local s = scale :: UIScale
	s.Scale = 0.9
	TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Opens a panel with the pop whenever it becomes visible.
function UiKit.popOnShow(frame: GuiObject)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			UiKit.pop(frame)
		end
	end)
end

-- Toast: slides in from above to `position`, stays, slides back up (docs/ARAYUZ.md).
function UiKit.slideIn(obj: GuiObject, position: UDim2)
	obj.Position = position - UDim2.fromOffset(0, 30)
	TweenService
		:Create(obj, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = position })
		:Play()
end

-- Keeps a UIScale matched to the screen (touch screens keep 44 px tap targets).
function UiKit.bindScale(scale: UIScale)
	local camera = workspace.CurrentCamera
	local function update()
		local size = camera.ViewportSize
		scale.Scale = UiLayout.scale(size.X, size.Y, UserInputService.TouchEnabled)
		UiKit.scale = scale.Scale
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
end

-- The canvas in design px (what one bound gui holds), for placing HUD parts with UiLayout.hud.
function UiKit.canvas(): (number, number, number)
	local size = workspace.CurrentCamera.ViewportSize
	return UiLayout.canvas(size.X, size.Y, UserInputService.TouchEnabled)
end

return UiKit
