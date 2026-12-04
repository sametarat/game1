--!strict
-- How many ingredient spawn points there are. Placement lives in MapLayout (by zone). Pure.

local Config = if script then require(script.Parent.Config) else require("./Config")

local Spawns = {}

-- Number of spawn points for a player count: 2 per player, at least 10.
function Spawns.getTargetCount(playerCount: number): number
	if type(playerCount) ~= "number" or playerCount ~= playerCount or playerCount < 0 then
		playerCount = 0
	end
	return math.max(Config.MIN_SPAWNS, Config.SPAWNS_PER_PLAYER * math.floor(playerCount))
end

return Spawns
