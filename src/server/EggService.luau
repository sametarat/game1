--!strict
-- Mystery Eggs in the world (G10k). The server places each player's egg at its hide spot; the
-- egg part carries only the owner, the rarity and the hit count, never what is inside.
-- Only the owner can break it (BreakEgg remote, checked here: owner, distance, rate limit).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EggHunt = require(script.Parent.EggHunt)
local TextFilter = require(script.Parent.TextFilter)
local MapLayout = require(ReplicatedStorage.Shared.MapLayout)
local Shapes3D = require(ReplicatedStorage.Shared.Shapes3D)

local EggService = {}

local RARITY_COLORS = {
	Rare = Color3.fromRGB(70, 150, 255),
	Epic = Color3.fromRGB(180, 90, 255),
}

local folder: Folder? = nil
local eggs: { [Player]: BasePart } = {}

local function getFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local made = Instance.new("Folder")
	made.Name = "MysteryEggs"
	made.Parent = workspace:FindFirstChild("MixWorld") or workspace
	folder = made
	return made
end

function EggService.positionOf(egg: EggHunt.PendingEgg): Vector3
	local x, z = EggHunt.positionOf(egg)
	return Vector3.new(x, MapLayout.ZONE_FLOOR_TOP + 1.9, z)
end

-- Puts (or moves) this player's egg on the map.
function EggService.place(player: Player, egg: EggHunt.PendingEgg, rarity: string)
	EggService.remove(player)
	local part = Instance.new("Part")
	part.Name = "MysteryEgg"
	Shapes3D.makeRound(part, Vector3.new(3, 3.8, 3)) -- egg-shaped, not a sphere
	part.CFrame = CFrame.new(EggService.positionOf(egg))
	part.Color = RARITY_COLORS[rarity] or RARITY_COLORS.Rare
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.CastShadow = false
	part:SetAttribute("OwnerId", player.UserId)
	part:SetAttribute("OwnerName", TextFilter.playerName(player))
	part:SetAttribute("Rarity", rarity)
	part:SetAttribute("Hits", 0)
	part:SetAttribute("SpotKey", EggHunt.spotKey(egg.zone, egg.spot))
	local light = Instance.new("PointLight")
	light.Color = part.Color
	light.Range = 10
	light.Brightness = 1 -- G8: <= 2
	light.Parent = part
	part.Parent = getFolder()
	eggs[player] = part
end

function EggService.remove(player: Player)
	local part = eggs[player]
	if part then
		part:Destroy()
		eggs[player] = nil
	end
end

-- Hide spots taken by eggs on the map (EggHunt.spotKey), optionally ignoring one player's egg.
function EggService.occupied(except: Player?): { [string]: boolean }
	local set = {}
	for owner, part in eggs do
		if owner ~= except then
			local key = part:GetAttribute("SpotKey")
			if type(key) == "string" then
				set[key] = true
			end
		end
	end
	return set
end

function EggService.get(player: Player): BasePart?
	return eggs[player]
end

-- One hit from the owner. Returns true when this hit breaks the egg.
function EggService.hit(player: Player): boolean
	local part = eggs[player]
	if not part then
		return false
	end
	local hits = (part:GetAttribute("Hits") :: number? or 0) + 1
	part:SetAttribute("Hits", hits)
	return hits >= EggHunt.HITS_TO_BREAK
end

return EggService
