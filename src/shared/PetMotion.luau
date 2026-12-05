--!strict
-- How a pet moves (G14). Pure, tested with Lune: no Roblox types, only numbers, so the same
-- rules run in tests, in the engine test and on every client (Client.Pets draws every player's
-- pet locally, anchored, no physics). Frame-rate independent: smoothing uses
-- alpha = 1 - exp(-k * dt), so 30 and 144 FPS end up in the same place after the same time.
--
-- Coordinates: x/z on the ground plane, y up; yaw in radians around Y, where yaw 0 looks
-- towards -z (Roblox's CFrame.Angles(0, yaw, 0) convention).

local PetMotion = {}

PetMotion.POSITION_K = 10 -- position smoothing (higher = follows tighter)
PetMotion.RISE_K = 20 -- the floor came up (stairs): rise faster so the pet never sinks into it
PetMotion.TURN_K = 8 -- turning
PetMotion.HOVER = 1.75 -- the pet's bottom floats this far above the floor (1.5-2 studs)
PetMotion.MIN_ABOVE_FLOOR = -0.8 -- never lower than this against the floor (studs)
PetMotion.BOB_HEIGHT = 0.25 -- up-and-down amplitude (studs)
PetMotion.BOB_SPEED = 2.2 -- radians per second
PetMotion.STILL_SPEED = 0.5 -- below this (studs/s) the owner counts as standing
PetMotion.TURN_DEADBAND = math.rad(15) -- standing: re-aim at the owner only past this angle
PetMotion.MAX_SPEED = 32 -- studs/s: a sharp turn swings the target, the pet still glides
PetMotion.TELEPORT_DISTANCE = 25 -- further than this from its target: jump straight there
PetMotion.HIDE_DISTANCE = 150 -- other players' pets further than this from you: hidden
PetMotion.SLOW_DISTANCE = 60 -- ...further than this: updated every SLOW_EVERY frames
PetMotion.SLOW_EVERY = 3

export type State = {
	x: number,
	y: number, -- the pet's bottom (smoothed), without the bob
	z: number,
	yaw: number,
	goalYaw: number,
	phase: number, -- bob offset so pets do not bob in step
	renderY: number, -- y + bob: where the bottom is drawn this frame
	teleported: boolean, -- this step jumped straight to the target
}

export type Target = {
	x: number, -- where the pet wants to be (beside the owner)
	y: number, -- its bottom height when no floor was found below
	z: number,
	ownerX: number,
	ownerZ: number,
	speed: number, -- owner's horizontal speed (studs/s)
	moveYaw: number, -- owner's direction of travel (yaw)
}

local function angleDiff(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

-- Yaw that looks from (x1, z1) towards (x2, z2).
function PetMotion.yawTowards(x1: number, z1: number, x2: number, z2: number): number
	return math.atan2(-(x2 - x1), -(z2 - z1))
end

-- Yaw of a horizontal velocity.
function PetMotion.yawOf(vx: number, vz: number): number
	return math.atan2(-vx, -vz)
end

-- Smoothing factor for one step of `dt` seconds.
function PetMotion.alpha(k: number, dt: number): number
	return 1 - math.exp(-k * dt)
end

-- Distance left after `dt` seconds when closing a gap of `gap` studs at speed k * gap, but
-- never faster than maxSpeed. Solved exactly (not per frame), so it does not depend on FPS.
function PetMotion.closeIn(gap: number, k: number, maxSpeed: number, dt: number): number
	local knee = maxSpeed / k -- below this gap the speed limit no longer applies
	if gap > knee then
		local linear = (gap - knee) / maxSpeed
		if dt <= linear then
			return gap - maxSpeed * dt
		end
		return knee * math.exp(-k * (dt - linear))
	end
	return gap * math.exp(-k * dt)
end

-- The bottom height the pet aims for: HOVER above the floor, or the target's own height.
function PetMotion.goalY(target: Target, groundY: number?): number
	return if groundY then groundY + PetMotion.HOVER else target.y
end

function PetMotion.new(target: Target, groundY: number?, phase: number): State
	local y = PetMotion.goalY(target, groundY)
	local yaw = target.moveYaw
	return {
		x = target.x,
		y = y,
		z = target.z,
		yaw = yaw,
		goalYaw = yaw,
		phase = phase,
		renderY = y,
		teleported = true,
	}
end

-- One frame: returns the new state (the old one is not changed).
function PetMotion.step(state: State, target: Target, groundY: number?, dt: number, t: number): State
	local goalY = PetMotion.goalY(target, groundY)
	local dx, dy, dz = target.x - state.x, goalY - state.y, target.z - state.z
	local x, y, z
	local teleported = false
	if math.sqrt(dx * dx + dy * dy + dz * dz) > PetMotion.TELEPORT_DISTANCE then
		-- Respawn or teleport: no flight across the map.
		x, y, z = target.x, goalY, target.z
		teleported = true
	else
		local before = math.sqrt(dx * dx + dz * dz)
		local after = PetMotion.closeIn(before, PetMotion.POSITION_K, PetMotion.MAX_SPEED, dt)
		local keep = if before > 0 then after / before else 0
		local ay = PetMotion.alpha(if dy > 0 then PetMotion.RISE_K else PetMotion.POSITION_K, dt)
		x, y, z = target.x - dx * keep, state.y + dy * ay, target.z - dz * keep
	end
	if groundY then
		y = math.max(y, groundY + PetMotion.MIN_ABOVE_FLOOR)
	end

	-- Walking: face the way the owner goes. Standing: face the owner, but only re-aim past a
	-- dead band, so small shuffles do not make the pet twitch.
	local goalYaw = state.goalYaw
	if target.speed >= PetMotion.STILL_SPEED then
		goalYaw = target.moveYaw
	else
		local toOwner = PetMotion.yawTowards(x, z, target.ownerX, target.ownerZ)
		if math.abs(angleDiff(goalYaw, toOwner)) > PetMotion.TURN_DEADBAND then
			goalYaw = toOwner
		end
	end
	local yaw = if teleported
		then goalYaw
		else state.yaw + angleDiff(state.yaw, goalYaw) * PetMotion.alpha(PetMotion.TURN_K, dt)
	yaw = angleDiff(0, yaw) -- kept in [-pi, pi): no growth when the owner walks in circles

	return {
		x = x,
		y = y,
		z = z,
		yaw = yaw,
		goalYaw = goalYaw,
		phase = state.phase,
		renderY = y + math.sin(t * PetMotion.BOB_SPEED + state.phase) * PetMotion.BOB_HEIGHT,
		teleported = teleported,
	}
end

-- Distance between two drawn positions (for the frame-to-frame jump check).
function PetMotion.moved(a: State, b: State): number
	local dx, dy, dz = b.x - a.x, b.renderY - a.renderY, b.z - a.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Other players' pets: "hidden", "slow" (every SLOW_EVERY frames) or "full".
function PetMotion.updateMode(isOwn: boolean, distance: number): string
	if isOwn then
		return "full"
	elseif distance > PetMotion.HIDE_DISTANCE then
		return "hidden"
	elseif distance > PetMotion.SLOW_DISTANCE then
		return "slow"
	end
	return "full"
end

-- A scripted walk for tests (Lune and the engine test): walk, turn, stand, jump, teleport,
-- climb stairs. Returns owner samples { x, y, z, vx, vz, ground } at `fps`.
function PetMotion.sampleWalk(
	fps: number
): { { x: number, y: number, z: number, vx: number, vz: number, ground: number } }
	local samples = {}
	local x, z, ground = 0, 0, 0
	local dt = 1 / fps
	local function add(vx: number, vz: number, seconds: number, jump: boolean?, stairs: boolean?)
		local frames = math.floor(seconds * fps + 0.5)
		for i = 1, frames do
			x += vx * dt
			z += vz * dt
			if stairs then
				ground = math.floor(i / frames * 6) -- 6 one-stud steps
			end
			local lift = if jump then math.max(0, math.sin(i / frames * math.pi)) * 7 else 0
			table.insert(samples, { x = x, y = ground + 3 + lift, z = z, vx = vx, vz = vz, ground = ground })
		end
	end
	add(0, -16, 2) -- walk forward
	add(16, 0, 1.5) -- sharp right turn
	add(0, 0, 1.5) -- stand
	add(0, 0, 0.8, true) -- jump on the spot
	add(-16, 0, 1, true) -- jump while walking
	x += 200 -- teleport (respawn)
	add(0, 0, 1)
	add(0, -12, 2, false, true) -- climb stairs
	add(0, 0, 1)
	return samples
end

-- The point beside the owner for a pet offset { right, up, back } (studs, root space) when
-- the owner faces `facing` (yaw). The up part is ignored (height comes from the floor).
function PetMotion.besideOwner(ownerX: number, ownerZ: number, facing: number, offset: { number }): (number, number)
	local c, s = math.cos(facing), math.sin(facing)
	return ownerX + offset[1] * c + offset[3] * s, ownerZ - offset[1] * s + offset[3] * c
end

export type Report = {
	maxJump: number, -- largest frame-to-frame move, teleport frames excluded
	teleports: number,
	minAboveFloor: number, -- lowest (bottom - floor) seen
	final: State,
}

-- Runs the pet behind a list of owner samples (see sampleWalk) at `fps`; the owner turns
-- like a Humanoid (fast, but not in one frame).
function PetMotion.simulate(
	samples: { { x: number, y: number, z: number, vx: number, vz: number, ground: number } },
	fps: number,
	offset: { number }
): Report
	local dt = 1 / fps
	local facing = 0
	local state: State? = nil
	local report = { maxJump = 0, teleports = 0, minAboveFloor = math.huge }
	for i, sample in samples do
		local speed = math.sqrt(sample.vx ^ 2 + sample.vz ^ 2)
		if speed >= PetMotion.STILL_SPEED then
			local goal = PetMotion.yawOf(sample.vx, sample.vz)
			facing += angleDiff(facing, goal) * PetMotion.alpha(15, dt)
		end
		local tx, tz = PetMotion.besideOwner(sample.x, sample.z, facing, offset)
		local target: Target = {
			x = tx,
			y = sample.y - 2,
			z = tz,
			ownerX = sample.x,
			ownerZ = sample.z,
			speed = speed,
			moveYaw = facing,
		}
		if not state then
			state = PetMotion.new(target, sample.ground, 0)
		else
			local nextState = PetMotion.step(state, target, sample.ground, dt, i * dt)
			if nextState.teleported then
				report.teleports += 1
			else
				report.maxJump = math.max(report.maxJump, PetMotion.moved(state, nextState))
			end
			state = nextState
		end
		local current = state :: State
		report.minAboveFloor = math.min(report.minAboveFloor, current.renderY - sample.ground)
	end
	return {
		maxJump = report.maxJump,
		teleports = report.teleports,
		minAboveFloor = report.minAboveFloor,
		final = state :: State,
	}
end

return PetMotion
