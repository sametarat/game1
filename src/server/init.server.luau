--!strict
-- Server entry point. Order matters: remotes and world exist before player data starts loading.

local AssetAudit = require(script.AssetAudit)
local DailyGiftService = require(script.DailyGiftService)
local DataService = require(script.DataService)
local EventService = require(script.EventService)
local Products = require(game:GetService("ReplicatedStorage").Shared.Products)
local FriendService = require(script.FriendService)
local GuestService = require(script.GuestService)
local KarDedeGrowthService = require(script.KarDedeGrowthService)
local SleighService = require(script.SleighService)
local KarDedeGrowth = require(game:GetService("ReplicatedStorage").Shared.KarDedeGrowth)
local GameService = require(script.GameService)
local SecretService = require(script.SecretService)
local SpawnAudit = require(script.SpawnAudit)
local SnowService = require(script.SnowService)
local SpawnService = require(script.SpawnService)
local TreeService = require(script.TreeService)
local WinterDecor = require(script.WinterDecor)
local WinterTeaserService = require(script.WinterTeaserService)
local World = require(script.World)

-- Wrong asset ids in hand-placed or Studio models are cleared before anything is cloned.
AssetAudit.run()
AssetAudit.meshReport() -- which Studio model needs which mesh (docs/ASSETS.md)
World.start()
SpawnAudit.run() -- only MixWorld.PlayerSpawn may spawn players
SecretService.start(World.getRoot())
EventService.start(World.getRoot()) -- timed events (G18a): attributes + MixWorld.Events
WinterDecor.start(World.getRoot()) -- Winter Mix look (G18b), only while the event is on
WinterTeaserService.start(World.getRoot()) -- the frozen teaser before Winter Mix, melts at the start
TreeService.start(World.getRoot()) -- the giant community tree (G18c)
TreeService.setGiftGiver(GameService.giveGift)
-- Event sets (G18f, the Frost set) are on sale only while their event runs.
EventService.onChanged(Products.setEventActive)
SnowService.start() -- snow piles and snowballs (G18e)
SleighService.start(World.getRoot()) -- reindeer and the flying sleigh (G18k)
KarDedeGrowthService.start(GameService.giveKarDedeStep, GameService.karDedeGrew) -- Kar Dede grows (G18j)
GuestService.start() -- guest entry near a friend (G16b)
FriendService.start(function(player: Player, xp: number) -- playing with a friend (G18g)
	GameService.giveGift(player, 0, xp, "FriendBonus")
end)
DailyGiftService.start(World.getRoot(), KarDedeGrowth.SCALES[1]) -- gift box, or Kar Dede in winter (G18d)
-- The loading screen (ReplicatedFirst) waits for this before preloading the map.
World.getRoot():SetAttribute("Ready", true)
SpawnService.start()
GameService.start()
DataService.start()
