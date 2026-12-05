--!strict
-- Server side of the giant discovery billboard: keeps the feed (Shared.DiscoveryFeed) and
-- replicates it as JSON in the screen's "Feed" attribute. Late joiners get it automatically.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local DiscoveryFeed = require(ReplicatedStorage.Shared.DiscoveryFeed)
local TextFilter = require(script.Parent.TextFilter)

local Billboard = {}

local feed = DiscoveryFeed.new()
local screen: BasePart? = nil

local function publish()
	if screen then
		screen:SetAttribute("Feed", HttpService:JSONEncode(DiscoveryFeed.snapshot(feed)))
	end
end

function Billboard.start(screenPart: BasePart)
	screen = screenPart
	publish()
end

-- A first discovery: the player's avatar, name and the result go up on the screen.
function Billboard.addDiscovery(player: Player, resultId: string)
	local info = Catalog.Results[resultId]
	if not info or resultId == Catalog.GLOOP then
		return
	end
	DiscoveryFeed.add(feed, "discovery", player.UserId, TextFilter.playerName(player), resultId, info.rarity)
	publish()
end

-- A mystery egg is out there: shows "??? ... <player> is searching!" (result kept secret).
function Billboard.addHunt(player: Player, rarity: string)
	DiscoveryFeed.add(feed, "hunt", player.UserId, TextFilter.playerName(player), nil, rarity)
	publish()
end

return Billboard
