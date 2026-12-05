--!strict
-- Server entry point. Order matters: remotes and world exist before player data starts loading.

local AssetAudit = require(script.AssetAudit)
local DataService = require(script.DataService)
local GameService = require(script.GameService)
local SecretService = require(script.SecretService)
local SpawnAudit = require(script.SpawnAudit)
local SpawnService = require(script.SpawnService)
local World = require(script.World)

-- Wrong asset ids in hand-placed or Studio models are cleared before anything is cloned.
AssetAudit.run()
AssetAudit.meshReport() -- which Studio model needs which mesh (docs/ASSETS.md)
World.start()
SpawnAudit.run() -- only MixWorld.PlayerSpawn may spawn players
SecretService.start(World.getRoot())
-- The loading screen (ReplicatedFirst) waits for this before preloading the map.
World.getRoot():SetAttribute("Ready", true)
SpawnService.start()
GameService.start()
DataService.start()
