--!strict
-- Server side of the giant discovery billboard: keeps the feed (Shared.DiscoveryFeed) and
-- replicates it as JSON in the screen's "Feed" attribute. Late joiners get it automatically.
-- Only event data goes out (names, ids, counts); clients build the texts (Shared.BillboardPages).
-- Discoveries go out at once; mix updates at most twice a second (several mixes merge into one).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BillboardPages = require(ReplicatedStorage.Shared.BillboardPages)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local DiscoveryFeed = require(ReplicatedStorage.Shared.DiscoveryFeed)
local RecipeBook = require(script.Parent.RecipeBook)
local TextFilter = require(script.Parent.TextFilter)

local Billboard = {}

local feed = DiscoveryFeed.new()
local screen: BasePart? = nil
local lastPublish = -math.huge
local scheduled = false

local function publish()
	lastPublish = os.clock()
	if screen then
		screen:SetAttribute("Feed", HttpService:JSONEncode(DiscoveryFeed.snapshot(feed, RecipeBook.getRecipeCount())))
	end
end

local function publishSoon()
	if scheduled then
		return -- already on its way: this change goes out with it
	end
	local wait = BillboardPages.publishDelay(lastPublish, os.clock())
	if wait <= 0 then
		publish()
		return
	end
	scheduled = true
	task.delay(wait, function()
		scheduled = false
		publish()
	end)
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

-- A player opened a zone (G16): "<player> opened Volcano!".
function Billboard.addUnlock(player: Player, zone: string)
	DiscoveryFeed.add(feed, "unlock", player.UserId, TextFilter.playerName(player), nil, "Rare", zone)
	publish()
end

-- An Epic creature given to Kar Dede (G18i): "Ayşe gave Kar Dede a Frost Dragon!". Yields.
function Billboard.addGift(player: Player, resultId: string)
	DiscoveryFeed.add(feed, "gift", player.UserId, TextFilter.playerName(player), resultId, "Epic")
	publish()
end

-- Kar Dede grew to a new height (G18j): a whole-server moment, no player name.
function Billboard.addSnowman(step: number)
	DiscoveryFeed.add(feed, "snowman", 0, "", nil, "Epic", nil, tostring(step))
	publish()
end

-- The community tree reached a stage (G18c): a whole-server moment, no player name.
function Billboard.addTree(stage: string)
	DiscoveryFeed.add(feed, "tree", 0, "", nil, "Epic", nil, stage)
	publish()
end

-- A finished mix (resultId nil for a Mystery Egg, whose result stays secret).
function Billboard.addMix(player: Player, a: string, b: string, resultId: string?, first: boolean)
	local key = Catalog.makeKey(a, b)
	local recipeKey = if resultId ~= Catalog.GLOOP and key and RecipeBook.isRecipeKey(key) then key else nil
	DiscoveryFeed.addMix(feed, TextFilter.playerName(player), a, b, resultId, first, recipeKey)
	publishSoon()
end

return Billboard
