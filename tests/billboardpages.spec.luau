local T = require("./TestLib")
local BillboardPages = require("../src/shared/BillboardPages")
local DiscoveryFeed = require("../src/shared/DiscoveryFeed")
local Strings = require("../src/shared/Strings")

local function translator(locale: string)
	return function(key: string, params: any): string
		return Strings.get(locale, key, params)
	end
end

local EMPTY = { recent = {}, top = {} }

return T.describe("Billboard pages (G12f)", function()
	T.it("empty pages are skipped; the slogan is always there", function()
		T.expectEqual(table.concat(BillboardPages.available(EMPTY), ","), "slogan")
		T.expectEqual(BillboardPages.nextPage(nil, EMPTY), "slogan")
		T.expectEqual(BillboardPages.nextPage("slogan", EMPTY), "slogan")
		T.expectEqual(BillboardPages.nextPage("discovery", EMPTY), "slogan")

		local feed = DiscoveryFeed.new()
		DiscoveryFeed.addMix(feed, "Ayse", "Kitten", "Rocket", "Gloop", false, nil)
		local snap = DiscoveryFeed.snapshot(feed, 30)
		T.expectEqual(table.concat(BillboardPages.available(snap), ","), "mixes,slogan,counter")
		T.expectEqual(BillboardPages.nextPage("mixes", snap), "slogan")
		T.expectEqual(BillboardPages.nextPage("slogan", snap), "counter")
		T.expectEqual(BillboardPages.nextPage("counter", snap), "mixes")

		DiscoveryFeed.add(feed, "discovery", 1, "Ayse", "PlushShark", "Rare")
		snap = DiscoveryFeed.snapshot(feed, 30)
		T.expectEqual(#BillboardPages.available(snap), 5)
	end)

	T.it("the priority queue keeps at most the 5 newest events, oldest first", function()
		local q = {}
		for i = 1, 8 do
			BillboardPages.push(q, i)
		end
		T.expectEqual(#q, BillboardPages.MAX_PRIORITY)
		T.expectEqual(BillboardPages.pop(q), 4)
		T.expectEqual(BillboardPages.pop(q), 5)
		T.expectEqual(#q, 3)
		BillboardPages.pop(q)
		BillboardPages.pop(q)
		BillboardPages.pop(q)
		T.expectEqual(BillboardPages.pop(q), nil)
	end)

	T.it("mix updates go out at most twice a second", function()
		T.expectEqual(BillboardPages.publishDelay(-math.huge, 10), 0)
		T.expectEqual(BillboardPages.publishDelay(10, 10), 0.5)
		T.expectTrue(math.abs(BillboardPages.publishDelay(10, 10.2) - 0.3) < 1e-9)
		T.expectEqual(BillboardPages.publishDelay(10, 11), 0)
	end)

	T.it("the feed counts mixes and distinct recipes; eggs count but are not listed", function()
		local feed = DiscoveryFeed.new()
		DiscoveryFeed.addMix(feed, "A", "Kitten", "Rocket", "AstroKitty", true, "Kitten+Rocket")
		DiscoveryFeed.addMix(feed, "B", "Kitten", "Rocket", "AstroKitty", false, "Kitten+Rocket")
		DiscoveryFeed.addMix(feed, "C", "Kitten", "Kitten", "Gloop", false, nil)
		DiscoveryFeed.addMix(feed, "D", "Slime", "Rocket", nil, false, "Rocket+Slime")
		DiscoveryFeed.addMix(feed, "E", "Slime", "Slime", "Gloop", false, nil)
		local snap = DiscoveryFeed.snapshot(feed, 30)
		T.expectEqual(snap.mixCount, 5)
		T.expectEqual(snap.found, 2)
		T.expectEqual(snap.total, 30)
		T.expectEqual(#snap.mixes, DiscoveryFeed.MIX_COUNT)
		T.expectEqual(snap.mixes[1].name, "E")
	end)

	T.it("every page has text in every language; Gloop is funny, firsts get a star", function()
		local feed = DiscoveryFeed.new()
		DiscoveryFeed.add(feed, "discovery", 1, "Ayse", "PlushShark", "Rare")
		DiscoveryFeed.addMix(feed, "Ayse", "Kitten", "Rocket", "PlushShark", true, "x")
		DiscoveryFeed.addMix(feed, "Ali", "Kitten", "Kitten", "Gloop", false, nil)
		DiscoveryFeed.addMix(feed, "Can", "Kitten", "Rocket", "PlushShark", false, "x")
		local snap = DiscoveryFeed.snapshot(feed, 30)
		for locale in Strings.Tables do
			local t = translator(locale)
			for _, page in BillboardPages.ORDER do
				if page ~= "discovery" then
					local title, lines = BillboardPages.texts(page, snap, t, 1)
					T.expectTrue(title ~= "" and not string.find(title, "billboard.", 1, true), locale .. " " .. page)
					T.expectTrue(#lines > 0, locale .. " " .. page)
					for _, line in lines do
						T.expectTrue(line ~= "" and not string.find(line, "{", 1, true), locale .. " " .. line)
					end
				end
			end
			local _, mixes = BillboardPages.texts("mixes", snap, t, 1)
			-- newest first, 2 shown: Can (plain result: its icon), Ali (Gloop)
			T.expectEqual(#mixes, BillboardPages.MIX_LINES)
			T.expectTrue(string.find(mixes[2], "🫠", 1, true) ~= nil, locale)
			T.expectTrue(string.find(mixes[1], "⭐", 1, true) == nil, locale)
			T.expectTrue(string.find(BillboardPages.mixLine(snap.mixes[3], t), "⭐", 1, true) ~= nil, locale)
			local _, slogan = BillboardPages.texts("slogan", snap, t, 1)
			T.expectTrue(string.find(slogan[1], "30", 1, true) ~= nil, locale)
			local _, counter = BillboardPages.texts("counter", snap, t, 1)
			T.expectTrue(string.find(counter[1], "3", 1, true) ~= nil, locale)
		end
	end)

	T.it("the slogan's calls rotate", function()
		T.expectEqual(BillboardPages.sloganCall(1), "billboard.call1")
		T.expectEqual(BillboardPages.sloganCall(2), "billboard.call2")
		T.expectEqual(BillboardPages.sloganCall(3), "billboard.call3")
		T.expectEqual(BillboardPages.sloganCall(4), "billboard.call1")
	end)

	T.it("long names are cut so lines stay big; pages stay long enough to read", function()
		T.expectEqual(BillboardPages.shortName("Ayşe"), "Ayşe")
		T.expectEqual(BillboardPages.shortName("ÇokUzunBirİsimVar"), "ÇokUzunBirİs…")
		T.expectTrue(BillboardPages.secondsFor("mixes") >= 10)
		for _, page in BillboardPages.ORDER do
			T.expectTrue(BillboardPages.secondsFor(page) >= 5, page)
		end
	end)
end)
