--!strict
-- Simple teleport / speed check for interactive actions (collect, buy, brew). Pure.
-- The server remembers where and when the player's last action happened; if the player moved
-- much faster than they can walk between two actions, the new action is rejected.

local MovementCheck = {}

MovementCheck.SPEED_MULTIPLIER = 3 -- allowed speed = 3x WalkSpeed
MovementCheck.SLACK_STUDS = 12 -- extra distance for latency and jumping

export type Record = { x: number, z: number, t: number }

-- Horizontal distance only, so falling or jumping never counts as teleporting.
function MovementCheck.isPlausible(previous: Record?, x: number, z: number, t: number, walkSpeed: number): boolean
	if not previous then
		return true
	end
	if x ~= x or z ~= z then
		return false -- NaN position
	end
	local speed = if walkSpeed == walkSpeed and walkSpeed > 0 then walkSpeed else 16
	local dt = math.max(0, t - previous.t)
	local dx, dz = x - previous.x, z - previous.z
	local distance = math.sqrt(dx * dx + dz * dz)
	return distance <= speed * MovementCheck.SPEED_MULTIPLIER * dt + MovementCheck.SLACK_STUDS
end

return MovementCheck
