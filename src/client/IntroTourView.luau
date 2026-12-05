--!strict
-- Plays the first-visit curiosity tour (Shared.IntroTour): the camera glides between the stops
-- with a big line of text at each, the HUD is hidden and the character stands still. A "Skip ▶"
-- button (bottom right), any tap or any key ends it at once; control goes straight back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local IntroTour = require(ReplicatedStorage.Shared.IntroTour)
local L = require(script.Parent.L)
local ControlRestore = require(script.Parent.ControlRestore)
local Ui = require(script.Parent.Ui)
local UiKit = require(script.Parent.UiKit)

local IntroTourView = {}

export type Options = {
	reduced: boolean?, -- "reduce effects": the 4-second version
	setHudVisible: (boolean) -> (),
	onDone: () -> (), -- after the tour ended or was skipped
}

local playing = false

function IntroTourView.isPlaying(): boolean
	return playing
end

-- [LoadTiming]: seconds since the loading screen started (it stores os.clock() on the player).
local function loadTiming(stage: string)
	local started = Players.LocalPlayer:GetAttribute("LoadStartClock")
	if type(started) == "number" then
		print(string.format("[LoadTiming] %s %.2fs (game time %.2fs)", stage, os.clock() - started, time()))
	end
end
IntroTourView.loadTiming = loadTiming

local function vec(t: { number }): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

-- The character's movement controls (Roblox PlayerModule), or nil. Never blocks the tour: it
-- is looked up in the background (it used to WaitForChild up to 5 s before the first frame).
local function controls(): any
	local ok, result = pcall(function()
		local scripts = Players.LocalPlayer:WaitForChild("PlayerScripts", 5)
		local module = scripts and scripts:WaitForChild("PlayerModule", 5)
		return if module then (require :: any)(module):GetControls() else nil
	end)
	return if ok then result else nil
end

function IntroTourView.play(options: Options)
	if playing then
		return
	end
	local player = Players.LocalPlayer
	playing = true
	loadTiming("tourRequested")
	-- First the loading screen must be gone (ReplicatedFirst sets "LoadingDone"); this is a
	-- signal, not a poll, so the tour starts the moment the screen closes.
	if not player:GetAttribute("LoadingDone") then
		local signal = Instance.new("BindableEvent")
		local conn = player:GetAttributeChangedSignal("LoadingDone"):Connect(function()
			signal:Fire()
		end)
		task.delay(IntroTour.WAIT_FOR_LOADING_SECONDS, function()
			signal:Fire()
		end)
		if not player:GetAttribute("LoadingDone") then
			signal.Event:Wait()
		end
		conn:Disconnect()
		signal:Destroy()
	end
	-- With StreamingEnabled, ask for the stops' surroundings in the background (the map itself is
	-- Persistent, so the first frame never waits for this).
	if workspace.StreamingEnabled then
		task.spawn(function()
			for _, p in IntroTour.streamPoints() do
				pcall(function()
					player:RequestStreamAroundAsync(vec(p), 2)
				end)
			end
		end)
	end
	-- The loading screen already waited for the character, so these return at once.
	local character = player.Character or player.CharacterAdded:Wait()
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local humanoid = character:WaitForChild("Humanoid", 10)
	local camera = workspace.CurrentCamera
	if not root or not humanoid or not camera then
		-- Nothing was taken away yet, but make sure the normal camera and controls are on.
		if camera then
			ControlRestore.restore({
				camera = camera,
				character = player.Character,
				setHudVisible = options.setHudVisible,
			})
		end
		playing = false
		options.onDone()
		return
	end
	local gui = Ui.make("ScreenGui", {
		Name = "IntroTour",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 20,
		Parent = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = gui }))
	-- Kit heading style (white Fredoka, ink outline and hard shadow), not plain navy text.
	local caption, captionShadow = UiKit.title({
		Size = UDim2.new(0.9, 0, 0, 76),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.72),
		Text = "",
		MaxTextSize = 56,
		TextTransparency = 1,
		Parent = gui,
	})
	local captionStroke = caption:FindFirstChild("Ink") :: UIStroke
	local shadowStroke = captionShadow:FindFirstChild("Ink") :: UIStroke
	captionStroke.Transparency = 1
	shadowStroke.Transparency = 1
	local skipButton = Ui.button({
		Size = UDim2.fromOffset(130, 52),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Text = L.t("intro.skip"),
		BackgroundColor3 = Ui.Colors.panelLight,
		Parent = gui,
	})

	local playerControls: any = nil
	local finished = false
	local connections: { RBXScriptConnection } = {}
	local currentTween: Tween? = nil
	-- The single way out (normal end, Skip, error, timeout, respawn): everything that was taken
	-- away comes back (ControlRestore), whatever state the tour was in.
	local function finish()
		if finished then
			return
		end
		finished = true
		for _, conn in connections do
			conn:Disconnect()
		end
		if currentTween then
			pcall(function()
				(currentTween :: Tween):Cancel()
			end)
		end
		local current = player.Character
		local currentRoot = current and current:FindFirstChild("HumanoidRootPart")
		local behind = nil
		if currentRoot and currentRoot:IsA("BasePart") then
			-- Start the normal camera behind the character, looking at it (not at the floor).
			local at = currentRoot.CFrame
			behind = CFrame.lookAt((at * CFrame.new(0, 4, 11)).Position, at.Position + Vector3.new(0, 1.5, 0))
		end
		local failed = ControlRestore.restore({
			camera = camera,
			character = current,
			controls = playerControls,
			setHudVisible = options.setHudVisible,
			guis = { gui },
			behind = behind,
		})
		if #failed > 0 then
			warn("[IntroTour] restore steps failed: " .. table.concat(failed, ", "))
		end
		playing = false
		pcall(options.onDone)
	end

	-- Controls are switched off as soon as they are found, in the background; if the tour has
	-- already ended by then they are left on.
	task.spawn(function()
		local found = controls()
		if found and not finished then
			playerControls = found
			pcall(function()
				found:Disable()
			end)
		end
	end)
	local okStart = pcall(function()
		options.setHudVisible(false)
		camera.CameraType = Enum.CameraType.Scriptable
	end)
	if not okStart then
		finish()
		return
	end
	-- Safety net: the tour can never outlast its own timeline by more than a few seconds.
	local total = 0
	for _, step in IntroTour.timeline(options.reduced) do
		total += step.move + step.hold
	end
	task.delay(total + IntroTour.TIMEOUT_MARGIN_SECONDS, finish)
	-- A respawn or a dead character mid-tour ends it at once.
	table.insert(connections, player.CharacterAdded:Connect(finish))
	table.insert(connections, (humanoid :: Humanoid).Died:Connect(finish))
	table.insert(connections, skipButton.Activated:Connect(finish))
	-- A key still held from loading must not end the tour at once: inputs count after a moment.
	local acceptInputAt = os.clock() + 0.5
	local inputConn = UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if os.clock() < acceptInputAt then
			return
		end
		if
			kind == Enum.UserInputType.Keyboard
			or kind == Enum.UserInputType.Touch
			or kind == Enum.UserInputType.MouseButton1
			or string.match(kind.Name, "^Gamepad") ~= nil
		then
			finish()
		end
	end)
	table.insert(connections, inputConn)

	local function showText(key: string)
		UiKit.setTitle(caption, captionShadow, L.t(key))
		local fade = TweenInfo.new(0.25)
		for _, item: Instance in { caption, captionShadow } do
			(item :: TextLabel).TextTransparency = 1
			TweenService:Create(item, fade, { TextTransparency = 0 }):Play()
		end
		for _, stroke: Instance in { captionStroke, shadowStroke } do
			(stroke :: UIStroke).Transparency = 1
			TweenService:Create(stroke, fade, { Transparency = 0 }):Play()
		end
	end

	local function wait(seconds: number)
		local untilTime = os.clock() + seconds
		while not finished and os.clock() < untilTime do
			task.wait()
		end
	end

	local function run()
		local steps = IntroTour.timeline(options.reduced)
		for index, step in steps do
			if finished then
				return
			end
			local stop = step.stop
			local targetPos: Vector3, targetLook: Vector3
			if stop.position and stop.lookAt then
				targetPos, targetLook = vec(stop.position), vec(stop.lookAt)
			else
				local o = IntroTour.PLAYER_OFFSET
				local at = (root :: BasePart).CFrame
				targetPos, targetLook = (at * CFrame.new(o[1], o[2], o[3])).Position, at.Position + Vector3.new(0, 2, 0)
			end
			showText(stop.textKey)
			if index == 1 then
				task.defer(loadTiming, "tourFirstFrame")
			end
			if step.move <= 0 then
				camera.CFrame = CFrame.lookAt(targetPos, targetLook)
			else
				-- Swing through the high waypoint (IntroTour.arcPoint); a NumberValue carries the
				-- Sine-eased progress so the curve is followed by a tween, not a frame loop.
				local startPos = camera.CFrame.Position
				local startLook = startPos + camera.CFrame.LookVector * (targetLook - targetPos).Magnitude
				local from = { startPos.X, startPos.Y, startPos.Z }
				local to = { targetPos.X, targetPos.Y, targetPos.Z }
				local progress = Instance.new("NumberValue")
				progress.Changed:Connect(function(t: number)
					if finished then
						return
					end
					local p = IntroTour.arcPoint(from, to, t)
					camera.CFrame = CFrame.lookAt(Vector3.new(p[1], p[2], p[3]), startLook:Lerp(targetLook, t))
				end)
				local tween = TweenService:Create(
					progress,
					TweenInfo.new(step.move, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
					{ Value = 1 }
				)
				tween.Completed:Once(function()
					progress:Destroy()
				end)
				currentTween = tween
				tween:Play()
			end
			wait(step.move + step.hold)
		end
	end
	task.spawn(function()
		-- An error anywhere in the tour still gives everything back.
		local ok, err = xpcall(run :: any, debug.traceback)
		if not ok then
			warn("[IntroTour] " .. tostring(err))
		end
		finish()
	end)
end

return IntroTourView
