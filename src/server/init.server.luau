--!strict
-- Server entry point. Order matters: remotes and world exist before player data starts loading.

local DataService = require(script.DataService)
local GameService = require(script.GameService)
local World = require(script.World)

World.start()
GameService.start()
DataService.start()
