--!strict
-- Every sound in the game in one place (G10j). Pure data and selection logic, tested with Lune;
-- the client module Sfx plays them. The table mirrors docs/SES.md (a test keeps them in sync).
-- ids: asset ids, several = variations picked at random. An empty list means "not chosen yet":
-- the sound is skipped silently (Studio prints one warning listing them). "rbxasset://" ids are
-- temporary built-in placeholders until the Creator Store ids are picked (docs/SES.md).

local Zones = if script then require(script.Parent.Zones) else require("./Zones")

local SoundCatalog = {}

export type Group = "Music" | "SFX" | "UI" | "Ambience" | "Winter"
export type Entry = {
	group: Group,
	volume: number, -- base volume 0-1, multiplied by the player's group volume
	ids: { string },
	spatial: boolean, -- played in 3D at a position (other players' mixes, pets, eggs)
	cooldown: number, -- seconds before the same key may play again (no spam)
	loop: boolean,
	pitchJitter: number, -- random pitch +/- this fraction on each play
	gain: number, -- loudness normalisation from the meter (SoundCatalog.GAINS; 1 = not measured)
	tonal: boolean, -- pitch never changes (studio recordings without jitter, G16c)
}

-- Winter (G18l): the real winter recordings (bells, snow, sleigh) share the effects' glue and
-- a low cut, so library recordings sit in the same small room as the tonal kit.
SoundCatalog.GROUPS = { "Music", "SFX", "UI", "Ambience", "Winter" } :: { Group }
-- The player's three sliders (settings panel, saved, 0-1) and which groups each one drives.
-- G16a: the main theme plays in the background, so Music has its own slider (default 60 %).
SoundCatalog.SETTINGS = { "Music", "Ambience", "Effects" }
SoundCatalog.DEFAULT_SETTINGS = { Music = 0.6, Ambience = 0.6, Effects = 1 } :: { [string]: number }
SoundCatalog.SETTING_FOR_GROUP = {
	Music = "Music",
	Ambience = "Ambience",
	SFX = "Effects",
	UI = "Effects",
	Winter = "Effects",
} :: { [string]: string }

-- Mix and reveal ducking: ambience drops to LEVEL within DOWN seconds, back in UP.
SoundCatalog.DUCK = { level = 0.4, downSeconds = 0.4, upSeconds = 1, groups = { Ambience = true, Music = true } }

-- Ambience: never louder than MAX (base volume), fades with distance from its zone
-- (InverseTapered, silent past ROLL_OFF_MAX studs) and crossfades between zones in FADE seconds.
-- G16a: real library recordings, each zone at its own level (zone file `ambience.volume`), all
-- at least 6 dB (half) under the music (test).
SoundCatalog.AMBIENCE = { maxVolume = 0.1, rollOffMin = 15, rollOffMax = 60, fadeSeconds = 1.5 }

-- The main theme (G16a): one 16-bar tune at 112 BPM in C pentatonic, one version per zone
-- (same melody, other instruments, same length and level). A zone change crossfades to the
-- other version at the next bar, at the same position, so the melody never breaks.
SoundCatalog.MUSIC = {
	bpm = 112,
	beatsPerBar = 4,
	loopSeconds = 34.3,
	crossfadeSeconds = 1.5,
	volume = 0.3,
	-- Zone -> version; zones without their own (Ocean) use the plaza version.
	versions = {
		Plaza = "music.Plaza",
		ToyMarket = "music.ToyMarket",
		SlimeLab = "music.SlimeLab",
		Volcano = "music.Volcano",
	} :: { [string]: string },
}

-- The theme version for a zone (the plaza one when the zone has none).
function SoundCatalog.musicKey(zone: string?): string
	return SoundCatalog.MUSIC.versions[zone or ""] or SoundCatalog.MUSIC.versions.Plaza
end

-- One bar in seconds (4 beats at 112 BPM = 2.14 s).
function SoundCatalog.barSeconds(): number
	return SoundCatalog.MUSIC.beatsPerBar * 60 / SoundCatalog.MUSIC.bpm
end

-- Seconds from `position` (in the loop) to the start of the next bar; 0 right on a bar line.
function SoundCatalog.untilNextBar(position: number): number
	local bar = SoundCatalog.barSeconds()
	local into = position % bar
	if into < 0.02 then
		return 0
	end
	return bar - into
end

-- Playback speed of looping sounds that differ from 1 (the volcano bubbles lower than the lab).
SoundCatalog.LOOP_SPEED = {} :: { [string]: number }
SoundCatalog.PITCH_JITTER = 0.05

-- Studio recordings (G16c, docs/SES.md "Stüdyo kayıtlarına geçiş"): the synthetic tonal kit
-- (G14d) was too harsh, so UI and reward sounds are ProSoundEffects / APM library recordings.
-- ids: candidates; the 1st plays, the Studio audition panel (Client.SoundAudition, F8) lets the
-- user hear 2 and 3 and print the picks. region: seconds from the start that play (the rest of
-- a long recording is cut, with a FADE_OUT at the end). jitter: clicks, pops and shell cracks
-- get +/- STUDIO_JITTER pitch so repeats never sound like a machine gun; every other one keeps
-- its pitch exactly (tonal = true).
export type Studio = { ids: { number }, region: number?, jitter: boolean? }
SoundCatalog.STUDIO = {
	["ui.click"] = { ids = { 9120917861, 9120917794, 9119719019 }, jitter = true },
	["ui.boop"] = { ids = { 9120917438, 9120917605, 9114428166 } },
	["ui.pop"] = { ids = { 9112872239, 9112872244, 9112872058 }, jitter = true },
	["ui.open"] = { ids = { 9119377608, 9113842150 }, region = 0.6 },
	["ui.close"] = { ids = { 9119377637, 9113842305 }, region = 0.5 },
	["coin.small"] = { ids = { 9117885276, 9113728756 } },
	["coin.big"] = { ids = { 9113728625, 9113728756 } },
	["purchase"] = { ids = { 9113728049, 9113728042 } },
	["mix.tick"] = { ids = { 9120917978, 9120917609 } },
	["mix.beep"] = { ids = { 9120917604, 9120917813 } },
	["gloop"] = { ids = { 9114519462, 9112872437 } },
	["billboard.drop"] = { ids = { 9119377942, 9045190324 } },
	["rarity.Common"] = { ids = { 1841210107, 1842312835 }, region = 1.5 },
	["rarity.Rare"] = { ids = { 1840525338, 1840525342 }, region = 2.5 },
	["rarity.Epic"] = { ids = { 1836860398, 9047103106, 1848016523 } },
	["discovery.reward"] = { ids = { 1842312835, 1842312856 }, region = 1.5 },
	["egg.hint"] = { ids = { 1842312856, 9117885276 }, region = 0.8 },
	["egg.crack1"] = { ids = { 9113959343, 9120490790 }, jitter = true },
	["egg.crack2"] = { ids = { 9113959071, 9120490790 }, jitter = true },
	["egg.crack3"] = { ids = { 9113958649, 9120490790 }, jitter = true },
	["equip.on"] = { ids = { 9113842305, 9119377608 } },
	["equip.off"] = { ids = { 9113842150, 9119377637 }, region = 0.5 },
	["unlock"] = { ids = { 9116324156, 9116323566 } }, -- a zone lock opens (played with rarity.Rare)
	["level.up"] = { ids = { 9047103106, 1848016523 } },
} :: { [string]: Studio }
SoundCatalog.STUDIO_JITTER = 0.04
SoundCatalog.FADE_OUT = 0.08 -- seconds of soft fade at the end of a cut region

-- The shared "glue" on the SFX and UI groups (not ambience): a light small-room reverb and an
-- EQ that softens harsh highs; the Master compressor stays on top of everything.
SoundCatalog.GLUE = {
	groups = { SFX = true, UI = true, Winter = true },
	reverb = { DecayTime = 0.6, Density = 0.8, Diffusion = 0.8, DryLevel = 0, WetLevel = -20 }, -- G16c: real recordings
	eq = { HighGain = -4, MidGain = 0, LowGain = 0 },
}

-- Low cut (G18l, ~120 Hz down by 6 dB) on top of the glue: real recordings bring rumble the
-- tonal kit does not have. Ambience gets it too.
SoundCatalog.LOW_CUT = { groups = { Winter = true, Ambience = true }, eq = { LowGain = -6, MidGain = 0, HighGain = 0 } }

-- Measured gains (Client.SoundMeter in Studio -> docs/SES_SEVIYELERI.md). Keys not listed: 1.
SoundCatalog.GAINS = {} :: { [string]: number }
-- Ambience with a melody (chimes, music boxes) clashes with the tonal kit: half level (G14c).
-- (G16a: the Toy Market's chimes were replaced by a distant crowd recording, so none now.)
SoundCatalog.MUSICAL_AMBIENCE = {} :: { [string]: boolean }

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
		gain = 1,
		tonal = false,
	}
end

SoundCatalog.Sounds = {
	["ingredient.Kitten"] = entry("SFX", 0.7, { "rbxassetid://134699420140804" }, false, 0.15, false),
	["ingredient.Shark"] = entry("SFX", 0.7, { "rbxassetid://115878657073501" }, false, 0.15, false),
	["ingredient.Slime"] = entry(
		"SFX",
		0.7,
		{ "rbxassetid://123010080760049", "rbxassetid://136245657785120" },
		false,
		0.15,
		false
	),
	["ingredient.BubbleTea"] = entry("SFX", 0.7, { "rbxassetid://140468384563217" }, false, 0.15, false),
	["ingredient.Rocket"] = entry(
		"SFX",
		0.4,
		{ "rbxassetid://9126010351", "rbxassetid://9126009951" },
		false,
		0.15,
		false
	),
	["ingredient.DinoEgg"] = entry(
		"SFX",
		0.45,
		{ "rbxassetid://9113959343", "rbxassetid://9113959332" },
		false,
		0.15,
		false
	),
	["ingredient.Glitter"] = entry("SFX", 0.6, { "rbxassetid://117011707307950" }, false, 0.15, false),
	["ingredient.Rainbow"] = entry("SFX", 0.6, { "rbxassetid://9116394545" }, false, 0.15, false),
	["ingredient.Plushie"] = entry(
		"SFX",
		0.7,
		{ "rbxassetid://9125994570", "rbxassetid://9125994553" },
		false,
		0.15,
		false
	),
	["ingredient.Squishy"] = entry(
		"SFX",
		0.7,
		{ "rbxassetid://87295773843957", "rbxassetid://128710847750782" },
		false,
		0.15,
		false
	),
	["mix.beep"] = entry("SFX", 0.25, { "rbxassetid://139269642352374" }, false, 0.3, false),
	["mix.pipe"] = entry("SFX", 0.6, { "rbxassetid://9113604979" }, false, 0.2, false),
	["mix.bubble"] = entry("SFX", 0.6, { "rbxassetid://9120308662" }, false, 0.5, false),
	["mix.tick"] = entry("SFX", 0.5, { "rbxassetid://125928053976374" }, false, 0.1, false),
	["mix.riser"] = entry("SFX", 0.45, { "rbxassetid://132381858621446" }, false, 1, false),
	["mix.drumroll"] = entry("SFX", 0.45, { "rbxassetid://1840444182" }, false, 1, false),
	["mix.explode"] = entry("SFX", 0.25, { "rbxassetid://9116406610", "rbxassetid://9116405618" }, false, 0.5, false),
	-- A worn Mix Effect's burst: replaces mix.explode, never on top of it (SoundMixer.burstKey).
	["mix.effect"] = entry("SFX", 0.25, { "rbxassetid://9116405618" }, false, 0.5, false),
	["rarity.Common"] = entry("SFX", 0.8, { "rbxassetid://77666493714433" }, false, 0.5, false),
	["rarity.Rare"] = entry("SFX", 0.75, { "rbxassetid://114241729666925" }, false, 0.5, false),
	["rarity.Epic"] = entry("SFX", 0.8, { "rbxassetid://120662265359505" }, false, 0.5, false),
	["crowd.wow"] = entry("SFX", 0.45, { "rbxassetid://126615573673174" }, false, 1, false),
	["gloop"] = entry("SFX", 0.7, { "rbxassetid://105438390342339" }, false, 0.5, false),
	["mix.other"] = entry("SFX", 0.4, { "rbxassetid://9120308662" }, true, 1, false),
	["coin.small"] = entry("SFX", 0.6, { "rbxassetid://124858150141496" }, false, 0.04, false),
	["coin.big"] = entry("SFX", 0.6, { "rbxassetid://128160158311966" }, false, 0.3, false),
	["purchase"] = entry("SFX", 0.6, { "rbxassetid://94609764467827" }, false, 0.2, false),
	-- Special elements (Hidden Discovery Spots): a bright ping on pickup, a soft sparkle hint
	-- nearby, and a fanfare the first time a type is found.
	["ingredient.Pearl"] = entry("SFX", 0.6, { "rbxasset://sounds/electronicpingshort.wav" }, false, 0.15, false),
	["ingredient.RainbowDust"] = entry("SFX", 0.6, { "rbxasset://sounds/electronicpingshort.wav" }, false, 0.15, false),
	["ingredient.LavaCrystal"] = entry("SFX", 0.6, { "rbxasset://sounds/electronicpingshort.wav" }, false, 0.15, false),
	["ingredient.SlimeCore"] = entry("SFX", 0.6, { "rbxasset://sounds/electronicpingshort.wav" }, false, 0.15, false),
	["ingredient.CloudPuff"] = entry("SFX", 0.6, { "rbxasset://sounds/electronicpingshort.wav" }, false, 0.15, false),
	["ingredient.Snowflake"] = entry("SFX", 0.6, { "rbxasset://sounds/electronicpingshort.wav" }, false, 0.15, false),
	["ingredient.Carrot"] = entry("SFX", 0.6, { "rbxasset://sounds/electronicpingshort.wav" }, false, 0.15, false),
	["ingredient.Coal"] = entry("SFX", 0.6, { "rbxasset://sounds/electronicpingshort.wav" }, false, 0.15, false),
	["secret.hint"] = entry("SFX", 0.25, { "rbxasset://sounds/electronicpingshort.wav" }, true, 2, false),
	["secret.found"] = entry("SFX", 0.45, { "rbxasset://sounds/victory.wav" }, false, 1, false),
	["discovery.reward"] = entry("SFX", 0.65, { "rbxassetid://114856598544941" }, false, 1, false),
	["billboard.drop"] = entry("SFX", 0.5, { "rbxassetid://107736536055589" }, false, 0.5, false),
	["ui.click"] = entry("UI", 0.4, { "rbxassetid://106850143734768" }, false, 0.05, false),
	["ui.open"] = entry("UI", 0.25, { "rbxassetid://129480761868929" }, false, 0.1, false),
	["ui.close"] = entry("UI", 0.25, { "rbxassetid://122079322691370" }, false, 0.1, false),
	["ui.pop"] = entry("UI", 0.4, { "rbxassetid://96535046335795" }, false, 0.05, false),
	-- Soft, quiet "+1" flight whoosh (0.5: never sudden or loud).
	["ui.whoosh"] = entry("UI", 0.35, { "rbxasset://sounds/swoosh.wav" }, false, 0.08, false),
	["ui.boop"] = entry("UI", 0.25, { "rbxassetid://86065787319739" }, false, 0.3, false),
	-- Natural sound per zone (see AMBIENCE): the plaza's here (morning birds, docs/SES.md
	-- "Gerçek kayıtlar"); every zone's own comes from its zone file (added below).
	["ambience.Plaza"] = entry("Ambience", 0.08, { "rbxassetid://9116970137" }, false, 0, true),
	-- The Toy Market's distant children, very faint everywhere (2D, does not fade with distance):
	-- the island feels alive. Halved inside Ocean, Volcano and Slime Lab (SoundMixer.childrenBed).
	["ambience.children.bed"] = entry("Ambience", 0.025, { "rbxassetid://9116180838" }, false, 0, true),
	-- Soft bubbling right over the cauldron (3D loop, heard within 8-40 studs).
	["ambience.Plaza.cauldron"] = entry("Ambience", 0.15, { "rbxassetid://9125410132" }, true, 0, true),
	-- Main theme (G16a), one version per zone; ids come from ~/oyunlar/ses-idleri.json
	-- (scripts/ses-idlerini-bagla.py) once the user has uploaded assets/sesler/music.*.ogg.
	["music.Plaza"] = entry("Music", 0.3, {}, false, 0, true),
	["music.ToyMarket"] = entry("Music", 0.3, {}, false, 0, true),
	["music.SlimeLab"] = entry("Music", 0.3, {}, false, 0, true),
	["music.Volcano"] = entry("Music", 0.3, {}, false, 0, true),
	-- Winter Mix recordings (docs/SES.md "Gerçek kayıtlar"; played from G18 on).
	["kis.jingle"] = entry("Winter", 0.5, { "rbxassetid://9114826043" }, true, 12, false),
	["kis.sleigh"] = entry("Winter", 0.4, { "rbxassetid://9114826222" }, true, 0, true),
	["kis.bellShake"] = entry("Winter", 0.5, { "rbxassetid://1836360485" }, false, 1, false),
	["kis.snowPuff"] = entry("Winter", 0.5, {
		"rbxassetid://9119310905",
		"rbxassetid://9119310356",
		"rbxassetid://9119310917",
		"rbxassetid://9119310649",
	}, true, 0.15, false),
	["kis.snowballHit"] = entry(
		"Winter",
		0.5,
		{ "rbxassetid://9119311802", "rbxassetid://9119312087" },
		true,
		0.2,
		false
	),
	["kis.stomp"] = entry("Winter", 0.6, { "rbxassetid://9125965296" }, true, 0.5, false),
	["kis.giftOpen"] = entry("Winter", 0.6, { "rbxassetid://9113722325" }, false, 0.3, false),
	["kis.roll"] = entry("Winter", 0.35, { "rbxassetid://9120077708" }, true, 0, true),
	-- Kar Dede's own voice (G18l): the user records it; silent until the files come.
	["kis.laugh"] = entry("Winter", 0.5, {}, true, 2, false),
	["kis.sneeze"] = entry("Winter", 0.5, {}, true, 2, false),
	["kis.shiver"] = entry("Winter", 0.5, {}, true, 2, false),
	-- Soft little bloops under the Slime Lab jelly (G18l), played with the zone's ambience.
	["ambience.SlimeLab.layer"] = entry("Ambience", 0.06, { "rbxassetid://9112752575" }, false, 0, true),
	-- Steps on snow (G18l candidates, user uploads; the audition panel decides, may stay empty).
	["kis.step"] = entry("Winter", 0.25, {
		"rbxassetid://128551000876862",
		"rbxassetid://104023118530628",
		"rbxassetid://123155171379155",
	}, false, 0.25, false),
	["unlock"] = entry("SFX", 0.6, {}, false, 1, false),
	["level.up"] = entry("SFX", 0.6, {}, false, 1, false),
	-- Music only in moments (no background music): a short happy jingle on a new discovery, and
	-- the hourly event's music (later).
	["jingle.discover"] = entry("Music", 0.45, {}, false, 1, false),
	["music.event"] = entry("Music", 0.3, {}, false, 0, true),
	["pet.idle"] = entry("SFX", 0.15, {}, true, 8, false),
	["egg.fly"] = entry("SFX", 0.6, { "rbxassetid://15675024286" }, false, 1, false),
	-- Its first id was not a sound ("Asset type does not match", docs/SES.md); the fallback is used.
	["egg.land"] = entry("SFX", 0.5, { "rbxassetid://17208204604" }, true, 1, false),
	["egg.hint"] = entry("SFX", 0.6, { "rbxassetid://133679436468463" }, false, 0.15, false),
	-- Three hits, three rising notes of the tonal kit (G14d).
	["egg.crack1"] = entry("SFX", 0.5, { "rbxassetid://121769202670512" }, true, 0.1, false),
	["egg.crack2"] = entry("SFX", 0.5, { "rbxassetid://119401039456808" }, true, 0.1, false),
	["egg.crack3"] = entry("SFX", 0.5, { "rbxassetid://114752714138246" }, true, 0.1, false),
	["egg.break"] = entry("SFX", 0.7, { "rbxassetid://9125640290" }, false, 0.5, false),
	-- Equipment (G14c): one short soft sound for your own wear / take off; never for items
	-- put on by themselves (join, respawn, save load). Trail: a quiet whoosh when you start
	-- running (at most every 3 s); auras and capes are silent.
	["equip.on"] = entry("SFX", 0.4, { "rbxassetid://108960809501218" }, false, 0.15, false),
	["equip.off"] = entry("SFX", 0.35, { "rbxassetid://72364090370203" }, false, 0.15, false),
	["equip.trail"] = entry("SFX", 0.15, { "rbxasset://sounds/swoosh.wav" }, false, 3, false),
} :: { [string]: Entry }

-- Keys that stay silent on purpose for now (no id chosen yet); no Studio warning for them.
SoundCatalog.OPTIONAL = {
	["pet.idle"] = true,
	["kis.laugh"] = true, -- G18l: Kar Dede's voice, recorded later
	["kis.sneeze"] = true,
	["kis.shiver"] = true,
	["music.Plaza"] = true,
	["music.ToyMarket"] = true,
	["music.SlimeLab"] = true,
	["music.Volcano"] = true,
	["jingle.discover"] = true,
	["music.event"] = true,
} :: { [string]: boolean }

-- Zone ambience from the zone files (Shared.Zones): "ambience.<zone id>", at the ambience level,
-- with its playback speed; a zone whose sound is not chosen yet stays quiet without a warning.
for _, zone in Zones.list do
	local key = "ambience." .. zone.id
	local own = math.min(zone.ambience.volume or SoundCatalog.AMBIENCE.maxVolume, SoundCatalog.AMBIENCE.maxVolume)
	local level = own * (if SoundCatalog.MUSICAL_AMBIENCE[key] then 0.5 else 1)
	SoundCatalog.Sounds[key] = entry("Ambience", level, zone.ambience.ids, false, 0, true)
	if zone.ambience.speed then
		SoundCatalog.LOOP_SPEED[key] = zone.ambience.speed
	end
	if #zone.ambience.ids == 0 then
		SoundCatalog.OPTIONAL[key] = true
	end
end

for key, studio in SoundCatalog.STUDIO do
	local e = SoundCatalog.Sounds[key]
	if e then
		e.ids = { "rbxassetid://" .. tostring(studio.ids[1]) } -- candidate 1 plays
		e.tonal = not studio.jitter
		e.pitchJitter = if studio.jitter then SoundCatalog.STUDIO_JITTER else 0
	end
end

-- Seconds of a studio recording that play (nil = all of it).
function SoundCatalog.region(key: string): number?
	local studio = SoundCatalog.STUDIO[key]
	return studio and studio.region
end

for key, gain in SoundCatalog.GAINS do
	local e = SoundCatalog.Sounds[key]
	if e then
		e.gain = gain
	end
end

-- Used instead of a key's ids when they fail to load (Sfx checks this once at start).
-- (egg.land's broken id was replaced by its fallback directly.)
SoundCatalog.FALLBACK = {
	["ambience.Plaza"] = "rbxassetid://9112831284", -- Morning Birds 1
	["kis.giftOpen"] = "rbxassetid://9114054547", -- the short box
} :: { [string]: string }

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

-- Keys whose ids are still empty (for the one-time Studio warning); OPTIONAL keys are left out.
-- The rolling snowball's loop (G18l): a bigger ball sounds deeper (speed 1.1 -> 0.8) and it is
-- as loud as you push it (walk speed fraction 0-1 -> level 0-1 of its base volume).
function SoundCatalog.rollSound(size: number, maxSize: number, speedFraction: number): (number, number)
	local grow = if maxSize > 1 then math.clamp((size - 1) / (maxSize - 1), 0, 1) else 0
	return 1.1 - 0.3 * grow, math.clamp(speedFraction, 0, 1)
end

function SoundCatalog.missing(): { string }
	local list = {}
	for key, e in SoundCatalog.Sounds do
		local any = false
		for _, id in e.ids do
			if id ~= "" then
				any = true
			end
		end
		if not any and not SoundCatalog.OPTIONAL[key] then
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

-- Saved slider values: the three settings, numbers clamped to 0-1, defaults filled in.
-- Saves from before the sliders (per-group values, no "Effects") start from the new defaults.
function SoundCatalog.sanitizeVolumes(value: unknown): { [string]: number }
	local out = {}
	local source: { [any]: any } = if type(value) == "table" then value :: { [any]: any } else {}
	if source.Effects == nil then
		source = {}
	end
	for _, name in SoundCatalog.SETTINGS do
		local v = source[name]
		if type(v) == "number" and v == v then
			out[name] = math.clamp(v, 0, 1)
		else
			out[name] = SoundCatalog.DEFAULT_SETTINGS[name]
		end
	end
	return out
end

-- Volume of a sound group: the player's slider for it, times the duck level while ducked.
function SoundCatalog.groupVolume(group: string, settings: { [string]: number }, ducked: boolean): number
	local setting = SoundCatalog.SETTING_FOR_GROUP[group]
	local v = if setting then settings[setting] or SoundCatalog.DEFAULT_SETTINGS[setting] else 1
	if ducked and SoundCatalog.DUCK.groups[group] then
		v *= SoundCatalog.DUCK.level
	end
	return v
end

-- Ducking is a deadline: each mix/reveal pushes it out to at least now + seconds.
function SoundCatalog.extendDuck(untilTime: number, now: number, seconds: number): number
	return math.max(untilTime, now + math.max(0, seconds))
end

function SoundCatalog.isDucked(untilTime: number, now: number): boolean
	return now < untilTime
end

return SoundCatalog
