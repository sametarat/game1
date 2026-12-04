-- Minimal test helpers for Lune.
local TestLib = {}

export type Suite = {
	name: string,
	cases: { { name: string, fn: () -> () } },
}

local currentSuite: Suite? = nil

function TestLib.describe(name: string, body: () -> ()): Suite
	local suite: Suite = { name = name, cases = {} }
	currentSuite = suite
	body()
	currentSuite = nil
	return suite
end

function TestLib.it(name: string, fn: () -> ())
	assert(currentSuite, "it() must be called inside describe()")
	table.insert(currentSuite.cases, { name = name, fn = fn })
end

local function fmt(value: any): string
	if type(value) == "string" then
		return string.format("%q", value)
	end
	return tostring(value)
end

function TestLib.expectEqual(actual: any, expected: any, message: string?)
	if actual ~= expected then
		error(
			string.format("%sexpected %s, got %s", if message then message .. ": " else "", fmt(expected), fmt(actual)),
			2
		)
	end
end

function TestLib.expectTrue(value: any, message: string?)
	if not value then
		error(message or "expected value to be truthy", 2)
	end
end

return TestLib
