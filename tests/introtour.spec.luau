local T = require("./TestLib")
local IntroTour = require("../src/shared/IntroTour")
local Strings = require("../src/shared/Strings")
local PlayerData = require("../src/server/PlayerData")

local function ids(steps): string
	local out = {}
	for _, step in steps do
		table.insert(out, step.stop.id)
	end
	return table.concat(out, ",")
end

return T.describe("IntroTour", function()
	T.it("visits the overview, Ocean, Slime Lab, billboard and ends behind the player", function()
		local steps = IntroTour.timeline()
		T.expectEqual(ids(steps), "overview,ocean,slime,billboard,player")
		local last = steps[#steps].stop
		T.expectTrue(last.position == nil and last.lookAt == nil, "last stop follows the player")
		for i = 1, #steps - 1 do
			local stop = steps[i].stop
			T.expectTrue(stop.position ~= nil and #(stop.position :: any) == 3, stop.id .. " position")
			T.expectTrue(stop.lookAt ~= nil and #(stop.lookAt :: any) == 3, stop.id .. " lookAt")
		end
	end)

	T.it("the stops from the brief are exact", function()
		local s = IntroTour.STOPS
		T.expectEqual(table.concat(s[1].position :: any, ","), "0,45,70")
		T.expectEqual(table.concat(s[2].lookAt :: any, ","), "80,2,-2")
		T.expectEqual(table.concat(s[3].position :: any, ","), "-40,10,32")
		T.expectEqual(table.concat(s[4].lookAt :: any, ","), "0,13,-14")
	end)

	T.it("lasts 7-8 seconds, steps back to back", function()
		local steps, total = IntroTour.timeline()
		T.expectTrue(total >= 7 and total <= IntroTour.MAX_SECONDS, "total " .. total)
		local t = 0
		for _, step in steps do
			T.expectTrue(math.abs(step.startAt - t) < 1e-9, step.stop.id .. " start")
			T.expectTrue(step.move >= 0 and step.hold > 0, step.stop.id .. " times")
			t += step.move + step.hold
		end
	end)

	T.it("reduce effects plays the same stops in 4 seconds", function()
		local steps, total = IntroTour.timeline(true)
		T.expectEqual(ids(steps), "overview,ocean,slime,billboard,player")
		T.expectTrue(math.abs(total - IntroTour.REDUCED_SECONDS) < 1e-6, "reduced total " .. total)
	end)

	T.it("a new stop is one line: the timeline takes any list", function()
		local list = table.clone(IntroTour.STOPS)
		table.insert(list, #list, {
			id = "portal",
			position = { 0, 20, -60 },
			lookAt = { 0, 10, -90 },
			textKey = "intro.go",
			move = 0.5,
			hold = 0.3,
		})
		local steps = IntroTour.timeline(false, list)
		T.expectEqual(ids(steps), "overview,ocean,slime,billboard,portal,player")
	end)

	T.it("every stop has its text in English and Turkish", function()
		for _, stop in IntroTour.STOPS do
			T.expectTrue(Strings.Tables.en[stop.textKey] and Strings.Tables.tr[stop.textKey], stop.textKey)
		end
		T.expectTrue(Strings.Tables.tr["intro.skip"] == "Atla ▶")
	end)

	T.it("plays once: only for a player who has not seen it and has never mixed", function()
		T.expectTrue(IntroTour.shouldPlay(false, 0))
		T.expectTrue(IntroTour.shouldPlay(nil, nil))
		T.expectTrue(not IntroTour.shouldPlay(true, 0))
		T.expectTrue(not IntroTour.shouldPlay(false, 4), "players from before the tour are not sent through it")
	end)

	T.it("introSeen is saved, only turns on, and survives sanitize", function()
		local d = PlayerData.newTemplate()
		T.expectEqual(d.introSeen, false)
		T.expectTrue(PlayerData.markIntroSeen(d))
		T.expectTrue(not PlayerData.markIntroSeen(d), "second call changes nothing")
		PlayerData.sanitize(d)
		T.expectEqual(d.introSeen, true)
		T.expectEqual(PlayerData.toClientState(d, 0).introSeen, true)
		local old: any = PlayerData.newTemplate()
		old.introSeen = "yes" -- bad saved value
		PlayerData.sanitize(old)
		T.expectEqual(old.introSeen, false)
	end)
end)
