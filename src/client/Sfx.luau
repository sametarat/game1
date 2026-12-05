--!strict
-- Plays every sound by key from Shared.SoundCatalog (G10j). Four groups (Music, SFX, UI,
-- Ambience) with the player's own volumes, under a Master group with a compressor so big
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

local Sfx = {}

export type PlayOptions = {
	pitch: number?, -- multiplies the random pitch (e.g. a rising countdown)
	volume: number?, -- multiplies the base volume
	at: (BasePart | Vector3)?, -- 3D position for spatial sounds
}

local groups: { [string]: SoundGroup } = {}
local cooldowns = SoundCatalog.newCooldowns()
local loops: { [string]: Sound } = {}
local started = false
local musicLevel = SoundCatalog.DEFAULT_VOLUMES.Music -- the player's setting
local ducks = 0 -- cinematics currently ducking the music
local failed: { [string]: boolean } = {} -- keys whose id did not load (SoundCatalog.FALLBACK used)
local playing: { [string]: { [Sound]: boolean } } = {} -- one-shot sounds still playing, per key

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
		group.Volume = SoundCatalog.DEFAULT_VOLUMES[name]
		group.Parent = master
		groups[name] = group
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

-- Applies the saved group volumes (0-1 each).
function Sfx.setVolumes(volumes: { [string]: number }?)
	ensureStarted()
	local clean = SoundCatalog.sanitizeVolumes(volumes)
	for name, group in groups do
		group.Volume = clean[name]
	end
	musicLevel = clean.Music
	if ducks > 0 then
		groups.Music.Volume = musicLevel * 0.3
	end
end

local function makeSound(key: string, entry: SoundCatalog.Entry, id: string, pitch: number, volume: number): Sound
	local sound = Instance.new("Sound")
	sound.Name = key
	sound.SoundId = id
	sound.Volume = entry.volume * volume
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
	local sound = makeSound(key, entry, id, pitch * (opts.pitch or 1), opts.volume or 1)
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
		sound.RollOffMinDistance = 10
		sound.RollOffMaxDistance = 120
	end
	sound.Parent = holder or SoundService
	sound:Play()
	local set = playing[key] or {}
	playing[key] = set
	set[sound] = true
	local function cleanup()
		set[sound] = nil
		sound:Destroy()
		if holder and holder:IsA("Attachment") then
			holder:Destroy()
		end
	end
	sound.Ended:Once(cleanup)
	task.delay(12, function()
		if sound.Parent then
			cleanup()
		end
	end)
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

-- Starts (once) a looping sound and fades it to `level` (0-1 of its base volume).
function Sfx.loop(key: string, level: number)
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
		local made = makeSound(key, entry, id, 1, 0)
		made.Looped = true
		made.Parent = SoundService
		made:Play()
		loops[key] = made
		sound = made
	end
	TweenService:Create(sound, TweenInfo.new(1.5), { Volume = entry.volume * math.clamp(level, 0, 1) }):Play()
end

-- Zone ambience follows the sky blend weights (Shared.ZoneSky), so it crossfades the same way.
function Sfx.setAmbience(weights: { [string]: number })
	for key in SoundCatalog.Sounds do
		local zone = string.match(key, "^ambience%.(.+)$")
		if zone then
			Sfx.loop(key, weights[zone] or 0)
		end
	end
	-- The plaza music is a little quieter out in the zones.
	Sfx.loop("music.plaza", 0.5 + 0.5 * (weights.Plaza or 0))
end

-- Music ducks while the cinematic plays, then comes back.
function Sfx.duckMusic(seconds: number)
	ensureStarted()
	-- The duck is a factor on the player's own level, so changing the setting meanwhile (or two
	-- overlapping cinematics) never leaves the music stuck quiet.
	local music = groups.Music
	ducks += 1
	TweenService:Create(music, TweenInfo.new(0.3), { Volume = musicLevel * 0.3 }):Play()
	task.delay(seconds, function()
		ducks -= 1
		if ducks == 0 then
			TweenService:Create(music, TweenInfo.new(0.8), { Volume = musicLevel }):Play()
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
