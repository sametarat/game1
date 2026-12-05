--!strict
-- Finds the functional parts of the map by name, skipping Studio models that may share it
-- (a "MixComputer" Model next to the "MixComputer" Part broke `.Position` reads, 2026-12-05).

local WorldParts = {}

local function find(parent: Instance, name: string): BasePart?
	for _, child in parent:GetChildren() do
		if child.Name == name and child:IsA("BasePart") then
			return child
		end
	end
	return nil
end

-- Waits for the BasePart called `name` under `parent` (nil after `timeout` seconds, if given).
function WorldParts.wait(parent: Instance, name: string, timeout: number?): BasePart?
	local found = find(parent, name)
	local started = os.clock()
	while not found do
		if timeout and os.clock() - started >= timeout then
			return nil
		end
		task.wait(0.1)
		found = find(parent, name)
	end
	return found
end

return WorldParts
