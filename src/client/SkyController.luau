--!strict
-- Zone skies on this client only (G10i): Atmosphere, ColorCorrection, Clouds and ClockTime glide
-- (~1.5 s) towards the blend of the themes around the player (Shared.ZoneSky). Near a border the
-- two themes mix by distance; small changes are ignored so it never flickers. The cinematic
-- camera always uses the plaza theme.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ZoneSky = require(ReplicatedStorage.Shared.ZoneSky)

local SkyController = {}

local TWEEN = TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local function rgb(c: { number }): Color3
	return Color3.fromRGB(math.floor(c[1] + 0.5), math.floor(c[2] + 0.5), math.floor(c[3] + 0.5))
end

local function apply(theme: ZoneSky.Theme, clouds: Clouds?)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		TweenService:Create(atmosphere, TWEEN, {
			Color = rgb(theme.atmosphereColor),
			Decay = rgb(theme.atmosphereDecay),
			Density = theme.density,
			Haze = theme.haze,
		}):Play()
	end
	local cc = Lighting:FindFirstChild("ColorCorrection") :: ColorCorrectionEffect?
	if cc then
		TweenService:Create(cc, TWEEN, { TintColor = rgb(theme.tint), Saturation = theme.saturation }):Play()
	end
	if clouds then
		TweenService:Create(clouds, TWEEN, { Cover = theme.cloudCover, Color = rgb(theme.cloudColor) }):Play()
	end
	TweenService:Create(Lighting, TWEEN, { ClockTime = theme.clockTime }):Play()
end

-- `isCinematic` tells whether the cinematic camera is running (then the plaza theme is used).
-- `onWeights` gets the blend weights too (zone ambience sounds crossfade with the sky).
-- `isWinter` (G18b) swaps the plaza theme for the winter evening while Winter Mix is on.
function SkyController.start(
	isCinematic: () -> boolean,
	onWeights: ((weights: { [string]: number }) -> ())?,
	isWinter: (() -> boolean)?
)
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	local clouds: Clouds? = nil
	if terrain then
		local found = terrain:FindFirstChildOfClass("Clouds")
		if not found then
			local made = Instance.new("Clouds")
			made.Density = 0.6
			made.Parent = terrain
			found = made
		end
		clouds = found
	end
	local applied: { [string]: number }? = nil
	local appliedWinter = false
	task.spawn(function()
		while true do
			local weights: { [string]: number }
			local character = Players.LocalPlayer.Character
			local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if isCinematic() or not rootPart then
				weights = { [ZoneSky.PLAZA] = 1 }
			else
				weights = ZoneSky.weightsAt(rootPart.Position.X, rootPart.Position.Z)
			end
			local winter = isWinter ~= nil and isWinter()
			if ZoneSky.changed(applied, weights) or winter ~= appliedWinter then
				applied = weights
				appliedWinter = winter
				apply(ZoneSky.blend(ZoneSky.withWinter(weights, winter)), clouds)
				if onWeights then
					onWeights(weights)
				end
			end
			task.wait(0.25)
		end
	end)
end

return SkyController
