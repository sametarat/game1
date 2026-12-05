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

	T.it("between stops the camera swings high (~25 studs), never skimming past the Mix Computer", function()
		local MapLayout = require("../src/shared/MapLayout")
		local computer = { MapLayout.COMPUTER[1], 4, MapLayout.COMPUTER[2] }
		local stops = IntroTour.STOPS
		for i = 2, #stops do
			local from, to = stops[i - 1].position, stops[i].position
			if from and to then
				local mid = IntroTour.arcPoint(from, to, 0.5)
				T.expectTrue(mid[2] >= math.min(IntroTour.ARC_HEIGHT, math.max(from[2], to[2])) - 0.01, stops[i].id)
				local function away(p: { number }): number
					return math.sqrt((p[1] - computer[1]) ^ 2 + (p[2] - computer[2]) ^ 2 + (p[3] - computer[3]) ^ 2)
				end
				-- No closer than 12 studs, unless a stop itself is that close (the billboard shot).
				local limit = math.min(12, away(from), away(to)) - 0.01
				for k = 0, 20 do
					local p = IntroTour.arcPoint(from, to, k / 20)
					local d = away(p)
					T.expectTrue(d >= limit, string.format("%s passes %.1f studs from the computer", stops[i].id, d))
					T.expectTrue(p[2] >= math.min(from[2], to[2]) - 0.01, stops[i].id .. " dips below its ends")
				end
			end
		end
		-- Ocean -> Slime Lab in particular peaks at the waypoint height over the plaza.
		local ocean, slime = stops[2].position :: { number }, stops[3].position :: { number }
		local mid = IntroTour.arcPoint(ocean, slime, 0.5)
		T.expectTrue(math.abs(mid[2] - 25) < 0.01)
		-- Ends are exact; a move that starts high stays straight.
		local a = IntroTour.arcPoint(ocean, slime, 0)
		T.expectEqual(a[1], ocean[1])
		T.expectEqual(a[2], ocean[2])
		local straight = IntroTour.arcPoint({ 0, 45, 70 }, { 48, 9, 30 }, 0.5)
		T.expectTrue(math.abs(straight[2] - 27) < 0.01)
	end)
end)
