-- Every ingredient and result shows an icon that Roblox can draw. Roblox's emoji font does not
-- have the newest emoji (🧋 from Emoji 13 showed as an empty box), so icons must stay at
-- Emoji 12 or older.
local T = require("./TestLib")
local Catalog = require("../src/shared/Catalog")
local FlyTarget = require("../src/shared/FlyTarget")

-- Code point ranges added in Emoji 13.0 and later (not drawn by Roblox).
local TOO_NEW = {
	{ 0x1F6D6, 0x1F6DF },
	{ 0x1F6FB, 0x1F6FF },
	{ 0x1F7F0, 0x1F7F0 },
	{ 0x1F90C, 0x1F90C },
	{ 0x1F972, 0x1F972 },
	{ 0x1F977, 0x1F979 },
	{ 0x1F9A3, 0x1F9A4 },
	{ 0x1F9AB, 0x1F9AD },
	{ 0x1F9CB, 0x1F9CC },
	{ 0x1FA74, 0x1FA7F },
	{ 0x1FA83, 0x1FA8F },
	{ 0x1FA96, 0x1FAFF },
}

local function problem(icon: string?): string?
	if type(icon) ~= "string" or icon == "" or string.match(icon, "^%s*$") then
		return "empty"
	end
	local visible = 0
	for _, code in utf8.codes(icon) do
		for _, range in TOO_NEW do
			if code >= range[1] and code <= range[2] then
				return string.format("U+%X is too new for Roblox", code)
			end
		end
		-- Variation selectors and joiners do not count as something drawn.
		if code ~= 0xFE0F and code ~= 0x200D then
			visible += 1
		end
	end
	return if visible == 0 then "nothing drawable" else nil
end

return T.describe("Icons", function()
	T.it("every ingredient and special element has a drawable icon", function()
		for _, id in Catalog.allIngredients() do
			local p = problem(Catalog.IngredientInfo[id].icon)
			T.expectEqual(p, nil, id .. ": " .. tostring(p))
		end
	end)

	T.it("every result has a drawable icon in the bag, panels and flights", function()
		for id in Catalog.Results do
			local icon = FlyTarget.icon(id)
			T.expectTrue(icon ~= "❔", id .. " has no icon")
			local p = problem(icon)
			T.expectEqual(p, nil, id .. ": " .. tostring(p))
		end
	end)

	T.it("the check catches empty and too-new icons", function()
		T.expectEqual(problem(""), "empty")
		T.expectEqual(problem(nil), "empty")
		T.expectEqual(problem("🧋"), "U+1F9CB is too new for Roblox")
		T.expectEqual(problem("🥤"), nil)
	end)
end)
