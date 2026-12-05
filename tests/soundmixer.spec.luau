local T = require("./TestLib")
local SoundMixer = require("../src/shared/SoundMixer")
local SoundCatalog = require("../src/shared/SoundCatalog")

return T.describe("Sound mixer (G14c)", function()
	T.it("every catalog key has a category, a priority and a target; order matches the plan", function()
		for key in SoundCatalog.Sounds do
			local c = SoundMixer.category(key)
			T.expectTrue(SoundMixer.PRIORITY[c] ~= nil and SoundMixer.TARGET[c] ~= nil, key)
		end
		local p = SoundMixer.priority
		T.expectTrue(p("rarity.Epic") > p("mix.explode"))
		T.expectTrue(p("mix.explode") > p("equip.on"))
		T.expectTrue(p("equip.on") > p("ingredient.Kitten"))
		T.expectTrue(p("ingredient.Kitten") > p("ui.click"))
		T.expectTrue(p("ui.click") > p("ambience.Ocean"))
		local t = SoundMixer.TARGET
		T.expectTrue(t.rarity > t.reward and t.reward > t.mix and t.mix > t.ingredient)
		T.expectTrue(t.ingredient > t.equipment and t.equipment > t.ui and t.ui > t.ambience)
	end)

	T.it("gain: brings the measured level to the target, within limits", function()
		T.expectEqual(SoundMixer.suggestGain("ui.click", 90), 1)
		T.expectEqual(SoundMixer.suggestGain("ui.click", 180), 0.5)
		T.expectEqual(SoundMixer.suggestGain("ui.click", 180, 0.5), 0.25)
		T.expectEqual(SoundMixer.suggestGain("rarity.Epic", 1), SoundMixer.GAIN_RANGE[2])
		T.expectEqual(SoundMixer.suggestGain("ui.click", 0, 0.7), 0.7)
		for key, e in SoundCatalog.Sounds do
			T.expectTrue(e.gain >= SoundMixer.GAIN_RANGE[1] and e.gain <= SoundMixer.GAIN_RANGE[2], key)
		end
	end)

	T.it("at most 12 voices; the least important (then oldest) gives way", function()
		local voices = {}
		for i = 1, 12 do
			table.insert(voices, { key = "x", priority = if i == 5 then 2 else 4, started = i })
		end
		voices[9].priority = 2
		local ok, victim = SoundMixer.admit(voices, "rarity.Rare")
		T.expectTrue(ok)
		T.expectEqual(victim, 5) -- priority 2, older than #9
		local ok2, victim2 = SoundMixer.admit(voices, "ambience.Ocean")
		T.expectTrue(not ok2)
		T.expectEqual(victim2, nil)
		local ok3, victim3 = SoundMixer.admit({}, "ui.click")
		T.expectTrue(ok3)
		T.expectEqual(victim3, nil)
	end)

	T.it("one ambience at a time", function()
		local levels = SoundMixer.ambienceLevels({ Ocean = 0.6, Volcano = 0.4, SlimeLab = 0 })
		T.expectEqual(levels.Ocean, 1)
		T.expectEqual(levels.Volcano, 0)
		T.expectEqual(levels.SlimeLab, 0)
		local none = SoundMixer.ambienceLevels({ Ocean = 0, Volcano = 0 })
		T.expectEqual(none.Ocean + none.Volcano, 0)
	end)

	T.it("other players' equipment: only within 20 studs, at half volume", function()
		T.expectEqual(SoundMixer.otherPlayerFactor(5), 0.5)
		T.expectEqual(SoundMixer.otherPlayerFactor(20), 0.5)
		T.expectEqual(SoundMixer.otherPlayerFactor(21), 0)
	end)

	T.it("trail whoosh only when running starts, at most every 3 s; Mix Effect replaces the burst", function()
		T.expectTrue(SoundMixer.trailWhoosh(false, true, -math.huge, 0))
		T.expectTrue(not SoundMixer.trailWhoosh(true, true, -math.huge, 0))
		T.expectTrue(not SoundMixer.trailWhoosh(false, true, 10, 12))
		T.expectTrue(SoundMixer.trailWhoosh(false, true, 10, 13))
		T.expectEqual(SoundMixer.burstKey(nil), "mix.explode")
		T.expectEqual(SoundMixer.burstKey(""), "mix.explode")
		T.expectEqual(SoundMixer.burstKey("GalaxyMix"), "mix.effect")
	end)

	T.it("every one-shot sound has a cooldown; loops start at a random point", function()
		for key, e in SoundCatalog.Sounds do
			if not e.loop then
				T.expectTrue(e.cooldown > 0, key)
			end
		end
		T.expectEqual(SoundMixer.loopStart(10, 0), 0)
		T.expectEqual(SoundMixer.loopStart(10, 1), 8)
		T.expectEqual(SoundMixer.loopStart(0, 0.5), 0)
	end)

	T.it("aura and cape cosmetics make no sound; equip sounds only from the player's own taps", function()
		local fs = require("@lune/fs")
		local cosmetics = fs.readFile("src/shared/Cosmetics.luau")
		T.expectEqual(string.find(cosmetics, "Sound", 1, true), nil)
		local init = fs.readFile("src/client/init.client.luau")
		-- State updates (joins, respawns, save loads) never play the equip sound.
		local stateBlock = string.match(init, "R%.StateUpdate%)%.OnClientEvent:Connect(.-)\nend%)") or ""
		T.expectEqual(string.find(stateBlock, "equip.on", 1, true), nil)
	end)

	T.it("main theme: one version per zone, switches on the next bar (G16a)", function()
		T.expectEqual(SoundCatalog.musicKey("Volcano"), "music.Volcano")
		T.expectEqual(SoundCatalog.musicKey("Ocean"), "music.Plaza") -- no own version
		T.expectEqual(SoundCatalog.musicKey(nil), "music.Plaza")
		local bar = SoundCatalog.barSeconds()
		T.expectTrue(math.abs(bar - 2.142857) < 1e-5)
		T.expectEqual(SoundCatalog.untilNextBar(0), 0)
		T.expectTrue(math.abs(SoundCatalog.untilNextBar(1) - (bar - 1)) < 1e-9)
		T.expectTrue(math.abs(SoundCatalog.untilNextBar(bar * 3 + 0.5) - (bar - 0.5)) < 1e-9)
		-- 16 bars make the loop (34.3 s at 112 BPM).
		T.expectTrue(math.abs(16 * bar - SoundCatalog.MUSIC.loopSeconds) < 0.05)
		for _, key in SoundCatalog.MUSIC.versions do
			local e = SoundCatalog.Sounds[key]
			T.expectTrue(e ~= nil and e.group == "Music" and e.loop, key)
		end
	end)

	T.it("children bed: faint everywhere (2D), halved inside Ocean, Volcano and Slime Lab", function()
		local bed = SoundCatalog.Sounds["ambience.children.bed"]
		T.expectTrue(bed ~= nil and bed.group == "Ambience" and bed.loop)
		T.expectEqual(bed.volume, 0.025)
		T.expectTrue(SoundCatalog.Sounds["ambience.ToyMarket"].volume <= SoundCatalog.AMBIENCE.maxVolume)
		T.expectEqual(SoundCatalog.Sounds["ambience.ToyMarket"].volume, 0.08)
		T.expectEqual(SoundMixer.childrenBed({ Plaza = 1, Ocean = 0 }), 1)
		T.expectEqual(SoundMixer.childrenBed({ ToyMarket = 1 }), 1)
		for _, zone in { "Ocean", "Volcano", "SlimeLab" } do
			T.expectEqual(SoundMixer.childrenBed({ [zone] = 1, Plaza = 0 }), 0.5)
		end
	end)
end)
