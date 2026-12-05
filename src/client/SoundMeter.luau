--!strict
-- Studio-only loudness meter (G14c). In Play, run in the command bar:
--     workspace:SetAttribute("MeasureSounds", true)
-- Every catalog sound plays once, alone, at its in-game volume (without the player's sliders);
-- PlaybackLoudness is sampled while it plays. Output, per key:
--     [SoundLevel] <key> avg <a> peak <p> gain <current> -> <suggested>
-- and at the end a table for docs/SES_SEVIYELERI.md plus the SoundCatalog.GAINS lines.
-- Targets per category: Shared.SoundMixer.TARGET.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local SoundCatalog = require(ReplicatedStorage.Shared.SoundCatalog)
local SoundMixer = require(ReplicatedStorage.Shared.SoundMixer)

local SoundMeter = {}

local SAMPLE_SECONDS = 1 / 30
local MAX_SECONDS = 4 -- loops and long sounds: measured for this long

local function measure(key: string, entry: SoundCatalog.Entry, id: string): (number, number)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = entry.volume * entry.gain
	sound.Parent = SoundService
	if not sound.IsLoaded then
		local loaded = false
		local c = sound.Loaded:Connect(function()
			loaded = true
		end)
		local waited = 0
		while not loaded and waited < 5 do
			waited += task.wait(0.1)
		end
		c:Disconnect()
	end
	sound:Play()
	local total, count, peak = 0, 0, 0
	local length = math.min(if sound.TimeLength > 0 then sound.TimeLength else MAX_SECONDS, MAX_SECONDS)
	local elapsed = 0
	while elapsed < length and (sound.IsPlaying or elapsed < 0.2) do
		elapsed += task.wait(SAMPLE_SECONDS)
		local v = sound.PlaybackLoudness
		total += v
		count += 1
		peak = math.max(peak, v)
	end
	sound:Destroy()
	return if count > 0 then total / count else 0, peak
end

local function run()
	local keys = {}
	for key in SoundCatalog.Sounds do
		table.insert(keys, key)
	end
	table.sort(keys)
	local rows = { "| Anahtar | Kategori | Ort. | Tepe | Kazanç (şimdi → önerilen) |", "|---|---|---|---|---|" }
	local gains = {}
	for _, key in keys do
		local entry = SoundCatalog.Sounds[key]
		local id = SoundCatalog.choose(key, 0, 0.5)
		if id then
			local ok, avg, peak = pcall(measure, key, entry, id)
			if ok then
				local suggested = SoundMixer.suggestGain(key, avg, entry.gain)
				print(
					string.format(
						"[SoundLevel] %s avg %.0f peak %.0f gain %.2f -> %.2f",
						key,
						avg,
						peak,
						entry.gain,
						suggested
					)
				)
				table.insert(
					rows,
					string.format(
						"| %s | %s | %.0f | %.0f | %.2f → %.2f |",
						key,
						SoundMixer.category(key),
						avg,
						peak,
						entry.gain,
						suggested
					)
				)
				if math.abs(suggested - 1) >= 0.05 then
					table.insert(gains, string.format('\t["%s"] = %.2f,', key, suggested))
				end
			end
			task.wait(0.3)
		end
	end
	print("[SoundLevel] table for docs/SES_SEVIYELERI.md:\n" .. table.concat(rows, "\n"))
	print("[SoundLevel] SoundCatalog.GAINS = {\n" .. table.concat(gains, "\n") .. "\n}")
end

function SoundMeter.start()
	if not RunService:IsStudio() then
		return
	end
	local running = false
	workspace:GetAttributeChangedSignal("MeasureSounds"):Connect(function()
		if workspace:GetAttribute("MeasureSounds") == true and not running then
			running = true
			print("[SoundLevel] measuring every sound, one by one...")
			run()
			running = false
		end
	end)
end

return SoundMeter
