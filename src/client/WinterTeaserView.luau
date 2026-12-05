--!strict
-- The Winter Mix teaser sign and melt (Shared.WinterTeaser, Server.WinterTeaserService): writes
-- the countdown in this player's language from the server's dates and server time (never a
-- made-up timer), and plays the ice cracking and melting when the event starts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiKit = require(script.Parent.UiKit)
local L = require(script.Parent.L)
local Sfx = require(script.Parent.Sfx)
local WinterTeaser = require(ReplicatedStorage.Shared.WinterTeaser)

local WinterTeaserView = {}

local PIXELS_PER_STUD = 50

local function makeSign(sign: BasePart): (TextLabel, TextLabel, TextLabel)
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = PIXELS_PER_STUD
	surface.LightInfluence = 0
	surface.MaxDistance = 120
	surface.Parent = sign
	local function line(y: number, height: number, max: number, color: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0.04, y)
		label.Size = UDim2.fromScale(0.92, height)
		label.Font = UiKit.Font
		label.TextScaled = true
		label.TextColor3 = color
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = max
		cap.Parent = label
		label.Parent = surface
		return label
	end
	local title = line(0.05, 0.4, 120, Color3.fromRGB(60, 120, 230))
	local stroke = Instance.new("UIStroke")
	stroke.Color = UiKit.C.ink
	stroke.Thickness = 4
	stroke.Parent = title
	local date = line(0.47, 0.24, 70, UiKit.C.ink)
	local days = line(0.72, 0.24, 70, Color3.fromRGB(230, 70, 90))
	return title, date, days
end

local function melt(holder: Instance)
	local frozen = holder:FindFirstChild("Frozen")
	local ice = frozen and frozen:FindFirstChild("Ice") :: BasePart?
	if not ice then
		return
	end
	local at = ice.Position + Vector3.new(0, WinterTeaser.DOME_RADIUS * 0.6, 0)
	-- Three cracks, then the ice turns to water and sinks away.
	for _, key in { "egg.crack1", "egg.crack2", "egg.crack3" } do
		Sfx.play(key, { at = at, volume = 0.8 })
		task.wait(0.45)
	end
	Sfx.play("kis.snowPuff", { at = at, volume = 0.8 })
	local holderPart = Instance.new("Attachment")
	holderPart.Parent = ice
	local shards = Instance.new("ParticleEmitter")
	shards.Color = ColorSequence.new(Color3.fromRGB(200, 235, 255))
	shards.Size = NumberSequence.new(0.5, 0.1)
	shards.Lifetime = NumberRange.new(0.8, 1.4)
	shards.Speed = NumberRange.new(10, 18)
	shards.SpreadAngle = Vector2.new(80, 80)
	shards.Acceleration = Vector3.new(0, -30, 0)
	shards.Rate = 0
	shards:SetAttribute("QualityManaged", true)
	shards.Parent = holderPart
	shards:Emit(40)
	local info = TweenInfo.new(WinterTeaser.MELT_SECONDS - 1.5, Enum.EasingStyle.Sine)
	TweenService:Create(ice, info, {
		Transparency = 1,
		Size = ice.Size * Vector3.new(1, 0.2, 1),
		Color = Color3.fromRGB(120, 180, 255),
	}):Play()
end

function WinterTeaserView.start(world: Instance)
	task.spawn(function()
		local holder = world:WaitForChild("WinterTeaser", math.huge)
		if not holder then
			return
		end
		local sign = holder:WaitForChild("Sign", 30) :: BasePart?
		if not sign then
			return
		end
		local title, date, days = makeSign(sign)
		local function refresh()
			local now = workspace:GetServerTimeNow()
			title.Text = L.t("teaser.title")
			if holder:GetAttribute("Phase") == "open" then
				local endUtc = holder:GetAttribute("EndUtc")
				date.Text = L.t("teaser.open")
				days.Text = L.t("teaser.endsIn", {
					days = WinterTeaser.daysUntil(now, if type(endUtc) == "number" then endUtc else now),
				})
			else
				local day, month = WinterTeaser.startDate()
				local startUtc = holder:GetAttribute("StartUtc")
				local left = WinterTeaser.daysUntil(now, if type(startUtc) == "number" then startUtc else now)
				date.Text = L.t("teaser.opens", { day = day, month = L.t("month." .. month) })
				days.Text = if left <= 1 then L.t("teaser.oneDay") else L.t("teaser.daysLeft", { days = left })
			end
		end
		refresh()
		holder:GetAttributeChangedSignal("Phase"):Connect(refresh)
		holder:GetAttributeChangedSignal("Melting"):Connect(function()
			task.spawn(melt, holder)
		end)
		while holder.Parent do
			task.wait(30)
			refresh()
		end
	end)
end

return WinterTeaserView
