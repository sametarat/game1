--!strict
-- Snow piles and snowballs (G18e), while Winter Mix is on. Builds the piles (Shared.WinterLook)
-- into the event folder and keeps, in server memory only, when each player last took from each
-- pile and how many snowballs they carry. GameService owns the remotes and calls in here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventService = require(script.Parent.EventService)
local Shapes3D = require(ReplicatedStorage.Shared.Shapes3D)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)

local SnowService = {}

local piles: { [number]: { pile: WinterLook.Pile, position: Vector3 } } = {}
local lastTaken: { [Player]: { [number]: number } } = {}
local ammo: { [Player]: number } = {}

local SNOW = Color3.fromRGB(WinterLook.SNOW[1], WinterLook.SNOW[2], WinterLook.SNOW[3])

local function groundY(root: Instance, x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root }
	local hit = workspace:Raycast(Vector3.new(x, 80, z), Vector3.new(0, -120, 0), params)
	return if hit then hit.Position.Y else 0
end

-- A soft snow mound with a smaller lump on top (2 parts, not solid). Its model carries PileId;
-- clients put the "Take snow" prompt on it.
function SnowService.buildPiles(root: Instance, folder: Instance)
	local holder = Instance.new("Folder")
	holder.Name = "SnowPiles"
	table.clear(piles)
	for _, pile in WinterLook.snowPiles() do
		local y = groundY(root, pile.x, pile.z)
		local model = Instance.new("Model")
		model.Name = "SnowPile"
		model:SetAttribute("PileId", pile.id)
		local function mound(name: string, size: Vector3, at: Vector3): Part
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Snow
			p.Color = SNOW
			p.Position = at
			Shapes3D.makeRound(p, size)
			p.Parent = model
			return p
		end
		model.PrimaryPart = mound("Mound", Vector3.new(4.4, 2, 4), Vector3.new(pile.x, y + 0.6, pile.z))
		mound("Lump", Vector3.new(2, 1.3, 2), Vector3.new(pile.x + 0.5, y + 1.5, pile.z - 0.3))
		model.Parent = holder
		piles[pile.id] = { pile = pile, position = Vector3.new(pile.x, y + 1, pile.z) }
	end
	holder.Parent = folder
end

-- The pile with this id while the event is on.
function SnowService.getPile(id: unknown): (WinterLook.Pile?, Vector3?)
	if type(id) ~= "number" then
		return nil, nil
	end
	local entry = piles[id]
	if not entry then
		return nil, nil
	end
	return entry.pile, entry.position
end

-- Takes from a pile if this player's cooldown there is over. Refills the snowballs.
function SnowService.take(player: Player, id: number, now: number): boolean
	local mine = lastTaken[player]
	if not mine then
		mine = {}
		lastTaken[player] = mine
	end
	if not WinterLook.canCollect(mine[id], now) then
		return false
	end
	mine[id] = now
	ammo[player] = WinterLook.MAX_SNOWBALLS
	player:SetAttribute("Snowballs", WinterLook.MAX_SNOWBALLS)
	return true
end

-- Uses one snowball; false when the player has none.
function SnowService.useSnowball(player: Player): boolean
	local n = ammo[player] or 0
	if n <= 0 then
		return false
	end
	ammo[player] = n - 1
	player:SetAttribute("Snowballs", n - 1)
	return true
end

function SnowService.isOn(): boolean
	return EventService.isActive(WinterLook.EVENT)
end

function SnowService.start()
	EventService.onChanged(function(id: string, on: boolean)
		if id ~= WinterLook.EVENT then
			return
		end
		if on then
			local folder = EventService.folder(id)
			local root = folder and folder.Parent and folder.Parent.Parent
			if folder and root then
				SnowService.buildPiles(root, folder)
			end
		else
			table.clear(piles) -- the models went with the event folder
			for player in ammo do
				player:SetAttribute("Snowballs", nil)
			end
			table.clear(ammo)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastTaken[player] = nil
		ammo[player] = nil
	end)
end

return SnowService
