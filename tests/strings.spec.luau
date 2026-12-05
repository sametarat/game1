local fs = require("@lune/fs")
local T = require("./TestLib")
local Strings = require("../src/shared/Strings")
local Catalog = require("../src/shared/Catalog")
local MapLayout = require("../src/shared/MapLayout")

-- All Lua files under a folder.
local function luaFiles(dir: string, out: { string })
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			luaFiles(path, out)
		elseif string.match(name, "%.luau$") then
			table.insert(out, path)
		end
	end
	return out
end

return T.describe("Strings", function()
	T.it("every key exists in en and tr, and tr has no extra keys", function()
		for _, key in Strings.keys() do
			T.expectTrue(Strings.Tables.tr[key], "missing tr: " .. key)
		end
		for key in Strings.Tables.tr do
			T.expectTrue(Strings.Tables.en[key], "tr key not in en: " .. key)
		end
	end)

	T.it("names every ingredient, result and zone", function()
		for _, id in Catalog.allIngredients() do
			T.expectTrue(Strings.Tables.en["ingredient." .. id], id)
		end
		for id in Catalog.Results do
			T.expectTrue(Strings.Tables.en["result." .. id], id)
		end
		for _, zone in MapLayout.Zones do
			T.expectTrue(Strings.Tables.en["zone." .. zone.id], zone.id)
		end
	end)

	T.it("resolves locales and falls back to English", function()
		T.expectEqual(Strings.resolveLocale("tr-tr"), "tr")
		T.expectEqual(Strings.resolveLocale("TR"), "tr")
		T.expectEqual(Strings.resolveLocale("en-us"), "en")
		T.expectEqual(Strings.resolveLocale("de-de"), "en")
		T.expectEqual(Strings.resolveLocale(nil), "en")
		T.expectEqual(Strings.get("de", "mix.button"), Strings.Tables.en["mix.button"])
		Strings.Tables.en["test.onlyEnglish"] = "Hello"
		T.expectEqual(Strings.get("tr", "test.onlyEnglish"), "Hello")
		Strings.Tables.en["test.onlyEnglish"] = nil
		T.expectEqual(Strings.get("tr", "no.such.key"), "no.such.key")
	end)

	T.it("fills parameters", function()
		T.expectEqual(Strings.get("en", "status.pair", { a = "Kitten", b = "Rocket" }), "Kitten + Rocket = ???")
		T.expectEqual(Strings.get("tr", "hud.book", { percent = 40 }), "📖 Kitap %40")
		T.expectEqual(Strings.get("en", "status.pair", { a = "X" }), "X + {b} = ???")
		T.expectEqual(Strings.get("en", "shop.buy", { price = 5 }), "Buy  5 🪙")
	end)

	T.it("every text key used in the code exists", function()
		local missing = {}
		for _, path in luaFiles("src", {}) do
			local source = fs.readFile(path)
			for _, pattern in { 'L%.t%("([%w%.]+)"', 'TextKey", "([%w%.]+)"', 'textKey = "([%w%.]+)"' } do
				for key in string.gmatch(source, pattern) do
					-- "prefix." .. id keys are checked by the naming test above.
					if string.sub(key, -1) ~= "." and not Strings.Tables.en[key] then
						table.insert(missing, path .. ": " .. key)
					end
				end
			end
		end
		T.expectEqual(table.concat(missing, ", "), "")
	end)

	T.it("no hard-coded sentences in the client UI", function()
		-- UI text must come from Strings: flag `Text = "Some words"` literals in client code.
		local found = {}
		for _, path in luaFiles("src/client", {}) do
			local source = fs.readFile(path)
			for literal in string.gmatch(source, 'Text = "([^"]*)"') do
				if string.match(literal, "%a%a") then
					table.insert(found, path .. ": " .. literal)
				end
			end
		end
		T.expectEqual(table.concat(found, ", "), "")
	end)
end)
