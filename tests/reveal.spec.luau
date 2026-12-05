local T = require("./TestLib")
local Reveal = require("../src/shared/Reveal")
local Strings = require("../src/shared/Strings")

local function names(steps): string
	local out = {}
	for _, step in steps do
		table.insert(out, step.name)
	end
	return table.concat(out, ",")
end

local function near(a: number, b: number, tolerance: number): boolean
	return math.abs(a - b) <= tolerance
end

return T.describe("Reveal", function()
	T.it("a new discovery takes about 2.2 s with shake, card, name, banner and flight", function()
		for _, rarity in { "Common", "Rare", "Epic" } do
			local t = Reveal.timeline(true, rarity)
			T.expectEqual(names(t.steps), "shake,card,name,banner,fly")
			T.expectTrue(near(t.total, 2.2, 0.25), rarity .. " " .. t.total)
			T.expectEqual(t.flyAt, (Reveal.step(t, "fly") :: any).at)
		end
	end)

	T.it("a known recipe takes about 0.8 s: card and flight, no banner or shake", function()
		local t = Reveal.timeline(false, "Rare")
		T.expectEqual(names(t.steps), "card,name,fly")
		T.expectTrue(near(t.total, 0.8, 0.1), tostring(t.total))
	end)

	T.it("steps are in time order and the card is open before the name", function()
		local t = Reveal.timeline(true, "Epic")
		for i = 2, #t.steps do
			T.expectTrue(t.steps[i].at >= t.steps[i - 1].at, t.steps[i].name)
		end
		T.expectTrue((Reveal.step(t, "card") :: any).at < (Reveal.step(t, "name") :: any).at)
	end)

	T.it("the shake is gentle (at most 2 px, 0.15 s)", function()
		T.expectTrue(Reveal.SHAKE_PIXELS <= 2)
		T.expectTrue(Reveal.SHAKE_SECONDS <= 0.15)
	end)

	T.it("reduced effects drop the shake and shorten everything", function()
		local normal = Reveal.timeline(true, "Common")
		local reduced = Reveal.timeline(true, "Common", true)
		T.expectTrue(Reveal.step(reduced, "shake") == nil)
		T.expectTrue(reduced.total < normal.total)
		T.expectTrue(reduced.flyAt < normal.flyAt)
	end)

	T.it("tapping skips straight to the flight", function()
		local t = Reveal.timeline(true, "Epic")
		local rest = Reveal.skip(t, 0.3)
		T.expectEqual(names(rest), "fly")
		T.expectEqual(rest[1].at, 0.3)
	end)

	T.it("banner: new, first on the server, first in the world; none for a known recipe", function()
		T.expectEqual(Reveal.bannerKey(false, false), nil)
		T.expectEqual(Reveal.bannerKey(true, false), "reveal.bannerNew")
		T.expectEqual(Reveal.bannerKey(true, true), "reveal.bannerServerFirst")
		T.expectEqual(Reveal.bannerKey(true, true, true), "reveal.bannerWorldFirst")
		for _, key in { "reveal.bannerNew", "reveal.bannerServerFirst", "reveal.bannerWorldFirst" } do
			T.expectTrue(Strings.Tables.en[key] and Strings.Tables.tr[key], key)
		end
	end)

	T.it("only a new discovery gets the camera move and the silhouette", function()
		T.expectTrue(Reveal.intro(true).cinematic and Reveal.intro(true).silhouette)
		T.expectTrue(not Reveal.intro(false).cinematic and not Reveal.intro(false).silhouette)
	end)
end)
