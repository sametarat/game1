--!strict
-- Loading screen (7a), in ReplicatedFirst so it shows before anything else: a bubbling cauldron,
-- "Mixing..." and a progress bar. It stays until the map is built (MixWorld "Ready") and the key
-- assets are preloaded (map with the cauldron, billboard and zone pieces, Studio models, zone
-- ambience sounds), at most 12 s; then it fades out and marks the player "LoadingDone" (the
-- first-visit tour waits for that).

local ContentProvider = game:GetService("ContentProvider")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local LoadingRules = require(script.Parent:WaitForChild("LoadingRules"))

local player = Players.LocalPlayer
local startedAt = os.clock()
-- [LoadTiming]: seconds since this script started (the earliest client code) and since the
-- client's game clock started (time()). The tour prints its first frame the same way.
player:SetAttribute(LoadingRules.START_ATTRIBUTE, startedAt)
local function mark(stage: string)
	print(string.format("[LoadTiming] %s %.2fs (game time %.2fs)", stage, os.clock() - startedAt, time()))
end

local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ResetOnSpawn = false

local back = Instance.new("Frame")
back.Size = UDim2.fromScale(1, 1)
back.BackgroundColor3 = Color3.fromRGB(58, 36, 96)
back.BorderSizePixel = 0
back.Parent = gui

-- Everything sits in a box that keeps its shape on any screen size.
local box = Instance.new("Frame")
box.AnchorPoint = Vector2.new(0.5, 0.5)
box.Position = UDim2.fromScale(0.5, 0.5)
box.Size = UDim2.fromScale(0.6, 0.6)
box.BackgroundTransparency = 1
box.Parent = back
local aspect = Instance.new("UIAspectRatioConstraint")
aspect.AspectRatio = 1.2
aspect.Parent = box

local function round(frame: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = frame
end

-- Cauldron: a dark pot, a green bubbling top and three bubbles that rise.
local pot = Instance.new("Frame")
pot.AnchorPoint = Vector2.new(0.5, 0)
pot.Position = UDim2.fromScale(0.5, 0.22)
pot.Size = UDim2.fromScale(0.42, 0.34)
pot.BackgroundColor3 = Color3.fromRGB(40, 34, 52)
pot.Parent = box
round(pot, UDim.new(0.45, 0))
local liquid = Instance.new("Frame")
liquid.AnchorPoint = Vector2.new(0.5, 0.5)
liquid.Position = UDim2.fromScale(0.5, 0.12)
liquid.Size = UDim2.fromScale(0.9, 0.24)
liquid.BackgroundColor3 = Color3.fromRGB(120, 235, 110)
liquid.Parent = pot
round(liquid, UDim.new(0.5, 0))
for k = 1, 3 do
	local bubble = Instance.new("Frame")
	bubble.AnchorPoint = Vector2.new(0.5, 0.5)
	bubble.Size = UDim2.fromScale(0.05, 0.05 * 1.2)
	bubble.Position = UDim2.fromScale(0.38 + k * 0.06, 0.24)
	bubble.BackgroundColor3 = Color3.fromRGB(170, 255, 160)
	bubble.Parent = box
	round(bubble, UDim.new(0.5, 0))
	TweenService:Create(
		bubble,
		TweenInfo.new(1.1 + k * 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, false, k * 0.3),
		{ Position = UDim2.fromScale(0.38 + k * 0.06, 0.06), BackgroundTransparency = 1 }
	):Play()
end

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.fromScale(0.5, 0.62)
label.Size = UDim2.fromScale(0.9, 0.12)
label.BackgroundTransparency = 1
label.Font = Enum.Font.FredokaOne
label.TextScaled = true
label.TextColor3 = Color3.new(1, 1, 1)
label.Text = LoadingRules.text(LocalizationService.RobloxLocaleId)
label.ZIndex = 3
-- Kit heading style (docs/ARAYUZ.md; ReplicatedFirst cannot use Client.UiKit): ink outline
-- and a hard ink shadow one step below.
local INK = Color3.fromRGB(20, 11, 51)
local size = Instance.new("UITextSizeConstraint")
size.MaxTextSize = 56
size.MinTextSize = 20
size.Parent = label
local ink = Instance.new("UIStroke")
ink.Color = INK
ink.Thickness = 4
ink.LineJoinMode = Enum.LineJoinMode.Round
ink.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
ink.Parent = label
local shadow = label:Clone()
shadow.TextColor3 = INK
shadow.ZIndex = 2
shadow.Position = label.Position + UDim2.fromOffset(0, 5)
shadow.Parent = box
label.Parent = box

local bar = Instance.new("Frame")
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.fromScale(0.5, 0.8)
bar.Size = UDim2.fromScale(0.8, 0.06)
bar.BackgroundColor3 = Color3.fromRGB(30, 20, 50)
bar.Parent = box
round(bar, UDim.new(0.5, 0))
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = Color3.fromRGB(255, 200, 40)
fill.Parent = bar
round(fill, UDim.new(0.5, 0))

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local function setProgress(stage: string, part: number)
	TweenService:Create(fill, TweenInfo.new(0.2), { Size = UDim2.fromScale(LoadingRules.progress(stage, part), 1) })
		:Play()
end

local done = false
-- Only two things are waited for: the map is built (MixWorld "Ready") and the character is
-- there with its HumanoidRootPart. Nothing else (sounds, models far away) holds the screen.
local function load()
	setProgress("map", 0)
	local world = workspace:WaitForChild("MixWorld", LoadingRules.MAX_SECONDS)
	if world and not world:GetAttribute(LoadingRules.READY_ATTRIBUTE) then
		world:GetAttributeChangedSignal(LoadingRules.READY_ATTRIBUTE):Wait()
	end
	mark("mapReady")
	setProgress("character", 0)
	local character = player.Character or player.CharacterAdded:Wait()
	character:WaitForChild("HumanoidRootPart", LoadingRules.MAX_SECONDS)
	mark("characterReady")
	setProgress("character", 1)
end
task.spawn(function()
	local ok, err = pcall(load :: any)
	if not ok then
		warn("[LoadingScreen] " .. tostring(err))
	end
	done = true
end)

-- After the screen is gone (the tour is already running): warm the cache for the map, any
-- Studio models and the zone ambience, so nothing pops in later. Never blocks anything.
local function preloadInBackground()
	local list: { any } = {}
	local world = workspace:FindFirstChild("MixWorld")
	if world then
		table.insert(list, world)
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if assets then
		table.insert(list, assets)
	end
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local catalogModule = shared and shared:FindFirstChild("SoundCatalog")
	local temporary: { Sound } = {}
	if catalogModule and catalogModule:IsA("ModuleScript") then
		local SoundCatalog = (require :: any)(catalogModule)
		for key, entry in SoundCatalog.Sounds do
			if string.match(key, "^ambience%.") and entry.ids[1] then
				local sound = Instance.new("Sound")
				sound.SoundId = entry.ids[1]
				table.insert(temporary, sound)
				table.insert(list, sound)
			end
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
	for _, sound in temporary do
		sound:Destroy()
	end
	mark("preloadDone")
end

-- The single way out (loaded, timed out, or an error above): the screen goes and the player
-- is marked LoadingDone, always, exactly once.
local closed = false
local function close()
	if closed then
		return
	end
	closed = true
	pcall(function()
		local fade = TweenInfo.new(LoadingRules.FADE_SECONDS)
		for _, d in gui:GetDescendants() do
			if d:IsA("Frame") then
				TweenService:Create(d, fade, { BackgroundTransparency = 1 }):Play()
			elseif d:IsA("TextLabel") then
				TweenService:Create(d, fade, { TextTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, fade, { Transparency = 1 }):Play()
			end
		end
		task.wait(LoadingRules.FADE_SECONDS)
	end)
	pcall(function()
		gui:Destroy()
	end)
	player:SetAttribute(LoadingRules.DONE_ATTRIBUTE, true)
	mark("screenClosed")
	task.spawn(preloadInBackground)
end
-- Safety net in case the wait loop below never ends.
task.delay(LoadingRules.MAX_SECONDS + 1, close)

while not closed and not LoadingRules.shouldClose(os.clock() - startedAt, done) do
	task.wait(0.1)
end
close()
