--!strict
-- Plays local sound effects by name (ids live in Shared.Sounds). Missing ids are skipped.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Sounds = require(ReplicatedStorage.Shared.Sounds)

local Sfx = {}

local cache: { [string]: Sound } = {}

local function getSound(name: string): Sound?
	local id = (Sounds :: any)[name]
	if type(id) ~= "string" or id == "" then
		return nil
	end
	local cached = cache[name]
	if cached then
		return cached
	end
	local sound = Instance.new("Sound")
	sound.Name = "Sfx_" .. name
	sound.SoundId = id
	sound.Volume = 0.6
	sound.Parent = SoundService
	cache[name] = sound
	return sound
end

function Sfx.play(name: string, pitch: number?)
	local sound = getSound(name)
	if not sound then
		return
	end
	-- Clone so the same sound can overlap (e.g. several coin pings).
	local copy = sound:Clone()
	copy.PlaybackSpeed = pitch or 1
	copy.Parent = SoundService
	copy:Play()
	copy.Ended:Once(function()
		copy:Destroy()
	end)
	task.delay(10, function()
		if copy.Parent then
			copy:Destroy()
		end
	end)
end

return Sfx
