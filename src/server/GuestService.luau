--!strict
-- Guest entry (G16b, Shared.GuestEntry): twice a second, works out which locked zones each
-- player may walk into because a friend with that zone open stands nearby, and publishes them
-- as the player attribute "GuestZones" (the client opens its own gate for them). Walls are
-- drawn by the client; what the server enforces is unchanged: no collecting, buying or eggs
-- in a zone the player has not opened (GameService answers "ZoneGuest" to a guest).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local FriendService = require(script.Parent.FriendService)
local GuestEntry = require(ReplicatedStorage.Shared.GuestEntry)

local GuestService = {}

local CHECK_SECONDS = 0.5
local guests: { [Player]: { [string]: boolean } } = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Roblox friends, or the player `a` followed into this server (Player.FollowUserId).
local function isFriend(a: Player, b: Player): boolean
	return a.FollowUserId == b.UserId or b.FollowUserId == a.UserId or FriendService.areFriends(a, b)
end

local function check()
	local list = Players:GetPlayers()
	for _, player in list do
		local data = DataService.getData(player)
		local root = rootOf(player)
		local set: { [string]: boolean } = {}
		if data and root and #list > 1 then
			local others: { GuestEntry.Other } = {}
			for _, other in list do
				local otherData = if other ~= player then DataService.getData(other) else nil
				local otherRoot = if otherData then rootOf(other) else nil
				if otherData and otherRoot and isFriend(player, other) then
					table.insert(others, {
						x = otherRoot.Position.X,
						z = otherRoot.Position.Z,
						unlocked = otherData.progress.unlockedZones,
						friend = true,
					})
				end
			end
			set =
				GuestEntry.zones(data.progress.unlockedZones, root.Position.X, root.Position.Z, others, guests[player])
		end
		if player.Parent then
			guests[player] = set
			local text = GuestEntry.encode(set)
			if player:GetAttribute("GuestZones") ~= text then
				player:SetAttribute("GuestZones", text)
			end
		end
	end
end

-- Is `player` a guest in `zone` right now?
function GuestService.isGuest(player: Player, zone: string): boolean
	local set = guests[player]
	return set ~= nil and set[zone] == true
end

function GuestService.start()
	Players.PlayerRemoving:Connect(function(player)
		guests[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			local ok, err = pcall(function()
				check()
			end)
			if not ok then
				warn("[Guest] check failed: " .. tostring(err))
			end
		end
	end)
end

return GuestService
