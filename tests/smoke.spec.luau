-- Smoke test: makes sure the runner works and shared modules load outside Roblox.
local T = require("./TestLib")
local Config = require("../src/shared/Config")

return T.describe("smoke", function()
	T.it("loads a shared module", function()
		T.expectEqual(type(Config.Remotes), "table")
	end)
end)
