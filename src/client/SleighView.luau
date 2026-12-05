--!strict
-- Reindeer, the flying sleigh and Kar Dede's jingle (G18k, Winter Mix). The server builds and
-- flies everything (Server.SleighService); here the reindeer come alive (head nods, ear wiggles,
-- little hops, they turn to look at you and jump for joy when tapped: local CFrame tweens, no
-- physics), the Sleigh Stop sign tells when the next sleigh leaves, and the "Get on" prompt and
-- "Get off" button talk to the server. Phones hide the sleigh's small parts far away.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local EventsClient = require(script.Parent.EventsClient)
local L = require(script.Parent.L)
local Progression = require(ReplicatedStorage.Shared.Progression)
local PromptView = require(script.Parent.PromptView)
local Sfx = require(script.Parent.Sfx)
local Sleigh = require(ReplicatedStorage.Shared.Sleigh)
local Ui = require(script.Parent.Ui)
local UiKit = require(script.Parent.UiKit)
local UiLayout = require(ReplicatedStorage.Shared.UiLayout)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)

local SleighView = {}

export type Options = {
	world: Instance,
	board: () -> (),
	leave: () -> (),
	isBusy: () -> boolean, -- your own mix show is on: the jingle waits
}

local LOOK_RANGE = 18 -- reindeer turn to a player this close
local AWAKE_RANGE = 80 -- and only animate while you are this close
local JINGLE_ROLLOFF = { 15, 90 }

local reduced = false
function SleighView.setReduceEffects(on: boolean)
	reduced = on
end

local function tween(target: Instance, info: TweenInfo, goal: { [string]: any })
	TweenService:Create(target, info, goal):Play()
end

local function myRoot(): BasePart?
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

------------------------------------------------------------------ reindeer
local function animateReindeer(m: Model)
	local body = m.PrimaryPart
	local head = m:FindFirstChild("Head")
	if not body or not head or body:GetAttribute("Animated") then
		return
	end
	body:SetAttribute("Animated", true)
	local neck = body:FindFirstChild("Neck") :: Weld?
	local ears: { { weld: Weld, home: CFrame, sign: number } } = {}
	for i, name in { "EarL", "EarR" } do
		local sign = if i == 1 then 1 else -1
		local weld = head:FindFirstChild(name)
		if weld and weld:IsA("Weld") then
			table.insert(ears, { weld = weld, home = weld.C0, sign = sign })
		end
	end
	local neckHome = if neck then neck.C0 else CFrame.identity
	local home = body.CFrame
	local hop = Instance.new("NumberValue")
	local turn = Instance.new("NumberValue")
	local function apply()
		body.CFrame = home * CFrame.new(0, hop.Value, 0) * CFrame.Angles(0, turn.Value, 0)
	end
	hop.Changed:Connect(apply)
	turn.Changed:Connect(apply)

	local function nod()
		if neck then
			local info = TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 1, true)
			tween(neck, info, { C0 = neckHome * CFrame.Angles(math.rad(14), 0, 0) })
		end
	end
	local function wiggle()
		for _, ear in ears do
			local info = TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 2, true)
			tween(ear.weld, info, { C0 = ear.home * CFrame.Angles(0, 0, math.rad(25 * ear.sign)) })
		end
	end
	local function jump(height: number)
		tween(hop, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), { Value = height })
	end

	-- Tap: a joyful hop and a jingle.
	local click = m:FindFirstChildOfClass("ClickDetector")
	local lastTap = 0
	if click then
		click.MouseClick:Connect(function(who: Player)
			if who ~= Players.LocalPlayer or os.clock() - lastTap < 0.8 then
				return
			end
			lastTap = os.clock()
			jump(if reduced then 0.6 else 1.6)
			wiggle()
			Sfx.play("kis.bellShake", { at = body })
		end)
	end

	task.spawn(function()
		local nextIdle = os.clock() + 2 + math.random() * 3
		while m.Parent do
			local root = myRoot()
			local distance = if root then (root.Position - home.Position).Magnitude else math.huge
			if distance < AWAKE_RANGE then
				local goal = 0
				if root and distance < LOOK_RANGE then
					local rel = home:PointToObjectSpace(root.Position)
					goal = math.clamp(math.atan2(-rel.X, -rel.Z), -1.2, 1.2)
				end
				if math.abs(goal - turn.Value) > 0.08 then
					tween(turn, TweenInfo.new(0.6, Enum.EasingStyle.Sine), { Value = goal })
				end
				if os.clock() >= nextIdle then
					local r = math.random()
					if r < 0.45 then
						nod()
					elseif r < 0.8 or reduced then
						wiggle()
					else
						jump(0.8)
					end
					nextIdle = os.clock() + 2 + math.random() * 3
				end
			end
			task.wait(0.5)
		end
		hop:Destroy()
		turn:Destroy()
	end)
end

------------------------------------------------------------------ sleigh
local function watchSleigh(m: Model, options: Options)
	local base = m.PrimaryPart
	if not base or base:FindFirstChild("BoardPrompt") then
		return
	end
	local player = Players.LocalPlayer
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BoardPrompt"
	PromptView.style(prompt)
	prompt.ActionText = L.t("sleigh.board")
	prompt.ObjectText = L.t("sleigh.name")
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = Sleigh.BOARD_RANGE
	prompt.Enabled = false
	prompt.Triggered:Connect(function()
		options.board()
	end)
	prompt.Parent = base
	-- Sleigh bells on the sleigh (G18l): 3D, softer while it waits at the stop.
	local bells = Sfx.loopAt("kis.sleigh", base, 20, 120)
	local bellVolume = if bells then bells.Volume else 0
	local function refresh()
		local boarding = m:GetAttribute("Phase") == "board"
		prompt.Enabled = boarding and player:GetAttribute("OnSleigh") ~= true
		if bells then
			tween(bells, TweenInfo.new(1), { Volume = if boarding then bellVolume * 0.35 else bellVolume })
		end
	end
	m:GetAttributeChangedSignal("Phase"):Connect(refresh)
	player:GetAttributeChangedSignal("OnSleigh"):Connect(refresh)
	refresh()

	-- Phones: the small parts vanish far away (the sleigh still reads as a sleigh).
	if UserInputService.TouchEnabled then
		local details: { BasePart } = {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Detail") then
				table.insert(details, d)
			end
		end
		task.spawn(function()
			local hidden = false
			while m.Parent do
				local camera = workspace.CurrentCamera
				local far = camera ~= nil and (camera.CFrame.Position - base.Position).Magnitude > Sleigh.FAR_DETAIL
				if far ~= hidden then
					hidden = far
					for _, p in details do
						p.LocalTransparencyModifier = if far then 1 else 0
					end
				end
				task.wait(0.5)
			end
		end)
	end
end

-- The Sleigh Stop sign: when the sleigh leaves, or when the next one comes (real times).
local function watchStop(stop: Model, folder: Instance)
	local sign = stop:FindFirstChild("Sign")
	if not sign or not sign:IsA("BasePart") or sign:FindFirstChild("StopLabel") then
		return
	end
	local gui = Ui.make("BillboardGui", {
		Name = "StopLabel",
		Size = UDim2.fromOffset(190, 60),
		StudsOffset = Vector3.new(0, 1.6, 0),
		MaxDistance = 45, -- from the spawn it would cover the Slime Lab lock sign
		LightInfluence = 0,
		Parent = sign,
	})
	Ui.label({ Size = UDim2.new(1, 0, 0.55, 0), Text = L.t("sleigh.stop"), MaxTextSize = 24, Parent = gui })
	local status = Ui.label({
		Size = UDim2.new(1, 0, 0.42, 0),
		Position = UDim2.fromScale(0, 0.58),
		Text = "",
		MaxTextSize = 18,
		Parent = gui,
	})
	task.spawn(function()
		while stop.Parent do
			local sleigh = folder:FindFirstChild("Sleigh")
			if sleigh then
				local now = workspace:GetServerTimeNow()
				local leaves = sleigh:GetAttribute("LeavesAt")
				local nextAt = sleigh:GetAttribute("NextBoardAt")
				if sleigh:GetAttribute("Phase") == "board" and type(leaves) == "number" then
					local riders = sleigh:GetAttribute("Riders")
					status.Text = L.t("sleigh.leaves", {
						n = math.max(0, math.ceil(leaves - now)),
						riders = if type(riders) == "number" then riders else 0,
					})
				elseif type(nextAt) == "number" then
					status.Text = L.t("sleigh.next", { n = math.max(0, math.ceil(nextAt - now)) })
				end
			end
			task.wait(0.5)
		end
	end)
end

function SleighView.start(options: Options)
	local player = Players.LocalPlayer

	-- "Get off" button (only while riding), left of the Snow Buddy and snowball buttons.
	local gui = Ui.make("ScreenGui", {
		Name = "SleighLeave",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 2,
		Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = gui }))
	local size = UiLayout.HUD.snowball
	local button = Ui.make("TextButton", {
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = UiKit.C.cream,
		AutoButtonColor = true,
		Text = "",
		Parent = gui,
	})
	UiKit.corner(button, UiKit.RADIUS.pill)
	UiKit.chunky(button)
	Ui.label({ Size = UDim2.new(1, 0, 0.6, 0), Text = "🛷", MaxTextSize = 28, Parent = button })
	Ui.label({
		Size = UDim2.new(1, 0, 0.36, 0),
		Position = UDim2.fromScale(0, 0.58),
		Text = L.t("sleigh.leave"),
		MaxTextSize = 14,
		Parent = button,
	})
	local function layout()
		local scale = math.max(UiKit.scale, 0.01)
		local w, h = gui.AbsoluteSize.X / scale, gui.AbsoluteSize.Y / scale
		if w > 0 and h > 0 then
			local r = UiLayout.hud(w, h, Progression.MAX_BAG).sleighLeave
			button.Position = UDim2.fromOffset(r.x, r.y)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	local function showLeave()
		local riding = player:GetAttribute("OnSleigh") == true
		if riding and not gui.Enabled then
			Sfx.play("kis.bellShake") -- you got on
		end
		gui.Enabled = riding
	end
	player:GetAttributeChangedSignal("OnSleigh"):Connect(showLeave)
	showLeave()
	local lastPress = 0
	button.Activated:Connect(function()
		if os.clock() - lastPress < 0.5 then
			return
		end
		lastPress = os.clock()
		Sfx.play("ui.click")
		options.leave()
	end)

	-- The winter folder's reindeer, sleigh and stop, as they arrive.
	EventsClient.watch(WinterLook.EVENT, function(on: boolean)
		if not on then
			return
		end
		task.spawn(function()
			local events = options.world:WaitForChild("Events", 30)
			local folder = events and events:WaitForChild(WinterLook.EVENT, 30)
			if not folder then
				return
			end
			local function handle(child: Instance)
				if child.Name == "Reindeer" and child:IsA("Folder") then
					for _, m in child:GetChildren() do
						if m:IsA("Model") then
							task.spawn(animateReindeer, m)
						end
					end
				elseif child.Name == "Sleigh" and child:IsA("Model") then
					child:WaitForChild("Base", 10)
					watchSleigh(child, options)
				elseif child.Name == "SleighStop" and child:IsA("Model") then
					child:WaitForChild("Sign", 10)
					watchStop(child, folder)
				end
			end
			for _, child in folder:GetChildren() do
				task.spawn(handle, child)
			end
			folder.ChildAdded:Connect(function(child)
				task.defer(handle, child)
			end)
		end)
	end)

	-- Kar Dede's jingle: every 12-20 s, heard near him and fading with distance; quiet while
	-- your own mix show plays (the mix sounds come first).
	task.spawn(function()
		while true do
			task.wait(12 + math.random() * 8)
			local events = options.world:FindFirstChild("Events")
			local folder = events and events:FindFirstChild(WinterLook.EVENT)
			local karDede = folder and folder:FindFirstChild("KarDede")
			if karDede and karDede:IsA("Model") and not options.isBusy() then
				local cf, extents = karDede:GetBoundingBox()
				Sfx.play("kis.jingle", {
					at = cf.Position + Vector3.new(0, extents.Y * 0.3, 0),
					rollOff = JINGLE_ROLLOFF,
				})
			end
		end
	end)
end

return SleighView
