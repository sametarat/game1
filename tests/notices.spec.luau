local T = require("./TestLib")
local fs = require("@lune/fs")
local Strings = require("../src/shared/Strings")

return T.describe("Notices (G12c)", function()
	T.it("every notice code the server sends has a text in every language", function()
		local source = fs.readFile("src/server/GameService.luau")
		local block = string.match(source, "local NOTICE_CODES[^\n]*= (%b{})") :: string
		local count = 0
		for code in string.gmatch(block, "(%w+) = true") do
			count += 1
			for locale, tbl in Strings.Tables do
				T.expectTrue(tbl["notice." .. code] ~= nil, locale .. " notice." .. code)
			end
		end
		T.expectTrue(count >= 10)
	end)

	T.it("the coin message says the price, the balance and what to do", function()
		for locale in Strings.Tables do
			local text = Strings.get(locale, "notice.NotEnoughCoinsFor", { price = 40, coins = 12 })
			T.expectTrue(string.find(text, "40", 1, true) ~= nil, locale)
			T.expectTrue(string.find(text, "12", 1, true) ~= nil, locale)
			T.expectTrue(string.find(Strings.get(locale, "shop.missing", { missing = 28 }), "28", 1, true) ~= nil)
		end
	end)

	T.it("notices sit in their own layer above every panel", function()
		local hud = fs.readFile("src/client/Hud.luau")
		local order = tonumber(string.match(hud, 'Name = "MixNotices".-DisplayOrder = (%d+)'))
		local boutique = fs.readFile("src/client/BoutiqueView.luau")
		for value in string.gmatch(boutique, "DisplayOrder = (%d+)") do
			T.expectTrue(order ~= nil and order > tonumber(value) :: number, "notice layer above the boutique")
		end
	end)
end)
