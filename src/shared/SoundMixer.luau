--!strict
-- Rules that keep the game's sound balanced (G14c). Pure, tested with Lune; Client.Sfx applies
-- them. Nothing here plays a sound.
--   * Categories and their target loudness (rarity hits loudest, ambience furthest back).
--   * Gain: a per-key normalisation factor from a measurement (Client.SoundMeter, Studio only).
--   * Voices: at most MAX_VOICES at once; when full, the lowest-priority (oldest) one stops.
--   * Ambience: only the dominant zone is heard; the change fades over 1.5 s.
--   * Other players' equipment: only within 20 studs, at half volume.
--   * Trail: a short, quiet whoosh when you start running, at most every 3 s.

local SoundMixer = {}

SoundMixer.MAX_VOICES = 12

-- Highest first: rarity > mix > equipment > ingredient > UI > ambience. Rewards, coins and the
-- purchase belong with the mix moment.
SoundMixer.PRIORITY = {
	rarity = 6,
	mix = 5,
	reward = 5,
	equipment = 4,
	ingredient = 3,
	ui = 2,
	ambience = 1,
} :: { [string]: number }

-- Target average PlaybackLoudness (0-1000) after gain, per category; the meter suggests the gain
-- that lands a sound there. Order (loud to quiet): rarity > reward/coin > mix > ingredient >
-- equipment > UI > ambience.
SoundMixer.TARGET = {
	rarity = 220,
	reward = 190,
	mix = 160,
	ingredient = 140,
	equipment = 120,
	ui = 90,
	ambience = 40,
} :: { [string]: number }

SoundMixer.GAIN_RANGE = { 0.25, 3 }
SoundMixer.OTHER_PLAYER = { distance = 20, factor = 0.5 }
SoundMixer.TRAIL_WHOOSH_GAP = 3
SoundMixer.MUSICAL_AMBIENCE_FACTOR = 0.5 -- ambience with a melody: half the ambience level

-- Category of a catalog key.
function SoundMixer.category(key: string): string
	local head = string.match(key, "^([^%.]+)") or key
	if head == "rarity" then
		return "rarity"
	elseif head == "ambience" or head == "music" then
		return "ambience"
	elseif head == "ui" then
		return "ui"
	elseif head == "equip" then
		return "equipment"
	elseif head == "ingredient" or head == "secret" then
		return "ingredient"
	elseif head == "coin" or head == "purchase" or head == "discovery" or head == "jingle" or head == "billboard" then
		return "reward"
	end
	return "mix" -- mix.*, gloop, crowd, egg.*, pet.*
end

function SoundMixer.priority(key: string): number
	return SoundMixer.PRIORITY[SoundMixer.category(key)]
end

-- Gain that brings a sound measured at `average` loudness (while playing with `currentGain`)
-- to its category's target.
function SoundMixer.suggestGain(key: string, average: number, currentGain: number?): number
	local now = currentGain or 1
	if average <= 0 then
		return now
	end
	local target = SoundMixer.TARGET[SoundMixer.category(key)]
	local gain = math.clamp(now * target / average, SoundMixer.GAIN_RANGE[1], SoundMixer.GAIN_RANGE[2])
	return math.floor(gain * 100 + 0.5) / 100
end

export type Voice = { key: string, priority: number, started: number }

-- May a new sound play while `voices` are playing? Returns (true, nil) when there is room,
-- (true, index) when voices[index] must stop to make room, (false, nil) when every playing
-- sound matters more than the new one.
function SoundMixer.admit(voices: { Voice }, key: string): (boolean, number?)
	if #voices < SoundMixer.MAX_VOICES then
		return true, nil
	end
	local new = SoundMixer.priority(key)
	local victim: number? = nil
	for i, v in voices do
		if not victim then
			victim = i
		else
			local best = voices[victim]
			if v.priority < best.priority or (v.priority == best.priority and v.started < best.started) then
				victim = i
			end
		end
	end
	if victim and voices[victim].priority <= new then
		return true, victim
	end
	return false, nil
end

-- Ambience levels from the sky blend weights: only the strongest zone plays (one ambience at a
-- time, never several 3D loops on top of each other). Ties go to the first name.
function SoundMixer.ambienceLevels(weights: { [string]: number }): { [string]: number }
	local best, bestWeight = nil, 0
	local names = {}
	for name in weights do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		if weights[name] > bestWeight then
			best, bestWeight = name, weights[name]
		end
	end
	local levels = {}
	for _, name in names do
		levels[name] = if name == best then 1 else 0
	end
	return levels
end

-- The everywhere children bed ("ambience.children.bed"): full outside, half while the zone
-- you are in (the strongest weight) has its own strong ambience, so that one comes forward.
SoundMixer.CHILDREN_BED_DUCK = { Ocean = true, Volcano = true, SlimeLab = true } :: { [string]: boolean }
function SoundMixer.childrenBed(levels: { [string]: number }): number
	for zone, level in levels do
		if level > 0 and SoundMixer.CHILDREN_BED_DUCK[zone] then
			return 0.5
		end
	end
	return 1
end

-- Volume factor for a sound caused by another player's equipment at `distance` studs.
function SoundMixer.otherPlayerFactor(distance: number): number
	if distance > SoundMixer.OTHER_PLAYER.distance then
		return 0
	end
	return SoundMixer.OTHER_PLAYER.factor
end

-- The trail whoosh: only when running starts, and not again within TRAIL_WHOOSH_GAP seconds.
function SoundMixer.trailWhoosh(wasRunning: boolean, running: boolean, lastAt: number, now: number): boolean
	return running and not wasRunning and now - lastAt >= SoundMixer.TRAIL_WHOOSH_GAP
end

-- The cauldron burst: a worn Mix Effect replaces the normal one (never both at once).
function SoundMixer.burstKey(mixEffect: string?): string
	return if type(mixEffect) == "string" and mixEffect ~= "" then "mix.effect" else "mix.explode"
end

-- Where a looping sound starts (seconds), from a 0-1 roll: anywhere in the first 80 %, so
-- loops on several clients and restarts never line up their seam.
function SoundMixer.loopStart(length: number, roll: number): number
	if length <= 0 then
		return 0
	end
	return math.clamp(roll, 0, 1) * length * 0.8
end

return SoundMixer
