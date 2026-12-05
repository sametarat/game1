--!strict
-- Draws every player's pet on this client (G14). The server only says which pet each player
-- wears (the player's "PetId" attribute; "" = none). Each pet here is a local, anchored model
-- without physics, moved every frame by Shared.PetMotion (frame-rate independent), so it never
-- jitters from network ownership or physics replication.
--   * Backup look: if the pet's meshes cannot load (NetFail), the model is swapped for the
--     code-built placeholder (Shared.Models); the two never show at once.
--   * Look: a white outline on your own pet only, a rarity ring (Rare/Epic) and the name.
--   * Mobile: other players' pets past 150 studs are hidden, past 60 updated every 3rd frame.
--   * Studio: every 2 s "[PetMotion] dist=.. jump=.." for your own pet (jitter as a number).

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Models = require(ReplicatedStorage.Shared.Models)
local PetMotion = require(ReplicatedStorage.Shared.PetMotion)
local PetVisual = require(ReplicatedStorage.Shared.PetVisual)
local SnowBuddy = require(ReplicatedStorage.Shared.SnowBuddy)
local L = require(script.Parent.L)

local Pets = {}

local player = Players.LocalPlayer
local folder: Folder? = nil
local warned: { [string]: boolean } = {}

type Entry = {
	owner: Player,
	petId: string,
	model: Model?,
	size: number,
	state: PetMotion.State?,
	frame: number,
	pending: number, -- seconds not yet simulated (slow updates)
	building: boolean,
	token: number, -- bumps on every rebuild; an older build that finishes late is thrown away
	level: number, -- Snow Buddy level the model was built for (G18j), 0 for other pets
	connections: { RBXScriptConnection },
}

local entries: { [Player]: Entry } = {}
-- One floor raycast filter for every pet: all pets and every character are ignored, so a pet
-- never climbs onto someone's head; non-colliding parts (triggers) are ignored too.
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.RespectCanCollide = true
-- Mesh preloading happens out of the world (no half-loaded model at y = -500).
local staging = Instance.new("Folder")

local function updateFilter()
	local list: { Instance } = {}
	if folder then
		table.insert(list, folder)
	end
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(list, other.Character)
		end
	end
	ray.FilterDescendantsInstances = list
end

local function setUp(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
end

local function contentOf(model: Model): { string }
	local values = {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			table.insert(values, d.MeshId)
			table.insert(values, d.TextureID)
		elseif d:IsA("SpecialMesh") then
			table.insert(values, d.MeshId)
			table.insert(values, d.TextureId)
		end
	end
	return PetVisual.contentIds(values)
end

local function visibleParts(model: Model): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			n += 1
		end
	end
	return n
end

-- The model for `petId` at `size`: the Studio model if its meshes load, else the placeholder.
-- Yields (mesh preload).
local function buildModel(petId: string, size: number): Model?
	local model = Models.spawnAt(petId, CFrame.new(), size, staging)
	if not model then
		return nil
	end
	local ids = contentOf(model)
	local statuses: { [string]: string } = {}
	if #ids > 0 then
		pcall(function()
			ContentProvider:PreloadAsync(ids, function(id: string, status: Enum.AssetFetchStatus)
				statuses[id] = status.Name
			end)
		end)
		for _, id in ids do
			statuses[id] = statuses[id] or "Failure"
		end
	end
	if PetVisual.needsFallback(statuses, visibleParts(model)) then
		local failed = {}
		for id, status in statuses do
			if status ~= "Success" then
				table.insert(failed, id .. "=" .. status)
			end
		end
		if RunService:IsStudio() and not warned[petId] then
			warned[petId] = true
			warn(
				string.format(
					"[PetEquip] Assets.Models.%s could not load its meshes (%s): showing the placeholder. See docs/ASSETS.md.",
					petId,
					if #failed == 0 then "nothing visible" else table.concat(failed, ", ")
				)
			)
		end
		model:Destroy()
		local placeholder = Models.makePlaceholder(petId)
		if not placeholder then
			return nil
		end
		local _, box = placeholder:GetBoundingBox()
		local largest = math.max(box.X, box.Y, box.Z)
		if largest > 0 then
			placeholder:ScaleTo(placeholder:GetScale() * size / largest)
		end
		model = placeholder
	end
	setUp(model)
	return model
end

-- The owner's Snow Buddy level (G18j): 0 for any other pet.
local function buddyLevel(owner: Player, petId: string): number
	if petId ~= SnowBuddy.ID then
		return 0
	end
	local level = owner:GetAttribute("BuddyLevel")
	return if type(level) == "number" then math.clamp(math.floor(level), 1, SnowBuddy.MAX_LEVEL) else 1
end

-- Scarf, mittens, top hat and broom on a Snow Buddy (G18j), as parts of the local model.
local function addAccessories(model: Model, level: number)
	local centre = model:GetPivot()
	for _, spec in SnowBuddy.accessories(level) do
		local p = Instance.new("Part")
		p.Name = spec.name
		p.Shape = if spec.shape == "Ball"
			then Enum.PartType.Ball
			elseif spec.shape == "Cylinder" then Enum.PartType.Cylinder
			else Enum.PartType.Block
		p.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
		local r = spec.rot or { 0, 0, 0 }
		p.CFrame = centre
			* CFrame.new(spec.pos[1], spec.pos[2], spec.pos[3])
			* CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
		p.Color = Color3.fromRGB(spec.color[1], spec.color[2], spec.color[3])
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = model
	end
end

-- Ring, name tag and (own pet only) outline: all part of the local model.
local function decorate(model: Model, petId: string, isOwn: boolean, size: number)
	local main = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not main then
		return
	end
	local info = Catalog.Results[petId]
	local ring = info and PetVisual.RING_COLORS[info.rarity]
	if ring then
		local r = Instance.new("Part")
		r.Name = "RarityRing"
		r.Shape = Enum.PartType.Cylinder
		r.Size = Vector3.new(0.12, size * 0.8, size * 0.8)
		r.CFrame = CFrame.new(model:GetPivot().Position - Vector3.new(0, size / 2 + 0.3, 0))
			* CFrame.Angles(0, 0, math.rad(90))
		r.Color = Color3.fromRGB(ring[1], ring[2], ring[3])
		r.Material = Enum.Material.SmoothPlastic
		r.Transparency = 0.35
		r.Parent = model
	end
	local tag = Instance.new("BillboardGui")
	tag.Name = "PetNameTag"
	tag.Size = UDim2.fromOffset(150, 28)
	tag.StudsOffset = Vector3.new(0, size / 2 + 0.8, 0)
	tag.MaxDistance = PetVisual.NAME_DISTANCE
	tag.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = if ring then Color3.fromRGB(ring[1], ring[2], ring[3]) else Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = L.result(petId)
	label.Parent = tag
	tag.Adornee = main
	tag.Parent = model
	if isOwn then
		local outline = Instance.new("Highlight")
		outline.Name = "PetOutline"
		outline.FillTransparency = 1
		outline.OutlineColor = Color3.new(1, 1, 1)
		outline.OutlineTransparency = 0.3
		outline.DepthMode = Enum.HighlightDepthMode.Occluded
		outline.Parent = model
	end
	setUp(model)
end

local function clearModel(entry: Entry)
	if entry.model then
		entry.model:Destroy()
		entry.model = nil
	end
	entry.state = nil
end

-- (Re)builds the pet after the PetId attribute changed.
local function refresh(entry: Entry)
	local petId = entry.owner:GetAttribute("PetId")
	local id = if type(petId) == "string" and Catalog.isResult(petId) then petId else ""
	local level = buddyLevel(entry.owner, id)
	if id == entry.petId and level == entry.level and (entry.model or entry.building or id == "") then
		return
	end
	entry.level = level
	clearModel(entry)
	entry.petId = id
	entry.token += 1
	entry.building = false
	if id == "" then
		return
	end
	local token = entry.token
	local info = Catalog.Results[id]
	entry.size = if level > 0 then SnowBuddy.sizeFor(level) else PetVisual.sizeFor(info.rarity, info.visual.scale)
	entry.building = true
	task.spawn(function()
		local model = buildModel(id, entry.size)
		-- The player left or changed pet while the meshes loaded: throw this one away.
		if entries[entry.owner] ~= entry or entry.token ~= token then
			if model then
				model:Destroy()
			end
			return
		end
		entry.building = false
		if not model then
			return
		end
		if level > 0 then
			addAccessories(model, level)
		end
		decorate(model, id, entry.owner == player, entry.size)
		model.Name = "Pet_" .. entry.owner.UserId
		model.Parent = folder
		entry.model = model
		entry.state = nil -- placed straight beside the owner on the next frame
	end)
end

local function track(owner: Player)
	local entry: Entry = {
		owner = owner,
		petId = "",
		model = nil,
		size = PetVisual.SIZE,
		state = nil,
		frame = math.random(0, 2),
		pending = 0,
		building = false,
		token = 0,
		level = 0,
		connections = {},
	}
	entries[owner] = entry
	local function onCharacter()
		updateFilter()
		entry.state = nil -- respawned: no flight from the old spot
	end
	table.insert(
		entry.connections,
		owner:GetAttributeChangedSignal("PetId"):Connect(function()
			refresh(entry)
		end)
	)
	table.insert(
		entry.connections,
		owner:GetAttributeChangedSignal("BuddyLevel"):Connect(function()
			refresh(entry) -- a Snow Buddy grew (G18j)
		end)
	)
	table.insert(entry.connections, owner.CharacterAdded:Connect(onCharacter))
	table.insert(
		entry.connections,
		owner.CharacterRemoving:Connect(function()
			task.defer(updateFilter) -- drop the old body from the filter
		end)
	)
	onCharacter()
	refresh(entry)
end

local function untrack(owner: Player)
	local entry = entries[owner]
	if not entry then
		return
	end
	entries[owner] = nil
	entry.token += 1
	for _, c in entry.connections do
		c:Disconnect()
	end
	clearModel(entry)
	task.defer(updateFilter)
end

-- Studio check line for your own pet.
local statDist, statJump, statSince = 0, 0, 0

local function update(entry: Entry, dt: number, now: number, myRoot: BasePart?)
	local model = entry.model
	local character = entry.owner.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model then
		return
	end
	if not root then
		model.Parent = nil -- dead or loading: no pet floating on its own
		entry.state = nil
		return
	end
	local isOwn = entry.owner == player
	local distance = if myRoot then (root.Position - myRoot.Position).Magnitude else 0
	local mode = PetMotion.updateMode(isOwn, distance)
	if mode == "hidden" then
		model.Parent = nil
		entry.state = nil
		return
	end
	model.Parent = folder
	entry.pending += dt
	entry.frame += 1
	if mode == "slow" and entry.frame % PetMotion.SLOW_EVERY ~= 0 then
		return
	end
	local step = math.min(entry.pending, 0.25)
	entry.pending = 0

	local o = PetVisual.OFFSET
	local spot = (root.CFrame * CFrame.new(o[1], o[2], o[3])).Position
	local velocity = root.AssemblyLinearVelocity
	local look = root.CFrame.LookVector
	local target: PetMotion.Target = {
		x = spot.X,
		y = spot.Y - entry.size / 2,
		z = spot.Z,
		ownerX = root.Position.X,
		ownerZ = root.Position.Z,
		speed = Vector2.new(velocity.X, velocity.Z).Magnitude,
		moveYaw = PetMotion.yawOf(look.X, look.Z),
	}
	local hit = workspace:Raycast(Vector3.new(spot.X, root.Position.Y + 2, spot.Z), Vector3.new(0, -30, 0), ray)
	local groundY = if hit then hit.Position.Y else nil
	local before = entry.state
	local state = if before
		then PetMotion.step(before, target, groundY, step, now)
		else PetMotion.new(target, groundY, (entry.owner.UserId % 7) * 0.9)
	entry.state = state
	-- A level-5 Snow Buddy spins and hops now and then (G18j).
	local dance = if entry.level > 0 then SnowBuddy.danceYaw(entry.level, now) else 0
	local hop = if dance > 0 then math.abs(math.sin(dance)) * 0.6 else 0
	model:PivotTo(
		CFrame.new(state.x, state.renderY + entry.size / 2 + hop, state.z) * CFrame.Angles(0, state.yaw + dance, 0)
	)
	if isOwn then
		statDist = math.sqrt((target.x - state.x) ^ 2 + (target.z - state.z) ^ 2)
		if before and not state.teleported then
			statJump = math.max(statJump, PetMotion.moved(before, state))
		end
	end
end

function Pets.start()
	local made = Instance.new("Folder")
	made.Name = "ClientPets"
	made.Parent = workspace
	folder = made
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(untrack)
	for _, other in Players:GetPlayers() do
		track(other)
	end
	local studio = RunService:IsStudio()
	RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		local myCharacter = player.Character
		local myRoot = myCharacter and myCharacter:FindFirstChild("HumanoidRootPart") :: BasePart?
		for _, entry in entries do
			update(entry, dt, now, myRoot)
		end
		if studio and now - statSince >= 2 then
			if entries[player] and entries[player].model then
				print(string.format("[PetMotion] dist=%.2f jump=%.2f", statDist, statJump))
			end
			statSince, statJump = now, 0
		end
	end)
end

return Pets
