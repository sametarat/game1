--!strict
-- Mystery Egg hunt on this client (G10k). Every egg shows whose it is; on your own egg you get
-- the hints (a light pillar, hot-cold pings and haptics, an arrow at the screen edge, and after a
-- minute a stronger glow and a trail on the ground to it) and a "Break!" prompt. Each hit cracks
-- and shakes it; the server decides when it breaks and what is inside.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local PromptView = require(script.Parent.PromptView)
local L = require(script.Parent.L)
local Sfx = require(script.Parent.Sfx)
local EggHint = require(ReplicatedStorage.Shared.EggHint)
local Ui = require(script.Parent.Ui)

local EggHunt = {}

local HINT_AFTER_SECONDS = Config.EGG_HINT_AFTER_SECONDS
local player = Players.LocalPlayer

local function makeLabel(egg: BasePart, mine: boolean)
	local gui = Instance.new("BillboardGui")
	gui.Name = "EggLabel"
	gui.Size = UDim2.fromScale(12, 1.6)
	gui.StudsOffset = Vector3.new(0, 3.6, 0)
	gui.MaxDistance = if mine then 400 else 60
	gui.LightInfluence = 0
	gui.AlwaysOnTop = mine
	gui.Parent = egg
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Ui.Font
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	local rarity = tostring(egg:GetAttribute("Rarity"))
	label.Text = if mine
		then L.t("egg.mine")
		else L.t(
			"egg.other",
			{ player = tostring(egg:GetAttribute("OwnerName")), rarity = L.t("rarity." .. rarity) }
		)
	label.Parent = gui
end

-- Hints and the Break prompt for the player's own egg. Returns a cleanup function.
local function hunt(egg: BasePart, arrowGui: ScreenGui, onBreak: () -> (), isQuiet: () -> boolean): () -> ()
	local started = os.clock()
	local ping = EggHint.new(started)
	local alive = true
	local color = egg.Color

	-- Tall soft light pillar, seen from far away (no Neon, transparent).
	local pillar = Instance.new("Part")
	pillar.Name = "EggPillar"
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(90, 2, 2)
	pillar.CFrame = CFrame.new(egg.Position + Vector3.new(0, 45, 0)) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Color = color
	pillar.Material = Enum.Material.SmoothPlastic
	pillar.Transparency = 0.65
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.CanTouch = false
	pillar.CastShadow = false
	pillar.Parent = workspace

	local prompt = Instance.new("ProximityPrompt")
	PromptView.style(prompt) -- kit look (Client.PromptView)
	prompt.ActionText = L.t("prompt.break")
	prompt.ObjectText = L.t("egg.mine")
	prompt.MaxActivationDistance = Config.INTERACT_RANGE
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Parent = egg
	prompt.Triggered:Connect(onBreak)

	-- Arrow at the screen edge while the egg is off screen.
	local arrow = Ui.label({
		Size = UDim2.fromOffset(56, 56),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Text = "➤",
		TextColor3 = color,
		MaxTextSize = 52,
		Visible = false,
		Parent = arrowGui,
	})
	Ui.make("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Parent = arrow })

	-- Trail on the ground after a minute (a beam from the player to the egg).
	local eggAttachment = Instance.new("Attachment")
	eggAttachment.Parent = egg
	local beam: Beam? = nil

	local renderConn = RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local screen, onScreen = camera:WorldToViewportPoint(egg.Position)
		if onScreen and screen.Z > 0 then
			arrow.Visible = false
		else
			local size = camera.ViewportSize
			local centre = size / 2
			local direction = Vector2.new(screen.X, screen.Y) - centre
			if screen.Z < 0 then
				direction = -direction
			end
			if direction.Magnitude < 1 then
				direction = Vector2.new(0, -1)
			end
			direction = direction.Unit
			local edge = centre + direction * (math.min(size.X, size.Y) / 2 - 50)
			arrow.Position = UDim2.fromOffset(edge.X, edge.Y)
			arrow.Rotation = math.deg(math.atan2(direction.Y, direction.X))
			arrow.Visible = true
		end
	end)

	-- Hot-cold pings (Shared.EggHint): only near the egg, faster and louder the closer you are,
	-- quiet behind menus and after a while; a little buzz when very close.
	task.spawn(function()
		local strong = false
		while alive do
			local character = player.Character
			local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local distance = if rootPart then (rootPart.Position - egg.Position).Magnitude else 200
			local play, volume, gap = EggHint.step(ping, distance, os.clock(), isQuiet())
			if play then
				Sfx.play("egg.hint", { volume = volume })
				if distance < 15 then
					Sfx.haptic(0.2, 0.08)
				end
			end
			if not strong and os.clock() - started > HINT_AFTER_SECONDS then
				strong = true
				pillar.Size = Vector3.new(90, 4, 4)
				pillar.Transparency = 0.45
			end
			-- The trail is tied to the current body (made again after a respawn).
			local trailFrom = beam and beam.Attachment0
			if strong and rootPart and (not trailFrom or not trailFrom:IsDescendantOf(rootPart)) then
				if beam then
					beam:Destroy()
					beam = nil
				end
				if trailFrom then
					trailFrom:Destroy()
				end
				do
					local from = Instance.new("Attachment")
					from.Name = "EggTrail"
					from.Position = Vector3.new(0, -2.5, 0)
					from.Parent = rootPart
					local made = Instance.new("Beam")
					made.Attachment0 = from
					made.Attachment1 = eggAttachment
					made.Color = ColorSequence.new(color)
					made.LightEmission = 0.3
					made.Width0 = 1
					made.Width1 = 1
					made.FaceCamera = true
					made.Transparency = NumberSequence.new(0.3)
					made.Parent = egg
					beam = made
				end
			end
			task.wait(gap)
		end
	end)

	return function()
		alive = false
		renderConn:Disconnect()
		pillar:Destroy()
		arrow:Destroy()
		if beam then
			local a0 = beam.Attachment0
			beam:Destroy()
			if a0 then
				a0:Destroy()
			end
		end
	end
end

local CRACK_KEYS = { "egg.crack1", "egg.crack2", "egg.crack3" }

-- Cracks grow and the egg shakes with every hit (seen by everyone).
local function onHit(egg: BasePart)
	local hits = egg:GetAttribute("Hits") :: number? or 0
	if hits <= 0 then
		return
	end
	local mine = egg:GetAttribute("OwnerId") == player.UserId
	-- Three hits, three rising notes (egg.crack1-3, tonal kit).
	-- At the egg's position, not on the egg: the egg is destroyed on the last hit.
	Sfx.play(CRACK_KEYS[math.clamp(hits, 1, 3)], { at = egg.Position, volume = if mine then 1 else 0.5 })
	for i = 1, hits do
		local crack = egg:FindFirstChild("Crack" .. i)
		if not crack then
			local made = Instance.new("Part")
			made.Name = "Crack" .. i
			made.Size = Vector3.new(0.12, 1 + i * 0.5, 0.12)
			made.Color = Color3.fromRGB(30, 25, 35)
			made.Anchored = true
			made.CanCollide = false
			made.CanQuery = false
			made.CanTouch = false
			made.CFrame = egg.CFrame
				* CFrame.Angles(0, math.rad(i * 110), 0)
				* CFrame.new(0, 0.2, -egg.Size.Z / 2 + 0.05)
				* CFrame.Angles(0, 0, math.rad(25 * (if i % 2 == 0 then 1 else -1)))
			made.Parent = egg
		end
	end
	local base = egg.CFrame
	local shake = TweenService:Create(
		egg,
		TweenInfo.new(0.06, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, 3, true),
		{ CFrame = base * CFrame.Angles(0, 0, math.rad(8)) }
	)
	shake:Play()
	shake.Completed:Once(function()
		egg.CFrame = base
	end)
	if mine then
		Sfx.haptic(0.4, 0.1)
	end
end

-- `isQuiet`: a menu or panel is open (the hint ping waits).
function EggHunt.start(world: Instance, onBreak: () -> (), isQuiet: (() -> boolean)?)
	local quiet = isQuiet or function()
		return false
	end
	local arrowGui = Instance.new("ScreenGui")
	arrowGui.Name = "EggArrow"
	arrowGui.ResetOnSpawn = false
	arrowGui.IgnoreGuiInset = true
	arrowGui.Parent = player:WaitForChild("PlayerGui")

	local function watch(egg: Instance)
		if not egg:IsA("BasePart") then
			return
		end
		local mine = egg:GetAttribute("OwnerId") == player.UserId
		makeLabel(egg, mine)
		local cleanup = if mine then hunt(egg, arrowGui, onBreak, quiet) else nil
		egg:GetAttributeChangedSignal("Hits"):Connect(function()
			onHit(egg)
		end)
		egg.AncestryChanged:Connect(function()
			if not egg:IsDescendantOf(workspace) and cleanup then
				cleanup()
				cleanup = nil
			end
		end)
	end

	task.spawn(function()
		local folder = world:WaitForChild("MysteryEggs", math.huge)
		if not folder then
			return
		end
		for _, egg in folder:GetChildren() do
			watch(egg)
		end
		folder.ChildAdded:Connect(watch)
	end)
end

return EggHunt
