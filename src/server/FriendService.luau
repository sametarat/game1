--!strict
-- Playing with a friend (G18g): every CHECK_SECONDS, finds Roblox friends in this server and
-- gives both the small XP bonus when Shared.FriendBonus says it is due. Friendship answers are
-- cached per pair (Player:IsFriendsWithAsync yields and may fail: a failure counts as "not friends").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local FriendBonus = require(ReplicatedStorage.Shared.FriendBonus)
local PlayerData = require(script.Parent.PlayerData)

local FriendService = {}

local CHECK_SECONDS = 30

local friendCache: { [string]: boolean } = {}
local since: { [Player]: { [number]: number } } = {}

local function pairKey(a: number, b: number): string
	return if a < b then a .. ":" .. b else b .. ":" .. a
end

-- Cached; yields the first time a pair is asked (Server.GuestService uses it too).
function FriendService.areFriends(a: Player, b: Player): boolean
	local key = pairKey(a.UserId, b.UserId)
	local known = friendCache[key]
	if known ~= nil then
		return known
	end
	local ok, result = pcall(function()
		return a:IsFriendsWithAsync(b.UserId)
	end)
	local friends = ok and result == true
	if ok then
		friendCache[key] = friends -- a failed call is asked again next time
	end
	return friends
end

local function check(giveXp: (Player, number) -> ())
	local list = Players:GetPlayers()
	local now = os.time()
	for _, player in list do
		local here = {}
		for _, other in list do
			if other ~= player and other.Parent and FriendService.areFriends(player, other) then
				table.insert(here, other.UserId)
			end
		end
		local mine = since[player] or {}
		since[player] = mine
		FriendBonus.track(mine, here, now)
		local data = DataService.getData(player)
		if data and player.Parent and PlayerData.takeFriendBonus(data, mine, now) then
			print(("[Friends] user %d played with a friend: +%d XP"):format(player.UserId, FriendBonus.XP))
			giveXp(player, FriendBonus.XP)
		end
	end
end

-- `giveXp` gives XP with a notice (GameService.giveGift; passed in to avoid a require cycle).
function FriendService.start(giveXp: (Player, number) -> ())
	Players.PlayerRemoving:Connect(function(player)
		since[player] = nil
		for key in friendCache do
			local id = tostring(player.UserId)
			local a = string.match(key, "^(%d+):")
			local b = string.match(key, ":(%d+)$")
			if a == id or b == id then
				friendCache[key] = nil
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			local ok, err = pcall(function()
				check(giveXp)
			end)
			if not ok then
				warn("[Friends] check failed: " .. tostring(err))
			end
		end
	end)
end

return FriendService
