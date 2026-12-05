local T = require("./TestLib")
local AssetRules = require("../src/shared/AssetRules")

return T.describe("AssetRules", function()
	T.it("finds the sound id used as an image or texture, in every id format", function()
		T.expectTrue(AssetRules.problem("Image", "rbxassetid://203785492") ~= nil)
		T.expectTrue(AssetRules.problem("Texture", "http://www.roblox.com/asset/?id=203785492") ~= nil)
		T.expectTrue(AssetRules.problem("TextureID", "203785492") ~= nil)
	end)

	T.it("leaves it alone as a sound, and other ids and empty values alone", function()
		T.expectEqual(AssetRules.problem("SoundId", "rbxassetid://203785492"), nil)
		T.expectEqual(AssetRules.problem("Image", "rbxassetid://2037854920"), nil)
		T.expectEqual(AssetRules.problem("Image", ""), nil)
		T.expectEqual(AssetRules.problem("Image", nil), nil)
		T.expectEqual(AssetRules.problem("Texture", "rbxasset://textures/particles/sparkles_main.dds"), nil)
	end)

	T.it("no code in the game uses a bad id", function()
		local fs = require("@lune/fs")
		local bad = {}
		local function scan(dir: string)
			for _, name in fs.readDir(dir) do
				local path = dir .. "/" .. name
				if fs.isDir(path) then
					scan(path)
				elseif string.match(name, "%.luau$") and name ~= "AssetRules.luau" then
					local source = fs.readFile(path)
					for id in AssetRules.BAD_IDS do
						if string.find(source, id, 1, true) then
							table.insert(bad, path)
						end
					end
				end
			end
		end
		scan("src")
		T.expectEqual(table.concat(bad, ", "), "")
	end)
end)
