--!strict
-- When and how loud the Mystery Egg hint ping plays (user feedback 2026-12-05: it rang non-stop,
-- far away too). Pure, tested with Lune; Client.EggHunt asks it before every ping.
--   * only within RANGE studs of the egg (further away the arrow and light pillar are enough);
--   * at most once every MIN_GAP seconds, a little louder when close, never above MAX_VOLUME;
--   * silent while a menu or panel is open;
--   * WINDOW seconds after the egg landed, then quiet until the player comes into range again.
-- The sound is in the SFX group, so the Effects slider in Settings scales it.

local EggHint = {}

EggHint.RANGE = 60
EggHint.MIN_GAP = 0.7
EggHint.MAX_GAP = 1.8
EggHint.MIN_VOLUME = 0.25
EggHint.MAX_VOLUME = 0.6
EggHint.WINDOW = 45
EggHint.IDLE_CHECK = 0.5 -- seconds between checks while silent

export type State = { windowStart: number, wasInRange: boolean }

function EggHint.new(now: number): State
	return { windowStart = now, wasInRange = false }
end

-- (play now?, volume, seconds until the next check).
function EggHint.step(state: State, distance: number, now: number, quiet: boolean): (boolean, number, number)
	local inRange = distance <= EggHint.RANGE
	-- Coming into range after the window ran out starts a new window.
	if inRange and not state.wasInRange and now - state.windowStart >= EggHint.WINDOW then
		state.windowStart = now
	end
	state.wasInRange = inRange
	if quiet or not inRange or now - state.windowStart >= EggHint.WINDOW then
		return false, 0, EggHint.IDLE_CHECK
	end
	local closeness = 1 - math.clamp(distance / EggHint.RANGE, 0, 1)
	local volume = EggHint.MIN_VOLUME + (EggHint.MAX_VOLUME - EggHint.MIN_VOLUME) * closeness
	local gap = EggHint.MIN_GAP + (EggHint.MAX_GAP - EggHint.MIN_GAP) * (1 - closeness)
	return true, volume, gap
end

return EggHint
