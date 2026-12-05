--!strict
-- Snow piles and snowballs on this client (G18e). A "Take snow" prompt on every pile; after a
-- take the pile looks scattered (for you only) until your cooldown there ends. While you carry
-- snowballs (the server's "Snowballs" attribute) a round throw button shows over the bag; it
-- throws where the camera looks. Every throw (yours and others') is drawn here: an arc and a
-- snow puff, and a short snowy face on whoever was hit. Display only, no damage, no push: the
-- server (GameService/SnowService) checks the pile, the cooldown, the ammo and the hit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local L = require(script.Parent.L)
local Progression = require(ReplicatedStorage.Shared.Progression)
local PromptView = require(script.Parent.PromptView)
local Sfx = require(script.Parent.Sfx)
local Shapes3D = require(ReplicatedStorage.Shared.Shapes3D)
local SoundCatalog = require(ReplicatedStorage.Shared.SoundCatalog)
local Ui = require(script.Parent.Ui)
local UiKit = require(script.Parent.UiKit)
local UiLayout = require(ReplicatedStorage.Shared.UiLayout)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)

local SnowView = {}

export type Options = {
	world: Instance,
	collect: (pileId: number) -> (),
	collectSecret: (secretId: number) -> (),
	throw: (direction: Vector3) -> (),
	feedBuddy: () -> (),
}

local SNOW = Color3.fromRGB(WinterLook.SNOW[1], WinterLook.SNOW[2], WinterLook.SNOW[3])
local BALL_SPEED = 70 -- studs per second
local FACE_SECONDS = 3

local reduced = false

function SnowView.setReduceEffects(on: boolean)
	reduced = on
end

local function effectsFolder(): Instance
	local folder = workspace:FindFirstChild("SnowFx")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "SnowFx"
		folder.Parent = workspace
	end
	return folder :: Instance
end

local function ball(size: number): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(size, size, size)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Snow
	p.Color = SNOW
	return p
end

-- A white puff that swells and fades (one part, a tween).
local function puff(at: Vector3, size: number)
	local p = ball(0.6)
	p.Position = at
	p.Transparency = 0.2
	p.Parent = effectsFolder()
	local tween = TweenService:Create(p, TweenInfo.new(if reduced then 0.2 else 0.4), {
		Size = Vector3.new(size, size, size),
		Transparency = 1,
	})
	tween.Completed:Connect(function()
		p:Destroy()
	end)
	tween:Play()
end

-- Snow on the face for a moment (a flat white blob in front of the head).
local function snowyFace(character: Model)
	local head = character:FindFirstChild("Head") :: BasePart?
	if not head or head:FindFirstChild("SnowFace") then
		return
	end
	local blob = Instance.new("Part")
	blob.Name = "SnowFace"
	blob.Anchored = false
	blob.CanCollide = false
	blob.CanQuery = false
	blob.CanTouch = false
	blob.Massless = true
	blob.Material = Enum.Material.Snow
	blob.Color = SNOW
	blob.CFrame = head.CFrame * CFrame.new(0, 0, -head.Size.Z * 0.45)
	Shapes3D.makeRound(blob, Vector3.new(head.Size.X * 0.9, head.Size.Y * 0.8, 0.5))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = blob
	weld.Parent = blob
	blob.Parent = head
	task.delay(FACE_SECONDS, function()
		blob:Destroy()
	end)
end

-- One throw: a snowball on an arc from `origin` to `point`, then the puff.
local function drawThrow(info: any)
	if type(info) ~= "table" or typeof(info.origin) ~= "Vector3" or typeof(info.point) ~= "Vector3" then
		return
	end
	local origin, point = info.origin :: Vector3, info.point :: Vector3
	local distance = (point - origin).Magnitude
	local seconds = math.clamp(distance / BALL_SPEED, 0.1, 1)
	local lift = math.min(distance * 0.08, 4)
	local p = ball(0.8)
	p.Position = origin
	p.Parent = effectsFolder()
	task.spawn(function()
		local t = 0
		while t < seconds do
			local a = t / seconds
			p.Position = origin:Lerp(point, a) + Vector3.new(0, math.sin(a * math.pi) * lift, 0)
			t += task.wait(1 / 30)
		end
		p:Destroy()
		local size = if type(info.size) == "number" then math.clamp(info.size, 1, #WinterLook.ROLL) else 1
		puff(point, 2 + size * 1.5) -- a rolled-up ball makes a bigger puff
		local target = type(info.target) == "number" and Players:GetPlayerByUserId(info.target)
		if target and target.Character then
			snowyFace(target.Character)
			Sfx.play("kis.snowballHit", { at = point })
		else
			Sfx.play("kis.snowPuff", { at = point })
		end
		if size >= #WinterLook.ROLL then
			Sfx.play("kis.stomp", { at = point }) -- a giant ball lands heavily
		end
	end)
end

function SnowView.start(options: Options)
	local player = Players.LocalPlayer

	-- Piles: a prompt each; after a take it looks scattered until the cooldown ends.
	local prompts: { [number]: { prompt: ProximityPrompt, model: Model } } = {}
	local function watchPile(model: Instance)
		local id = model:GetAttribute("PileId")
		if not model:IsA("Model") or type(id) ~= "number" then
			return
		end
		local target = model.PrimaryPart
		if not target or target:FindFirstChild("SnowPrompt") then
			return
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SnowPrompt"
		PromptView.style(prompt)
		prompt.ActionText = L.t("prompt.takeSnow")
		prompt.ObjectText = ""
		prompt.HoldDuration = 0
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = Config.INTERACT_RANGE
		prompt.Triggered:Connect(function()
			options.collect(id)
		end)
		prompt.Parent = target
		prompts[id] = { prompt = prompt, model = model }
		model.Destroying:Connect(function()
			prompts[id] = nil
		end)
	end
	for _, d in options.world:GetDescendants() do
		watchPile(d)
	end
	options.world.DescendantAdded:Connect(function(d: Instance)
		task.defer(watchPile, d)
	end)

	local function scatter(info: any)
		if type(info) ~= "table" or type(info.pileId) ~= "number" then
			return
		end
		local entry = prompts[info.pileId]
		if not entry then
			return
		end
		Sfx.play("ingredient.Snowflake")
		local pivot = entry.model:GetPivot().Position
		Sfx.play("kis.snowPuff", { at = pivot })
		puff(pivot + Vector3.new(0, 1, 0), 5)
		entry.prompt.Enabled = false
		for _, part in entry.model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Transparency = 0.7
			end
		end
		local cooldown = if type(info.cooldown) == "number" then info.cooldown else WinterLook.PILE_COOLDOWN
		task.delay(cooldown, function()
			if entry.model.Parent then
				entry.prompt.Enabled = true
				for _, part in entry.model:GetDescendants() do
					if part:IsA("BasePart") then
						part.Transparency = 0
					end
				end
			end
		end)
	end

	-- Hidden Carrots and Coal (G18j): a "Take" prompt; sparkles only when you are close, and a
	-- short warm hint sound when you first come near. Taken ones hide (for you) until refilled.
	type SecretEntry = { model: Model, prompt: ProximityPrompt, sparkles: Sparkles, hinted: boolean, hidden: boolean }
	local secretViews: { [number]: SecretEntry } = {}
	local function watchSecret(model: Instance)
		local id = model:GetAttribute("SecretId")
		if not model:IsA("Model") or type(id) ~= "number" or secretViews[id] then
			return
		end
		local target = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
		if not target then
			return
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SecretPrompt"
		PromptView.style(prompt)
		prompt.ActionText = L.t("prompt.takeSecret")
		prompt.ObjectText = ""
		prompt.HoldDuration = 0
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = Config.INTERACT_RANGE
		prompt.Triggered:Connect(function()
			options.collectSecret(id)
		end)
		prompt.Parent = target
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.fromRGB(255, 240, 200)
		sparkles.Enabled = false
		sparkles.Parent = target
		secretViews[id] = { model = model, prompt = prompt, sparkles = sparkles, hinted = false, hidden = false }
		model.Destroying:Connect(function()
			secretViews[id] = nil
		end)
	end
	for _, d in options.world:GetDescendants() do
		watchSecret(d)
	end
	options.world.DescendantAdded:Connect(function(d: Instance)
		task.defer(watchSecret, d)
	end)
	local function showSecret(entry: SecretEntry, visible: boolean)
		entry.hidden = not visible
		entry.prompt.Enabled = visible
		for _, part in entry.model:GetDescendants() do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = if visible then 0 else 1
			end
		end
	end
	task.spawn(function()
		while true do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			for _, entry in secretViews do
				local distance = if root then (root.Position - entry.model:GetPivot().Position).Magnitude else math.huge
				entry.sparkles.Enabled = not entry.hidden and not reduced and distance <= WinterLook.SECRET_GLOW
				if not entry.hidden and distance <= WinterLook.SECRET_HINT then
					if not entry.hinted then
						entry.hinted = true
						Sfx.play("egg.hint")
					end
				elseif distance > WinterLook.SECRET_HINT + 8 then
					entry.hinted = false
				end
			end
			task.wait(0.3)
		end
	end)
	local function secretTaken(info: any)
		if type(info) ~= "table" or type(info.secretId) ~= "number" then
			return
		end
		local entry = secretViews[info.secretId]
		if not entry then
			return
		end
		local item = entry.model:GetAttribute("Item")
		Sfx.play("ingredient." .. (if type(item) == "string" then item else "Carrot"))
		puff(entry.model:GetPivot().Position, 3)
		showSecret(entry, false)
		local cooldown = if type(info.cooldown) == "number" then info.cooldown else WinterLook.SECRET_COOLDOWN
		task.delay(cooldown, function()
			if secretViews[info.secretId] == entry then
				showSecret(entry, true)
			end
		end)
	end

	-- The throw button, over the bag by the jump button, only while you carry snowballs.
	local gui = Ui.make("ScreenGui", {
		Name = "Snowballs",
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
		BackgroundColor3 = UiKit.C.white,
		AutoButtonColor = true,
		Text = "",
		Parent = gui,
	})
	UiKit.corner(button, UiKit.RADIUS.pill)
	UiKit.chunky(button)
	Ui.label({
		Size = UDim2.new(1, 0, 0.62, 0),
		Text = "❄️",
		MaxTextSize = 30,
		Parent = button,
	})
	local count = Ui.label({
		Size = UDim2.new(1, 0, 0.36, 0),
		Position = UDim2.fromScale(0, 0.58),
		Text = "",
		MaxTextSize = 16,
		Parent = button,
	})
	local lastThrow = 0
	-- "Give" to the Snow Buddy (G18j): only while it follows you.
	local feed = Ui.make("TextButton", {
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = UiKit.C.cream,
		AutoButtonColor = true,
		Text = "",
		Visible = false,
		Parent = gui,
	})
	UiKit.corner(feed, UiKit.RADIUS.pill)
	UiKit.chunky(feed)
	Ui.label({ Size = UDim2.new(1, 0, 0.6, 0), Text = "⛄", MaxTextSize = 28, Parent = feed })
	Ui.label({
		Size = UDim2.new(1, 0, 0.36, 0),
		Position = UDim2.fromScale(0, 0.58),
		Text = L.t("buddy.feed"),
		MaxTextSize = 14,
		Parent = feed,
	})
	local function showFeed()
		feed.Visible = player:GetAttribute("PetId") == "SnowBuddy"
	end
	player:GetAttributeChangedSignal("PetId"):Connect(showFeed)
	showFeed()
	feed.Activated:Connect(function()
		if os.clock() - lastThrow < 0.4 then
			return
		end
		lastThrow = os.clock()
		Sfx.play("ui.click")
		options.feedBuddy()
	end)
	local function layout()
		local scale = math.max(UiKit.scale, 0.01)
		local w, h = gui.AbsoluteSize.X / scale, gui.AbsoluteSize.Y / scale
		if w <= 0 or h <= 0 then
			return
		end
		local rects = UiLayout.hud(w, h, Progression.MAX_BAG)
		button.Position = UDim2.fromOffset(rects.snowball.x, rects.snowball.y)
		feed.Position = UDim2.fromOffset(rects.buddyFeed.x, rects.buddyFeed.y)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	local function showAmmo()
		local n = player:GetAttribute("Snowballs")
		local has = type(n) == "number" and n > 0
		gui.Enabled = has
		count.Text = if has then L.t("snowball.count", { n = n }) else ""
	end
	player:GetAttributeChangedSignal("Snowballs"):Connect(showAmmo)
	showAmmo()
	button.Activated:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera or os.clock() - lastThrow < 0.4 then
			return
		end
		lastThrow = os.clock()
		Sfx.play("ui.click")
		options.throw((camera.CFrame.LookVector + Vector3.new(0, 0.08, 0)).Unit)
	end)

	-- Your own snow sounds (G18l): the rolling loop while you push a snowball (deeper as it
	-- grows, as loud as you walk) and steps on snow (only on the Snow material).
	task.spawn(function()
		local rolling = false
		local lastStep = 0
		while true do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local speed = 0
			if root then
				local v = root.AssemblyLinearVelocity
				speed = Vector3.new(v.X, 0, v.Z).Magnitude / WinterLook.WALKSPEED
			end
			local size = player:GetAttribute("RollSize")
			local count = player:GetAttribute("Snowballs")
			if type(size) == "number" and type(count) == "number" and count > 0 and humanoid then
				local pitch, level = SoundCatalog.rollSound(size, #WinterLook.ROLL, speed)
				Sfx.loop("kis.roll", level, 0.3)
				Sfx.setLoopSpeed("kis.roll", pitch)
				rolling = true
			elseif rolling then
				Sfx.loop("kis.roll", 0, 0.3)
				rolling = false
			end
			if
				humanoid
				and humanoid.FloorMaterial == Enum.Material.Snow
				and speed > 0.3
				and os.clock() - lastStep > 0.38
			then
				lastStep = os.clock()
				Sfx.play("kis.step")
			end
			task.wait(0.15)
		end
	end)

	-- Rolled snowballs (G18j): a ball in front of the feet of everyone carrying snowballs, as big
	-- as the server's RollSize says. Local parts, welded to the character, never solid.
	local rolledBalls: { [Player]: { part: Part, size: number } } = {}
	local function dropBall(p: Player)
		local entry = rolledBalls[p]
		if entry then
			entry.part:Destroy()
			rolledBalls[p] = nil
		end
	end
	Players.PlayerRemoving:Connect(dropBall)
	task.spawn(function()
		while true do
			for _, p in Players:GetPlayers() do
				local count = p:GetAttribute("Snowballs")
				local size = p:GetAttribute("RollSize")
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local humanoid = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if type(count) == "number" and count > 0 and type(size) == "number" and root and humanoid then
					local entry: { part: Part, size: number }? = rolledBalls[p]
					if entry and (entry.size ~= size or not entry.part:IsDescendantOf(workspace)) then
						dropBall(p)
						entry = nil
					end
					if not entry then
						local step = WinterLook.ROLL[size] or WinterLook.ROLL[1]
						local d = step.diameter
						local b = ball(d)
						b.Name = "RolledSnow"
						b.Anchored = false
						b.Massless = true
						local feet = root.Size.Y / 2 + humanoid.HipHeight
						b.CFrame = root.CFrame * CFrame.new(0, -feet + d / 2, -(root.Size.Z / 2 + d / 2 + 0.4))
						local weld = Instance.new("WeldConstraint")
						weld.Part0 = root
						weld.Part1 = b
						weld.Parent = b
						b.Parent = effectsFolder()
						rolledBalls[p] = { part = b, size = size }
					end
				else
					dropBall(p)
				end
			end
			task.wait(0.3)
		end
	end)

	return {
		secretTaken = secretTaken,
		scatter = scatter,
		drawThrow = drawThrow,
	}
end

return SnowView
