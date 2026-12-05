--!strict
-- Reindeer and the flying sleigh (G18k, Winter Mix). Builds the three reindeer by the tree, the
-- Sleigh Stop and the sleigh in the event folder, and flies the sleigh along Shared.Sleigh's
-- fixed cycle. The server owns the sleigh's physics (AlignPosition/AlignOrientation, network
-- owner the server), so riders welded to its seats are carried smoothly and cannot steer it.
-- Clients animate the reindeer and show the prompt (Client.SleighView).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventService = require(script.Parent.EventService)
local Sleigh = require(ReplicatedStorage.Shared.Sleigh)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)

local SleighService = {}

local BASE_OFFSET = 1.2 -- the Base part's centre above the model's ground point
local TICK = 0.1

local model: Model? = nil
local base: BasePart? = nil
local seats: { Seat } = {}
local align: AlignPosition? = nil
local orient: AlignOrientation? = nil
local trail: Trail? = nil
local groundY = 0
local startClock = 0
local token = 0
local riders: { [Player]: { seat: Seat, conn: RBXScriptConnection } } = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function makePart(spec: Sleigh.PartSpec, parent: Instance, at: CFrame): BasePart
	local p: BasePart = if spec.seat then Instance.new("Seat") else Instance.new("Part")
	if spec.shape == "Ball" then
		(p :: Part).Shape = Enum.PartType.Ball
		p.Size = Vector3.new(spec.size[1], spec.size[1], spec.size[1])
	else
		if spec.shape == "Cylinder" then
			(p :: Part).Shape = Enum.PartType.Cylinder
		end
		p.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
	end
	p.Name = spec.name
	p.Color = rgb(spec.color)
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	p.CanCollide = false
	p.CanTouch = false
	-- Cylinders lie along X: stand them up (scarf rings and hats are round seen from above).
	local rotation = if spec.shape == "Cylinder" then CFrame.Angles(0, 0, math.rad(90)) else CFrame.identity
	p.CFrame = at * CFrame.new(spec.pos[1], spec.pos[2], spec.pos[3]) * rotation
	if spec.detail then
		p:SetAttribute("Detail", true)
	end
	p.Parent = parent
	return p
end

local function weldConstraint(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

-- A Weld whose C0 a client may tween (the reindeer's neck and ears).
local function joint(name: string, a: BasePart, b: BasePart)
	local w = Instance.new("Weld")
	w.Name = name
	w.Part0 = a
	w.Part1 = b
	w.C0 = a.CFrame:Inverse() * b.CFrame
	w.Parent = a
end

local function groundAt(root: Instance, x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root }
	local hit = workspace:Raycast(Vector3.new(x, 100, z), Vector3.new(0, -140, 0), params)
	return if hit then hit.Position.Y else 0
end

-- The ground height at the Sleigh Stop.
function SleighService.stopGround(root: Instance): number
	return groundAt(root, Sleigh.STOP[1], Sleigh.STOP[2])
end

-- The three reindeer by the tree, facing the plaza. Body is the anchored root.
function SleighService.buildReindeer(root: Instance, folder: Instance): Folder
	local holder = Instance.new("Folder")
	holder.Name = "Reindeer"
	for i, deer in Sleigh.REINDEER do
		local m = Instance.new("Model")
		m.Name = "Reindeer"
		m:SetAttribute("Reindeer", i)
		local yaw = math.atan2(deer.x, deer.z) -- -Z looks at the plaza centre
		local at = CFrame.new(deer.x, groundAt(root, deer.x, deer.z), deer.z) * CFrame.Angles(0, yaw, 0)
		local parts: { [string]: BasePart } = {}
		local specs = Sleigh.reindeerParts(deer.scarf)
		for _, spec in specs do
			parts[spec.name] = makePart(spec, m, at)
		end
		local body, head = parts.Body, parts.Head
		body.Anchored = true
		body.CanCollide = true
		for _, spec in specs do
			local p = parts[spec.name]
			if p ~= body then
				p.Massless = true
				if spec.group == "head" and p ~= head then
					weldConstraint(head, p)
				elseif spec.group == "earL" or spec.group == "earR" then
					joint(if spec.group == "earL" then "EarL" else "EarR", head, p)
				elseif p ~= head then
					weldConstraint(body, p)
				end
			end
		end
		joint("Neck", body, head)
		m.PrimaryPart = body
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 32
		click.Parent = m
		m.Parent = holder
	end
	holder.Parent = folder
	return holder
end

-- The Sleigh Stop sign beside the landing spot (clients put the label on "Sign").
function SleighService.buildStop(root: Instance, folder: Instance): Model
	local m = Instance.new("Model")
	m.Name = "SleighStop"
	local x, z = Sleigh.SIGN[1], Sleigh.SIGN[2]
	local y = groundAt(root, x, z)
	local post = makePart(
		{ name = "Post", shape = "Block", size = { 0.4, 4, 0.4 }, pos = { 0, 2, 0 }, color = { 240, 190, 70 } },
		m,
		CFrame.new(x, y, z)
	)
	post.CanCollide = true
	post.Anchored = true
	local sign = makePart(
		{ name = "Sign", shape = "Block", size = { 3, 1.4, 0.3 }, pos = { 0, 4.4, 0 }, color = { 210, 50, 60 } },
		m,
		CFrame.new(x, y, z) * CFrame.Angles(0, math.atan2(x, z), 0)
	)
	sign.Anchored = true
	m.Parent = folder
	return m
end

-- The sleigh at its stop. `anchored` (map test) keeps it still; in the game it flies.
function SleighService.buildSleigh(folder: Instance, ground: number, anchored: boolean): Model
	local m = Instance.new("Model")
	m.Name = "Sleigh"
	local _, yaw = Sleigh.pose(Sleigh.FLY_SECONDS - Sleigh.START_AT + 1)
	local at = CFrame.new(Sleigh.STOP[1], ground, Sleigh.STOP[2]) * CFrame.Angles(0, yaw, 0)
	local root: BasePart? = nil
	local list: { Seat } = {}
	for _, spec in Sleigh.sleighParts() do
		local p = makePart(spec, m, at)
		if not root then
			root = p
			p.RootPriority = 127 -- stays the assembly root when riders sit down
			p.Anchored = anchored
		else
			p.Massless = true
			weldConstraint(root :: BasePart, p)
		end
		if p:IsA("Seat") then
			table.insert(list, p)
		end
	end
	local b = root :: BasePart
	m.PrimaryPart = b
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailL"
	a0.Parent = b
	a0.Position = Vector3.new(-1.8, -0.9, 3.4)
	local a1 = Instance.new("Attachment")
	a1.Name = "TrailR"
	a1.Parent = b
	a1.Position = Vector3.new(1.8, -0.9, 3.4)
	local t = Instance.new("Trail")
	t.Attachment0 = a0
	t.Attachment1 = a1
	t.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255), Color3.fromRGB(170, 210, 255))
	t.Transparency = NumberSequence.new(0.3, 1)
	t.LightEmission = 0.4
	t.Lifetime = 1.4
	t.FaceCamera = true
	t.Enabled = false
	t.Parent = b
	m.Parent = folder
	model, base, seats, trail = m, b, list, t
	return m
end

------------------------------------------------------------------ riders
local function riderCount(): number
	local count = 0
	for _ in riders do
		count += 1
	end
	return count
end

-- Where a rider is put down: the exit, spread a little by seat so four riders do not stack.
local function exitCFrame(seat: Seat?): CFrame
	local index = if seat then table.find(seats, seat) or 1 else 1
	local side = Vector3.new(Sleigh.FORWARD[1], 0, Sleigh.FORWARD[2]) * ((index - 2.5) * 2.2)
	return CFrame.new(Vector3.new(Sleigh.EXIT[1], groundY + 3.5, Sleigh.EXIT[2]) + side)
end

-- Takes `player` off the sleigh; `putDown` puts them at the stop (mid-air, or at the tour's end).
local function getOff(player: Player, putDown: boolean)
	local ride = riders[player]
	if not ride then
		return
	end
	riders[player] = nil
	ride.conn:Disconnect()
	player:SetAttribute("OnSleigh", nil)
	local weld = ride.seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = false
	end
	-- The sleigh's assembly was pinned to the server: give the character back to its player.
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if rootPart then
		task.defer(function()
			pcall(function()
				if rootPart.Parent and player.Parent then
					rootPart:SetNetworkOwner(player)
				end
			end)
		end)
	end
	if putDown and character and player.Parent then
		task.defer(function()
			if character.Parent then
				character:PivotTo(exitCFrame(ride.seat))
			end
		end)
	end
	local m = model
	if m then
		m:SetAttribute("Riders", riderCount())
	end
end

local function currentPhase(): Sleigh.Phase
	return (Sleigh.phase(os.clock() - startClock))
end

-- Gets on (from GameService's BoardSleigh remote). Returns nil, or a notice code.
function SleighService.board(player: Player): string?
	local m, b = model, base
	if not m or not b or token == 0 then
		return "SleighNotHere"
	end
	local problem = Sleigh.boardProblem(currentPhase(), riderCount(), riders[player] ~= nil)
	if problem then
		return problem
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or humanoid.Health <= 0 or not rootPart then
		return "SleighNotHere"
	end
	if (rootPart.Position - b.Position).Magnitude > Sleigh.BOARD_RANGE + 4 then
		return "TooFar"
	end
	local taken: { [Seat]: boolean } = {}
	for _, ride in riders do
		taken[ride.seat] = true
	end
	for _, seat in seats do
		if not taken[seat] and seat.Occupant == nil then
			seat:Sit(humanoid)
			local conn = seat:GetPropertyChangedSignal("Occupant"):Connect(function()
				if seat.Occupant ~= humanoid and riders[player] then
					-- Jumped off: on the ground just stand up; in the air come back to the stop.
					getOff(player, currentPhase() ~= "board")
				end
			end)
			riders[player] = { seat = seat, conn = conn }
			player:SetAttribute("OnSleigh", true)
			m:SetAttribute("Riders", riderCount())
			task.defer(function()
				pcall(function()
					b:SetNetworkOwner(nil) -- the merged assembly stays the server's
				end)
			end)
			-- Sit can fail quietly (an odd humanoid state): then the seat is not held.
			task.delay(0.5, function()
				if riders[player] and riders[player].seat == seat and seat.Occupant ~= humanoid then
					getOff(player, false)
				end
			end)
			print(("[Sleigh] user %d got on"):format(player.UserId))
			return nil
		end
	end
	return "SleighFull"
end

-- The "Get off" button: always allowed; in the air the player is put back at the stop.
function SleighService.leave(player: Player)
	getOff(player, currentPhase() ~= "board")
end

------------------------------------------------------------------ flight
local function fly(myToken: number)
	local lastPhase: string? = nil
	while token == myToken do
		local m, b = model, base
		if not m or not b or not m.Parent then
			break
		end
		local t = os.clock() - startClock
		local here, yaw, pitch = Sleigh.pose(t)
		local phase, into = Sleigh.phase(t)
		local target = CFrame.new(here.x, groundY + here.y + BASE_OFFSET, here.z)
			* CFrame.Angles(0, yaw, 0)
			* CFrame.Angles(pitch, 0, 0)
		local a, o = align, orient
		if a and o then
			a.Position = target.Position
			o.CFrame = target.Rotation
		end
		if phase ~= lastPhase then
			if lastPhase == "tour" and phase == "fly" then
				for player in riders do
					getOff(player, true) -- the tour is over: everyone (and AFK riders) off at the stop
				end
			end
			lastPhase = phase
			local now = workspace:GetServerTimeNow()
			m:SetAttribute("Phase", phase)
			m:SetAttribute("NextBoardAt", now + Sleigh.untilNextBoard(t))
			m:SetAttribute("LeavesAt", if phase == "board" then now + Sleigh.BOARD_SECONDS - into else nil)
			m:SetAttribute("Riders", riderCount())
			local tr = trail
			if tr then
				tr.Enabled = phase ~= "board"
			end
		end
		task.wait(TICK)
	end
end

function SleighService.start(root: Instance)
	Players.PlayerRemoving:Connect(function(player)
		local ride = riders[player]
		if ride then
			ride.conn:Disconnect()
			riders[player] = nil
			local m = model
			if m then
				m:SetAttribute("Riders", riderCount())
			end
		end
	end)
	EventService.onChanged(function(id: string, on: boolean)
		if id ~= WinterLook.EVENT then
			return
		end
		token += 1
		if not on then
			for player in riders do
				getOff(player, true)
			end
			model, base, align, orient, trail, seats = nil, nil, nil, nil, nil, {}
			return
		end
		local folder = EventService.folder(id)
		if not folder then
			return
		end
		groundY = SleighService.stopGround(root)
		SleighService.buildReindeer(root, folder)
		SleighService.buildStop(root, folder)
		local m = SleighService.buildSleigh(folder, groundY, false)
		local b = m.PrimaryPart :: BasePart
		local attachment = Instance.new("Attachment")
		attachment.Name = "Drive"
		attachment.Parent = b
		local ap = Instance.new("AlignPosition")
		ap.Mode = Enum.PositionAlignmentMode.OneAttachment
		ap.Attachment0 = attachment
		ap.MaxForce = math.huge
		ap.Responsiveness = 20
		ap.Position = b.Position
		ap.Parent = b
		local ao = Instance.new("AlignOrientation")
		ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
		ao.Attachment0 = attachment
		ao.MaxTorque = math.huge
		ao.Responsiveness = 20
		ao.CFrame = b.CFrame.Rotation
		ao.Parent = b
		align, orient = ap, ao
		startClock = os.clock()
		local here, yaw = Sleigh.pose(0)
		m:PivotTo(CFrame.new(here.x, groundY + here.y + BASE_OFFSET, here.z) * CFrame.Angles(0, yaw, 0))
		pcall(function()
			b:SetNetworkOwner(nil)
		end)
		task.spawn(fly, token)
	end)
end

return SleighService
