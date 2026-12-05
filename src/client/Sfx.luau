--!strict
-- Plays every sound by key from Shared.SoundCatalog (G10j). Four groups (Music, SFX, UI,
-- Ambience) driven by the player's three sliders (Music, Ambience, Effects), under a Master group with a compressor so big
-- moments never blast. Each play gets a random variation and +/-5 % pitch; the same key cannot
-- spam (cooldown). Keys without a chosen id are skipped silently (one warning in Studio).

local ContentProvider = game:GetService("ContentProvider")
local HapticService = game:GetService("HapticService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local SoundCatalog = require(ReplicatedStorage.Shared.SoundCatalog)
local SoundMixer = require(ReplicatedStorage.Shared.SoundMixer)

local Sfx = {}

export type PlayOptions = {
	pitch: number?, -- multiplies the random pitch (e.g. a rising countdown)
	volume: number?, -- multiplies the base volume
	at: (BasePart | Vector3)?, -- 3D position for spatial sounds
	otherDistance: number?, -- caused by another player's equipment this far away (20 studs, half volume)
	rollOff: { number }?, -- spatial: {min, max} distance (default 10-120)
}

local groups: { [string]: SoundGroup } = {}
local cooldowns = SoundCatalog.newCooldowns()
local loops: { [string]: Sound } = {}
local started = false
local settings = SoundCatalog.sanitizeVolumes(nil) -- the player's sliders
local duckUntil = 0 -- music and ambience are ducked until this os.clock() time
local failed: { [string]: boolean } = {} -- keys whose id did not load (SoundCatalog.FALLBACK used)
local playing: { [string]: { [Sound]: boolean } } = {} -- one-shot sounds still playing, per key
-- Voices now playing (one-shots), for the MAX_VOICES limit (SoundMixer.admit).
local voices: { SoundMixer.Voice & { sound: Sound } } = {}

-- The id to play for `key`: its own, or its fallback when the own id failed to load.
local function pick(key: string, rollId: number, rollPitch: number): (string?, number)
	local id, pitch = SoundCatalog.choose(key, rollId, rollPitch)
	if failed[key] and SoundCatalog.FALLBACK[key] then
		id = SoundCatalog.FALLBACK[key]
	end
	return id, pitch
end

local function ensureStarted()
	if started then
		return
	end
	started = true
	local master = Instance.new("SoundGroup")
	master.Name = "Master"
	master.Volume = 1
	local compressor = Instance.new("CompressorSoundEffect")
	compressor.Threshold = -14
	compressor.Ratio = 4
	compressor.Attack = 0.01
	compressor.Release = 0.25
	compressor.Parent = master
	master.Parent = SoundService
	for _, name in SoundCatalog.GROUPS do
		local group = Instance.new("SoundGroup")
		group.Name = name
		group.Volume = SoundCatalog.groupVolume(name, settings, false)
		group.Parent = master
		groups[name] = group
		-- The glue (G14d): one small room and one gentle EQ for every effect and UI sound.
		if SoundCatalog.GLUE.groups[name] then
			local reverb = Instance.new("ReverbSoundEffect")
			for prop, value in SoundCatalog.GLUE.reverb do
				(reverb :: any)[prop] = value
			end
			reverb.Priority = 1
			reverb.Parent = group
			local eq = Instance.new("EqualizerSoundEffect")
			for prop, value in SoundCatalog.GLUE.eq do
				(eq :: any)[prop] = value
			end
			eq.Priority = 2
			eq.Parent = group
		end
		-- Low cut for the real winter and ambience recordings (G18l).
		if SoundCatalog.LOW_CUT.groups[name] then
			local cut = Instance.new("EqualizerSoundEffect")
			cut.Name = "LowCut"
			for prop, value in SoundCatalog.LOW_CUT.eq do
				(cut :: any)[prop] = value
			end
			cut.Priority = 3
			cut.Parent = group
		end
	end
	-- Check once that sounds with a fallback load; if not, the fallback plays instead.
	task.spawn(function()
		for key in SoundCatalog.FALLBACK do
			local id = SoundCatalog.choose(key, 0, 0.5)
			if id then
				pcall(function()
					ContentProvider:PreloadAsync({ id }, function(_, status)
						if status ~= Enum.AssetFetchStatus.Success then
							failed[key] = true
						end
					end)
				end)
			end
		end
	end)
	if RunService:IsStudio() then
		local missing = SoundCatalog.missing()
		if #missing > 0 then
			warn(
				string.format(
					"[Sfx] %d sounds have no asset id yet (see docs/SES.md): %s",
					#missing,
					table.concat(missing, ", ")
				)
			)
		end
	end
end

-- Sets every group to its slider value (times the duck level while ducked), fading over `seconds`.
local function applyGroups(seconds: number)
	local ducked = SoundCatalog.isDucked(duckUntil, os.clock())
	for name, group in groups do
		local volume = SoundCatalog.groupVolume(name, settings, ducked)
		if seconds <= 0 then
			group.Volume = volume
		else
			TweenService:Create(group, TweenInfo.new(seconds), { Volume = volume }):Play()
		end
	end
end

-- Applies the saved sliders (Music, Ambience, Effects; 0-1 each).
function Sfx.setVolumes(volumes: { [string]: number }?)
	ensureStarted()
	settings = SoundCatalog.sanitizeVolumes(volumes)
	applyGroups(0)
end

local function makeSound(key: string, entry: SoundCatalog.Entry, id: string, pitch: number, volume: number): Sound
	local sound = Instance.new("Sound")
	sound.Name = key
	sound.SoundId = id
	sound.Volume = entry.volume * entry.gain * volume
	sound.PlaybackSpeed = pitch
	sound.Looped = entry.loop
	sound.SoundGroup = groups[entry.group]
	return sound
end

function Sfx.play(key: string, options: PlayOptions?)
	ensureStarted()
	local entry = SoundCatalog.get(key)
	if not entry then
		return
	end
	if not SoundCatalog.canPlay(cooldowns, key, os.clock()) then
		return
	end
	local id, pitch = pick(key, math.random(), math.random())
	if not id then
		return
	end
	local opts: PlayOptions = options or {}
	local volume = opts.volume or 1
	if opts.otherDistance then
		volume *= SoundMixer.otherPlayerFactor(opts.otherDistance)
		if volume <= 0 then
			return
		end
	end
	-- Voice limit: the least important sound gives way, or this one is skipped.
	local room, victim = SoundMixer.admit(voices, key)
	if not room then
		return
	end
	if victim then
		local v = table.remove(voices, victim)
		if v then
			v.sound:Stop()
		end
	end
	-- Studio recordings marked tonal keep their exact pitch (G16c).
	local sound = makeSound(key, entry, id, if entry.tonal then 1 else pitch * (opts.pitch or 1), volume)
	-- Long recordings play only their region, with a short soft fade at the end.
	local region = SoundCatalog.region(key)
	if region then
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(0, region)
		local fadeAt = math.max(0, region - SoundCatalog.FADE_OUT) / math.max(sound.PlaybackSpeed, 0.01)
		task.delay(fadeAt, function()
			if sound.Parent then
				TweenService:Create(sound, TweenInfo.new(SoundCatalog.FADE_OUT), { Volume = 0 }):Play()
			end
		end)
	end
	local holder: Instance? = nil
	local at = opts.at
	if entry.spatial and at then
		if typeof(at) == "Vector3" then
			local attachment = Instance.new("Attachment")
			attachment.WorldPosition = at
			attachment.Parent = workspace.Terrain
			holder = attachment
		else
			holder = at
		end
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		local roll = opts.rollOff or { 10, 120 }
		sound.RollOffMinDistance = roll[1]
		sound.RollOffMaxDistance = roll[2]
	end
	sound.Parent = holder or SoundService
	sound:Play()
	local set = playing[key] or {}
	playing[key] = set
	set[sound] = true
	local voice = { key = key, priority = SoundMixer.priority(key), started = os.clock(), sound = sound }
	table.insert(voices, voice)
	local done = false
	local function cleanup()
		if done then
			return
		end
		done = true
		set[sound] = nil
		local index = table.find(voices, voice)
		if index then
			table.remove(voices, index)
		end
		sound:Destroy()
		if holder and holder:IsA("Attachment") then
			holder:Destroy()
		end
	end
	sound.Ended:Once(cleanup)
	sound.Stopped:Once(cleanup)
	-- Its holder (an egg, a part) may be destroyed mid-sound: Ended never fires then, so the
	-- voice must still be freed (else the 12-voice list fills with ghosts).
	sound.Destroying:Once(cleanup)
	task.delay(12, cleanup)
end

-- Stops every playing copy of a one-shot sound with a short fade (e.g. the drum roll when the
-- result opens).
function Sfx.stop(key: string)
	local set = playing[key]
	if not set then
		return
	end
	for sound in set do
		set[sound] = nil
		local fade = TweenService:Create(sound, TweenInfo.new(0.12), { Volume = 0 })
		fade.Completed:Once(function()
			sound:Stop()
		end)
		fade:Play()
	end
end

-- Coin sound that fits the amount (a fuller shower for big rewards).
function Sfx.coin(amount: number)
	Sfx.play(SoundCatalog.coinKey(amount))
end

-- Starts (once) a looping sound and fades it to `level` (0-1 of its base volume) in the
-- ambience fade time (or `fadeSeconds`).
function Sfx.loop(key: string, level: number, fadeSeconds: number?)
	ensureStarted()
	local entry = SoundCatalog.get(key)
	if not entry then
		return
	end
	local sound = loops[key]
	if not sound then
		local id = pick(key, math.random(), 0.5)
		if not id then
			return
		end
		local made = makeSound(key, entry, id, SoundCatalog.LOOP_SPEED[key] or 1, 0)
		-- Ambience is 2D now (G14c): only the zone you are in plays (SoundMixer.ambienceLevels),
		-- so several 3D loops never pile up.
		made.Looped = true
		made.Parent = SoundService
		made:Play()
		-- Start somewhere random in the loop, so the seam is not heard at the same moment.
		task.spawn(function()
			local waited = 0
			while not made.IsLoaded and waited < 10 do -- an id that never loads: give up
				waited += task.wait(0.25)
			end
			if made.IsLoaded and made.Parent then
				made.TimePosition = SoundMixer.loopStart(made.TimeLength, math.random())
			end
		end)
		loops[key] = made
		sound = made
	end
	local fade = TweenService:Create(
		sound,
		TweenInfo.new(fadeSeconds or SoundCatalog.AMBIENCE.fadeSeconds),
		{ Volume = entry.volume * entry.gain * math.clamp(level, 0, 1) }
	)
	if level <= 0 then
		-- Faded out: stop and drop it, so zones you left do not keep playing silently.
		local faded = sound
		fade.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and loops[key] == faded then
				loops[key] = nil
				faded:Destroy()
			end
		end)
	end
	fade:Play()
end

-- Playback speed of a running loop (the rolling snowball gets deeper as it grows, G18l).
function Sfx.setLoopSpeed(key: string, speed: number)
	local sound = loops[key]
	if sound then
		sound.PlaybackSpeed = speed
	end
end

-- Zone ambience follows the sky (Shared.ZoneSky): only the strongest zone plays; the old one
-- fades out while the new one fades in over AMBIENCE.fadeSeconds, together with the sky.
function Sfx.setAmbience(weights: { [string]: number })
	local all = {}
	for key in SoundCatalog.Sounds do
		-- Only "ambience.<Zone>": layers ("ambience.SlimeLab.layer") and the cauldron's 3D loop
		-- are not zones of their own.
		local zone = string.match(key, "^ambience%.(%w+)$")
		if zone then
			all[zone] = weights[zone] or 0
		end
	end
	local levels = SoundMixer.ambienceLevels(all)
	Sfx.loop("ambience.children.bed", SoundMixer.childrenBed(levels))
	for zone, level in levels do
		local key = "ambience." .. zone
		if level > 0 or loops[key] then
			Sfx.loop(key, level)
		end
		local layer = key .. ".layer" -- a second, quieter recording under the zone's own (G18l)
		if SoundCatalog.Sounds[layer] and (level > 0 or loops[layer]) then
			Sfx.loop(layer, level)
		end
		if level > 0 then
			Sfx.setMusicZone(zone)
		end
	end
end

-- Main theme (G16a): the version of the zone you are in. A change waits for the next bar and
-- crossfades from the same position, so the melody goes on in the new instruments.
local music: { key: string, sound: Sound }? = nil
local musicTarget: string? = nil
function Sfx.setMusicZone(zone: string)
	local key = SoundCatalog.musicKey(zone)
	if musicTarget == key then
		return
	end
	musicTarget = key
	ensureStarted()
	local entry = SoundCatalog.get(key)
	local id = pick(key, 0, 0.5)
	if not entry or not id then
		return -- not uploaded yet: silent
	end
	local function start(at: number): Sound
		local sound = makeSound(key, entry, id, 1, 0)
		sound.Looped = true
		sound.Parent = SoundService
		sound.TimePosition = at
		sound:Play()
		TweenService
			:Create(sound, TweenInfo.new(SoundCatalog.MUSIC.crossfadeSeconds), { Volume = entry.volume * entry.gain })
			:Play()
		return sound
	end
	local current = music
	if not current then
		music = { key = key, sound = start(0) }
		return
	end
	task.delay(SoundCatalog.untilNextBar(current.sound.TimePosition), function()
		if musicTarget ~= key or music ~= current then
			return
		end
		local new = start(current.sound.TimePosition)
		music = { key = key, sound = new }
		local old = current.sound
		local fade = TweenService:Create(old, TweenInfo.new(SoundCatalog.MUSIC.crossfadeSeconds), { Volume = 0 })
		fade.Completed:Once(function()
			old:Destroy()
		end)
		fade:Play()
	end)
end

-- A 3D loop fixed on a part (the bubbling over the cauldron, G16a), heard within min-max studs.
function Sfx.loopAt(key: string, part: BasePart, minDistance: number, maxDistance: number): Sound?
	ensureStarted()
	local entry = SoundCatalog.get(key)
	local id = pick(key, math.random(), 0.5)
	if not entry or not id then
		return nil
	end
	local sound = makeSound(key, entry, id, 1, 1) -- makeSound applies volume and gain
	sound.Looped = true
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = minDistance
	sound.RollOffMaxDistance = maxDistance
	sound.Parent = part
	sound:Play()
	return sound
end

-- Ambience ducks to 40 % (in 0.4 s) for `seconds` from now, during the mix show and the
-- reveal, then comes back in 1 s (SoundCatalog.DUCK). Overlapping calls extend the same duck.
function Sfx.duckFor(seconds: number)
	ensureStarted()
	local now = os.clock()
	local wasDucked = SoundCatalog.isDucked(duckUntil, now)
	duckUntil = SoundCatalog.extendDuck(duckUntil, now, seconds)
	if not wasDucked then
		applyGroups(SoundCatalog.DUCK.downSeconds)
	end
	local myUntil = duckUntil
	task.delay(math.max(0, myUntil - now), function()
		if duckUntil == myUntil then
			applyGroups(SoundCatalog.DUCK.upSeconds)
		end
	end)
end

-- Short vibration on phones/gamepads for Rare and Epic reveals (when supported).
function Sfx.haptic(strength: number, seconds: number)
	if not UserInputService.TouchEnabled and not UserInputService.GamepadEnabled then
		return
	end
	pcall(function()
		local input = Enum.UserInputType.Gamepad1
		local motor = Enum.VibrationMotor.Large
		if HapticService:IsVibrationSupported(input) and HapticService:IsMotorSupported(input, motor) then
			HapticService:SetMotor(input, motor, strength)
			task.delay(seconds, function()
				HapticService:SetMotor(input, motor, 0)
			end)
		end
	end)
end

return Sfx
