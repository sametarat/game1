--!strict
-- Applies Shared.Quality to everything in the world on this client: particle emitters (rate
-- cap, fewer on low quality), Sparkles/Fire/Smoke (off on low) and lights (dimmer, no shadows on
-- low). Watches new effects and changes of the player's graphics quality. Effects code asks
-- QualityView.rate / QualityView.burst for the numbers it sets itself.

local Quality = require(game:GetService("ReplicatedStorage").Shared.Quality)

local QualityView = {}

local low = false
local BASE_RATE = "QualityBaseRate"
local BASE_BRIGHTNESS = "QualityBaseBrightness"

local function savedLevel(): number
	local ok, level = pcall(function()
		local settings = UserSettings():GetService("UserGameSettings")
		return settings.SavedQualityLevel.Value
	end)
	return if ok and type(level) == "number" then level else 0
end

function QualityView.isLow(): boolean
	return low
end

function QualityView.rate(rate: number): number
	return Quality.rate(rate, low)
end

function QualityView.burst(count: number): number
	return Quality.burst(count, low)
end

function QualityView.light(brightness: number): number
	return Quality.lightBrightness(brightness, low)
end

-- Emitters whose rate the effects code sets on the fly are marked "QualityManaged" and skipped.
local function apply(inst: Instance)
	if inst:IsA("ParticleEmitter") then
		if inst:GetAttribute("QualityManaged") then
			return
		end
		local base = inst:GetAttribute(BASE_RATE)
		if type(base) ~= "number" then
			base = inst.Rate
			inst:SetAttribute(BASE_RATE, base)
		end
		inst.Rate = Quality.rate(base :: number, low)
	elseif inst:IsA("Sparkles") or inst:IsA("Fire") or inst:IsA("Smoke") then
		(inst :: any).Enabled = not low
	elseif inst:IsA("Light") then
		if inst:GetAttribute("QualityManaged") then
			return
		end
		local light = inst :: Light
		local base = light:GetAttribute(BASE_BRIGHTNESS)
		if type(base) ~= "number" then
			base = light.Brightness
			light:SetAttribute(BASE_BRIGHTNESS, base)
		end
		light.Brightness = Quality.lightBrightness(base :: number, low)
		if low then
			light.Shadows = false
		end
	end
end

local function applyAll()
	for _, inst in workspace:GetDescendants() do
		apply(inst)
	end
end

function QualityView.start()
	low = Quality.isLow(savedLevel())
	applyAll()
	workspace.DescendantAdded:Connect(function(inst)
		if
			inst:IsA("ParticleEmitter")
			or inst:IsA("Sparkles")
			or inst:IsA("Fire")
			or inst:IsA("Smoke")
			or inst:IsA("Light")
		then
			apply(inst)
		end
	end)
	local ok, settings = pcall(function()
		return UserSettings():GetService("UserGameSettings")
	end)
	if ok and settings then
		settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(function()
			local nowLow = Quality.isLow(savedLevel())
			if nowLow ~= low then
				low = nowLow
				applyAll()
			end
		end)
	end
end

return QualityView
