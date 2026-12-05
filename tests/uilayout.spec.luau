-- The UI kit's rules (G17a, docs/ARAYUZ.md): contrast, tap target sizes and touch safe zones on
-- a small phone, a large phone, a tablet and a desktop, plus every button in the client code.
local fs = require("@lune/fs")
local T = require("./TestLib")
local UiLayout = require("../src/shared/UiLayout")

-- Fixed-size buttons in the client code: { file, line, width, height }.
local function fixedButtons(): { { any } }
	local found = {}
	for _, name in fs.readDir("src/client") do
		if string.match(name, "%.luau$") then
			local source = fs.readFile("src/client/" .. name)
			local pos = 1
			while true do
				local s, e
				local best: number?, bestEnd: number? = nil, nil
				for _, opener in { "Ui.button({", "UiKit.button({", 'Ui.make("TextButton"', 'Ui.make("ImageButton"' } do
					local a, b = string.find(source, opener, pos, true)
					if a and (best == nil or a < best) then
						best, bestEnd = a, b
					end
				end
				if not best then
					break
				end
				s, e = best, bestEnd
				local close = string.find(source, "\n%s*}%)", e) or #source
				local block = string.sub(source, e :: number, close)
				local line = select(2, string.gsub(string.sub(source, 1, s :: number), "\n", "")) + 1
				local w, h = string.match(block, "Size = UDim2%.fromOffset%((%d+), (%d+)%)")
				if w then
					table.insert(found, { name, line, tonumber(w), tonumber(h) })
				else
					local rowH = string.match(block, "Size = UDim2%.new%([%d%.]+, %-?%d+, 0, (%d+)%)")
					if rowH then
						table.insert(found, { name, line, 999, tonumber(rowH) })
					end
				end
				pos = (e :: number) + 1
			end
		end
	end
	return found
end

return T.describe("UI kit layout (G17a)", function()
	T.it("text on every surface reaches 4.5:1", function()
		for _, pair in UiLayout.TEXT_ON do
			local text, surface = UiLayout.Palette[pair[1]], UiLayout.Palette[pair[2]]
			T.expectTrue(text ~= nil and surface ~= nil, pair[1] .. " / " .. pair[2])
			local ratio = UiLayout.contrast(text, surface)
			T.expectTrue(ratio >= 4.5, string.format("%s on %s: %.2f", pair[1], pair[2], ratio))
		end
		T.expectTrue(math.abs(UiLayout.contrast("FFFFFF", "000000") - 21) < 1e-9)
	end)

	T.it("touch screens never make a tap target smaller than 44 px", function()
		T.expectTrue(UiLayout.MIN_TARGET * UiLayout.scale(480, 270, true) >= UiLayout.MIN_TOUCH_PX)
		T.expectEqual(UiLayout.scale(1600, 900, false), 1.6)
		T.expectEqual(UiLayout.scale(800, 450, false), 1)
	end)

	T.it("the HUD fits every device: no tiny targets, nothing in a safe zone or off screen", function()
		for _, device in UiLayout.DEVICES do
			local w, h, s = UiLayout.canvas(device.w, device.h, device.touch)
			for _, slots in { 10, 14 } do
				local problems = UiLayout.problems(w, h, s, UiLayout.hud(w, h, slots))
				T.expectEqual(table.concat(problems, "; "), "", device.name)
			end
			-- At least 6 bag slots show without scrolling.
			T.expectTrue(UiLayout.bagColumns(w, h, 14) >= 6, device.name .. " bag columns")
		end
	end)

	T.it("every fixed-size button in the client is at least 48 design px (44 px on a phone)", function()
		local small = {}
		for _, b in fixedButtons() do
			if math.min(b[3], b[4]) < UiLayout.MIN_TARGET then
				table.insert(small, string.format("%s:%d %dx%d", b[1], b[2], b[3], b[4]))
			end
		end
		T.expectEqual(table.concat(small, ", "), "")
		T.expectTrue(#fixedButtons() >= 20, "the scan finds the buttons: " .. #fixedButtons())
	end)
end)
