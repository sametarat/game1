-- Smoke test: makes sure the runner works and shared modules load outside Roblox.
local T = require("./TestLib")
local Hello = require("../src/shared/Hello")

return T.describe("smoke", function()
	T.it("loads a shared module", function()
		T.expectEqual(type(Hello), "function")
	end)
end)
