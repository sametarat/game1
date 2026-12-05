--!strict
-- Player text shown to other players goes through Roblox's text filter first
-- (docs/mix-efektleri-tasarim.md 0.3). Today the only such text is the player's display name
-- (announcements, billboard, egg labels); any future player-written text (e.g. naming a pet)
-- must use TextFilter.forBroadcast too. Fails closed: if filtering fails, a neutral word is
-- shown instead, never the unfiltered text.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local ContentPolicy = require(ReplicatedStorage.Shared.ContentPolicy)

local TextFilter = {}

local names: { [Player]: string } = {}

-- Filters `text` written by `fromUserId` for showing to everyone. Yields.
function TextFilter.forBroadcast(text: string, fromUserId: number): string
	local ok, filtered = pcall(function()
		local result = TextService:FilterStringAsync(text, fromUserId, Enum.TextFilterContext.PublicChat)
		return result:GetNonChatStringForBroadcastAsync()
	end)
	return ContentPolicy.safeText(ok, filtered)
end

-- The player's display name, filtered once per session (cached). Yields the first time.
function TextFilter.playerName(player: Player): string
	local cached = names[player]
	if cached then
		return cached
	end
	local name = TextFilter.forBroadcast(player.DisplayName, player.UserId)
	if player.Parent then
		names[player] = name
	end
	return name
end

Players.PlayerRemoving:Connect(function(player)
	names[player] = nil
end)

return TextFilter
