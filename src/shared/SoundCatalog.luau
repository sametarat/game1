--!strict
-- Every sound in the game in one place (G10j). Pure data and selection logic, tested with Lune;
-- the client module Sfx plays them. The table mirrors docs/SES.md (a test keeps them in sync).
-- ids: asset ids, several = variations picked at random. An empty list means "not chosen yet":
-- the sound is skipped silently (Studio prints one warning listing them). "rbxasset://" ids are
-- temporary built-in placeholders until the Creator Store ids are picked (docs/SES.md).

local SoundCatalog = {}

export type Group = "Music" | "SFX" | "UI" | "Ambience"
export type Entry = {
	group: Group,
	volume: number, -- base volume 0-1, multiplied by the player's group volume
	ids: { string },
	spatial: boolean, -- played in 3D at a position (other players' mixes, pets, eggs)
	cooldown: number, -- seconds before the same key may play again (no spam)
	loop: boolean,
	pitchJitter: number, -- random pitch +/- this fraction on each play
}

SoundCatalog.GROUPS = { "Music", "SFX", "UI", "Ambience" } :: { Group }
SoundCatalog.DEFAULT_VOLUMES = { Music = 0.5, SFX = 0.8, UI = 0.7, Ambience = 0.6 } :: { [string]: number }
SoundCatalog.PITCH_JITTER = 0.05

local function entry(
	group: Group,
	volume: number,
	ids: { string },
	spatial: boolean,
	cooldown: number,
	loop: boolean
): Entry
	return {
		group = group,
		volume = volume,
		ids = ids,
		spatial = spatial,
		cooldown = cooldown,
		loop = loop,
		-- Loops (music, ambience) keep their pitch.
		pitchJitter = if loop then 0 else SoundCatalog.PITCH_JITTER,
	}
end

SoundCatalog.Sounds = {
	["ingredient.Kitten"] = entry("SFX", 0.7, { "rbxassetid://134699420140804" }, false, 0.15, false),
	["ingredient.Shark"] = entry("SFX", 0.7, { "rbxassetid://115878657073501" }, false, 0.15, false),
	["ingredient.Slime"] = entry("SFX", 0.7, { "rbxassetid://123010080760049", "rbxassetid://136245657785120" }, false, 0.15, false),
	["ingredient.BubbleTea"] = entry("SFX", 0.7, { "rbxassetid://140468384563217" }, false, 0.15, false),
	["ingredient.Rocket"] = entry("SFX", 0.6, { "rbxassetid://9126010351", "rbxassetid://9126009951" }, false, 0.15, false),
	["ingredient.DinoEgg"] = entry("SFX", 0.7, { "rbxassetid://9113959343", "rbxassetid://9113959332" }, false, 0.15, false),
	["ingredient.Glitter"] = entry("SFX", 0.6, { "rbxassetid://117011707307950" }, false, 0.15, false),
	["ingredient.Rainbow"] = entry("SFX", 0.6, { "rbxassetid://9116394545" }, false, 0.15, false),
	["ingredient.Plushie"] = entry("SFX", 0.7, { "rbxassetid://9125994570", "rbxassetid://9125994553" }, false, 0.15, false),
	["ingredient.Squishy"] = entry("SFX", 0.7, { "rbxassetid://87295773843957", "rbxassetid://128710847750782" }, false, 0.15, false),
	["mix.beep"] = entry("SFX", 0.6, { "rbxassetid://9113880475" }, false, 0.3, false),
	["mix.pipe"] = entry("SFX", 0.6, { "rbxassetid://9113604979" }, false, 0.2, false),
	["mix.bubble"] = entry("SFX", 0.6, { "rbxassetid://9120308662" }, false, 0.5, false),
	["mix.tick"] = entry("SFX", 0.6, { "rbxassetid://134410911353980" }, false, 0.1, false),
	["mix.riser"] = entry("SFX", 0.5, { "rbxassetid://101937236820642" }, false, 1, false),
	["mix.drumroll"] = entry("SFX", 0.6, { "rbxassetid://4718483268" }, false, 1, false),
	["mix.explode"] = entry("SFX", 0.25, { "rbxassetid://9116406610", "rbxassetid://9116405618" }, false, 0.5, false),
	["rarity.Common"] = entry("SFX", 0.7, { "rbxassetid://9116395089" }, false, 0.5, false),
	["rarity.Rare"] = entry("SFX", 0.75, { "rbxassetid://1840076509" }, false, 0.5, false),
	["rarity.Epic"] = entry("SFX", 0.8, { "rbxassetid://1844584698" }, false, 0.5, false),
	["crowd.wow"] = entry("SFX", 0.5, {}, false, 1, false),
	["gloop"] = entry("SFX", 0.7, { "rbxassetid://2772396665" }, false, 0.5, false),
	["mix.other"] = entry("SFX", 0.4, { "rbxassetid://9120308662" }, true, 1, false),
	["coin.small"] = entry("SFX", 0.5, { "rbxassetid://135483737426662" }, false, 0.04, false),
	["coin.big"] = entry("SFX", 0.6, { "rbxassetid://133570405319995" }, false, 0.3, false),
	["purchase"] = entry("SFX", 0.6, { "rbxassetid://134810204798705" }, false, 0.2, false),
	["discovery.reward"] = entry("SFX", 0.7, { "rbxassetid://105193542038988" }, false, 1, false),
	["billboard.drop"] = entry("SFX", 0.5, { "rbxassetid://17669542615" }, false, 0.5, false),
	["ui.click"] = entry("UI", 0.5, { "rbxassetid://15675059323" }, false, 0.05, false),
	["ui.open"] = entry("UI", 0.5, { "rbxassetid://15674975792" }, false, 0.1, false),
	["ui.close"] = entry("UI", 0.4, { "rbxassetid://15675012262" }, false, 0.1, false),
	["ui.pop"] = entry("UI", 0.6, { "rbxassetid://132948338000932" }, false, 0.05, false),
	["ui.boop"] = entry("UI", 0.5, {}, false, 0.3, false),
	["ambience.Plaza"] = entry("Ambience", 0.35, { "rbxassetid://9120308662" }, false, 0, true),
	["ambience.Volcano"] = entry("Ambience", 0.4, { "rbxassetid://9112823197" }, false, 0, true),
	["ambience.Ocean"] = entry("Ambience", 0.4, { "rbxassetid://93281700241946" }, false, 0, true),
	["ambience.SlimeLab"] = entry("Ambience", 0.4, { "rbxassetid://9120559256" }, false, 0, true),
	["ambience.ToyMarket"] = entry("Ambience", 0.4, { "rbxassetid://9043210085" }, false, 0, true),
	["music.plaza"] = entry("Music", 0.4, {}, false, 0, true),
	["pet.idle"] = entry("SFX", 0.15, {}, true, 8, false),
	["egg.fly"] = entry("SFX", 0.6, { "rbxassetid://15675024286" }, false, 1, false),
	["egg.land"] = entry("SFX", 0.5, { "rbxassetid://9120903990" }, true, 1, false),
	["egg.hint"] = entry("SFX", 0.45, { "rbxassetid://6011559008" }, false, 0.15, false),
	["egg.crack"] = entry("SFX", 0.7, { "rbxassetid://9113959071", "rbxassetid://9113958797" }, false, 0.1, false),
	["egg.break"] = entry("SFX", 0.7, { "rbxassetid://9125640290" }, false, 0.5, false),
} :: { [string]: Entry }

function SoundCatalog.get(key: string): Entry?
	return SoundCatalog.Sounds[key]
end

-- Picks a variation and a pitch for one play. `rollId` and `rollPitch` are random numbers in
-- [0, 1). Returns nil when the key is unknown or no id has been chosen yet.
function SoundCatalog.choose(key: string, rollId: number, rollPitch: number): (string?, number)
	local e = SoundCatalog.Sounds[key]
	if not e then
		return nil, 1
	end
	local usable = {}
	for _, id in e.ids do
		if type(id) == "string" and id ~= "" then
			table.insert(usable, id)
		end
	end
	if #usable == 0 then
		return nil, 1
	end
	local index = math.clamp(math.floor(rollId * #usable) + 1, 1, #usable)
	local pitch = 1 + (math.clamp(rollPitch, 0, 1) * 2 - 1) * e.pitchJitter
	return usable[index], pitch
end

-- Keys whose ids are still empty (for the one-time Studio warning).
function SoundCatalog.missing(): { string }
	local list = {}
	for key, e in SoundCatalog.Sounds do
		local any = false
		for _, id in e.ids do
			if id ~= "" then
				any = true
			end
		end
		if not any then
			table.insert(list, key)
		end
	end
	table.sort(list)
	return list
end

-- Cooldown tracker: canPlay returns true and records the time when the key is ready again.
export type Cooldowns = { [string]: number }

function SoundCatalog.newCooldowns(): Cooldowns
	return {}
end

function SoundCatalog.canPlay(cooldowns: Cooldowns, key: string, now: number): boolean
	local e = SoundCatalog.Sounds[key]
	if not e then
		return false
	end
	local last = cooldowns[key]
	if last and now - last < e.cooldown then
		return false
	end
	cooldowns[key] = now
	return true
end

-- Coin sound for an amount: a fuller shower for big rewards.
SoundCatalog.BIG_COIN_AMOUNT = 50
function SoundCatalog.coinKey(amount: number): string
	return if amount >= SoundCatalog.BIG_COIN_AMOUNT then "coin.big" else "coin.small"
end

-- Group volumes from save data: known groups only, numbers clamped to 0-1, defaults filled in.
function SoundCatalog.sanitizeVolumes(value: unknown): { [string]: number }
	local out = {}
	local source = if type(value) == "table" then value :: { [any]: any } else {}
	for _, group in SoundCatalog.GROUPS do
		local v = source[group]
		if type(v) == "number" and v == v then
			out[group] = math.clamp(v, 0, 1)
		else
			out[group] = SoundCatalog.DEFAULT_VOLUMES[group]
		end
	end
	return out
end

return SoundCatalog
