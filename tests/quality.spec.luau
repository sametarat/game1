local fs = require("@lune/fs")
local T = require("./TestLib")
local Quality = require("../src/shared/Quality")

return T.describe("Performance budget (7d)", function()
	T.it("quality levels 1-3 are low; Automatic and 4-10 are normal", function()
		T.expectTrue(Quality.isLow(1))
		T.expectTrue(Quality.isLow(3))
		T.expectTrue(not Quality.isLow(4))
		T.expectTrue(not Quality.isLow(10))
		T.expectTrue(not Quality.isLow(0))
		T.expectTrue(not Quality.isLow(nil))
	end)

	T.it("particle rates and bursts are capped, and lower on low quality", function()
		T.expectEqual(Quality.rate(40, false), Quality.MAX_RATE)
		T.expectEqual(Quality.rate(8, false), 8)
		T.expectEqual(Quality.rate(40, true), Quality.MAX_RATE * Quality.LOW_FACTOR)
		T.expectEqual(Quality.rate(-3, false), 0)
		T.expectEqual(Quality.burst(100, false), Quality.MAX_BURST)
		T.expectEqual(Quality.burst(30, true), 12)
		T.expectEqual(Quality.burst(1, true), 1)
		T.expectEqual(Quality.burst(0, true), 0)
		T.expectEqual(Quality.lightBrightness(2, true), 1)
		T.expectEqual(Quality.lightBrightness(2, false), 2)
	end)

	-- Every RenderStepped/Heartbeat/Stepped hookup in the client, by file. All but the egg arrow
	-- are short effects that disconnect themselves; nothing new may run every frame for good.
	T.it("per-frame hookups stay within the listed budget", function()
		local allowed = {
			["Effects.luau"] = 5, -- ingredient drop, egg flight, pipe flow, cauldron shake, reveal (all temporary)
			["Hud.luau"] = 1, -- result model spin while the card shows (temporary)
			["EggHunt.luau"] = 1, -- off-screen arrow to the player's own egg (only while an egg exists)
			["BoutiqueView.luau"] = 1, -- 3D preview turn, only while the character screen is open
			["Pets.luau"] = 1, -- every pet's movement (G14): one loop for all pets, far ones skipped
		}
		for _, name in fs.readDir("src/client") do
			if string.match(name, "%.luau$") then
				local source = fs.readFile("src/client/" .. name)
				local count = 0
				for _ in string.gmatch(source, "RunService%.%a+:Connect") do
					count += 1
				end
				for _ in string.gmatch(source, "BindToRenderStep") do
					count += 1
				end
				T.expectTrue(count <= (allowed[name] or 0), name .. " has " .. count .. " per-frame hookups")
			end
		end
	end)
end)
