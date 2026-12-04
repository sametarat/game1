-- Runs every tests/*.spec.luau file. Usage: lune run tests/run
local fs = require("@lune/fs")
local process = require("@lune/process")

local testsDir = "tests"
local files = {}
for _, name in fs.readDir(testsDir) do
	if string.match(name, "%.spec%.luau$") then
		table.insert(files, name)
	end
end
table.sort(files)

local passed, failed = 0, 0
for _, file in files do
	local ok, suiteOrErr = pcall(require, "./" .. string.gsub(file, "%.luau$", ""))
	if not ok then
		failed += 1
		print(string.format("FAIL  %s (load error)\n      %s", file, tostring(suiteOrErr)))
		continue
	end
	local suite = suiteOrErr
	for _, case in suite.cases do
		local caseOk, err = pcall(case.fn)
		if caseOk then
			passed += 1
			print(string.format("PASS  %s > %s", suite.name, case.name))
		else
			failed += 1
			print(string.format("FAIL  %s > %s\n      %s", suite.name, case.name, tostring(err)))
		end
	end
end

print(string.format("\n%d passed, %d failed", passed, failed))
process.exit(if failed > 0 then 1 else 0)
