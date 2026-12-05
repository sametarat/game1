--!strict
-- Builds the Winter Mix teaser (Shared.WinterTeaser): before the event an ice dome with the
-- winter models frozen inside and a countdown sign; at the start the ice cracks and melts
-- (clients play the show from the "Melting" attribute) and a snowy open corner with the sign
-- stays; when the event ends everything is removed. The sign's text is written by each client
-- in its own language (Client.WinterTeaserView) from the attributes "Phase", "StartUtc", "EndUtc".

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventService = require(script.Parent.EventService)
local Events = require(ReplicatedStorage.Shared.Events)
local Models = require(ReplicatedStorage.Shared.Models)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)
local WinterTeaser = require(ReplicatedStorage.Shared.WinterTeaser)

local WinterTeaserService = {}

local ICE = Color3.fromRGB(170, 215, 255)
local SNOW = Color3.fromRGB(WinterLook.SNOW[1], WinterLook.SNOW[2], WinterLook.SNOW[3])
local WOOD = Color3.fromRGB(150, 100, 70)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

local folder: Folder? = nil
local phase: WinterTeaser.Phase? = nil

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- Ground height at (x, z): a downward ray against the map (the teaser itself excluded).
local function groundAt(root: Instance, x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root }
	local hit = workspace:Raycast(Vector3.new(x, 80, z), Vector3.new(0, -160, 0), params)
	return if hit then hit.Position.Y else 0
end

-- The frozen part: dome of ice and the models inside it.
local function buildFrozen(holder: Folder, ground: number)
	local x, z = WinterTeaser.POSITION[1], WinterTeaser.POSITION[2]
	local frozen = Instance.new("Model")
	frozen.Name = "Frozen"
	for _, m in WinterTeaser.MODELS do
		local placed = Models.place(m.id, CFrame.new(x + m.x, ground + 0.4, z + m.z), m.size, frozen, false)
		if placed then
			-- Face the plaza, like the sign.
			placed:PivotTo(CFrame.lookAt(placed:GetPivot().Position, Vector3.new(0, placed:GetPivot().Y, 0)))
		end
	end
	-- The ice: a sphere whose lower half is in the ground (glass you look through, solid).
	local d = WinterTeaser.DOME_RADIUS * 2
	part(frozen, {
		Name = "Ice",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(d, d, d),
		CFrame = CFrame.new(x, ground, z),
		Material = Enum.Material.Glass,
		Color = ICE,
		Transparency = 0.55,
		Reflectance = 0.1,
		CanCollide = true,
	})
	frozen.Parent = holder
end

local function build(root: Instance, holder: Folder)
	local x, z = WinterTeaser.POSITION[1], WinterTeaser.POSITION[2]
	local ground = groundAt(root, x, z)
	local floorSize = WinterTeaser.FLOOR_RADIUS * 2
	part(holder, {
		Name = "SnowFloor",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, floorSize, floorSize),
		CFrame = CFrame.new(x, ground + 0.2, z) * UPRIGHT,
		Material = Enum.Material.Snow,
		Color = SNOW,
		CanCollide = false,
	})
	-- Sign on two posts, facing the plaza; the text is drawn by clients.
	local sx, sz = WinterTeaser.signSpot()
	local sGround = groundAt(root, sx, sz)
	local w, h = WinterTeaser.SIGN_SIZE[1], WinterTeaser.SIGN_SIZE[2]
	local face = CFrame.lookAt(Vector3.new(sx, sGround, sz), Vector3.new(0, sGround, 0))
	for _, side in { -1, 1 } do
		local postHeight = WinterTeaser.SIGN_HEIGHT + h
		part(holder, {
			Name = "Post",
			Size = Vector3.new(0.6, postHeight, 0.6),
			CFrame = face * CFrame.new(side * (w / 2 - 0.6), postHeight / 2, 0.3),
			Material = Enum.Material.Wood,
			Color = WOOD,
			CanCollide = true,
		})
	end
	part(holder, {
		Name = "Sign",
		Size = Vector3.new(w, h, 0.4),
		CFrame = face * CFrame.new(0, WinterTeaser.SIGN_HEIGHT + h / 2, 0),
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(235, 245, 255),
		CanCollide = false,
	})
	return ground
end

local function setPhase(root: Instance, new: WinterTeaser.Phase)
	if new == phase then
		return
	end
	local old = phase
	phase = new
	if new == "gone" then
		if folder then
			folder:Destroy()
			folder = nil
		end
		return
	end
	local holder = folder
	local ground = 0
	if not holder then
		local made = Instance.new("Folder")
		made.Name = "WinterTeaser"
		local event = Events.get(WinterTeaser.EVENT)
		made:SetAttribute("StartUtc", if event then event.startUtc else 0)
		made:SetAttribute("EndUtc", if event then event.endUtc else 0)
		ground = build(root, made)
		made.Parent = root
		folder = made
		holder = made
	else
		local x, z = WinterTeaser.POSITION[1], WinterTeaser.POSITION[2]
		ground = groundAt(root, x, z)
	end
	local h = holder :: Folder
	h:SetAttribute("Phase", new)
	if new == "teaser" then
		if not h:FindFirstChild("Frozen") then
			buildFrozen(h, ground)
		end
	elseif new == "open" then
		local frozen = h:FindFirstChild("Frozen")
		if frozen and old == "teaser" then
			-- The ice cracks and melts on every client, then goes.
			h:SetAttribute("Melting", workspace:GetServerTimeNow())
			task.delay(WinterTeaser.MELT_SECONDS, function()
				if frozen.Parent then
					frozen:Destroy()
				end
			end)
		elseif frozen then
			frozen:Destroy()
		end
	end
end

-- Sets the phase directly (the engine test builds and removes the teaser with it).
function WinterTeaserService.setPhase(root: Instance, new: WinterTeaser.Phase)
	setPhase(root, new)
end

function WinterTeaserService.start(root: Instance)
	local function update()
		setPhase(root, WinterTeaser.phase(os.time(), EventService.isActive(WinterTeaser.EVENT)))
	end
	EventService.onChanged(function(id: string)
		if id == WinterTeaser.EVENT then
			update()
		end
	end)
	update()
	task.spawn(function()
		while true do
			task.wait(60)
			update()
		end
	end)
end

return WinterTeaserService
