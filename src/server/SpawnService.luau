--!strict
-- Moves a freshly spawned character to a free spot around the spawn point (Shared.SpawnSpread),
-- facing the cauldron, so players who join together never land inside each other.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.MapLayout)
local SpawnSpread = require(ReplicatedStorage.Shared.SpawnSpread)

local SpawnService = {}

-- Characters farther than this from the spawn centre did not spawn there (e.g. respawned
-- elsewhere later); they are left alone.
local SPAWN_CHECK_RADIUS = 10

local function centre(): Vector3
	return Vector3.new(MapLayout.PLAYER_SPAWN[1], 0, MapLayout.PLAYER_SPAWN[2])
end

local function placeCharacter(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not root then
		return
	end
	local c = centre()
	local here = root.Position
	if Vector3.new(here.X - c.X, 0, here.Z - c.Z).Magnitude > SPAWN_CHECK_RADIUS then
		return
	end
	-- Other players standing on the spawn right now.
	local others = {}
	for _, other in Players:GetPlayers() do
		local otherRoot = other ~= player and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if otherRoot and otherRoot:IsA("BasePart") then
			local p = otherRoot.Position
			if Vector3.new(p.X - c.X, 0, p.Z - c.Z).Magnitude <= SPAWN_CHECK_RADIUS then
				table.insert(others, { p.X - c.X, p.Z - c.Z })
			end
		end
	end
	local slot = SpawnSpread.choose(others)
	local at = Vector3.new(c.X + slot[1], here.Y, c.Z + slot[2])
	character:PivotTo(CFrame.lookAt(at, Vector3.new(0, here.Y, 0)))
end

function SpawnService.start()
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			placeCharacter(player, character)
		end)
		if player.Character then
			task.spawn(placeCharacter, player, player.Character)
		end
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
end

return SpawnService
