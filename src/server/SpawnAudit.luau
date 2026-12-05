--!strict
-- Turns off every SpawnLocation except MixWorld.PlayerSpawn. A SpawnLocation left over from a
-- Studio template spawned players on top of the cauldron. Logged as [SpawnAudit] in Output
-- (print, not warn: it is expected housekeeping, not a problem in the running game).
-- `isAllowed` is pure and tested with Lune.

local SpawnAudit = {}

SpawnAudit.ALLOWED = "Workspace.MixWorld.PlayerSpawn"

function SpawnAudit.isAllowed(fullName: string): boolean
	return fullName == SpawnAudit.ALLOWED
end

local function check(inst: Instance)
	if inst:IsA("SpawnLocation") and inst.Enabled and not SpawnAudit.isAllowed(inst:GetFullName()) then
		inst.Enabled = false
		print(string.format("[SpawnAudit] disabled stray SpawnLocation %s", inst:GetFullName()))
	end
end

-- Run after the map is built. Later additions (e.g. a model dropped in while testing) too.
function SpawnAudit.run()
	local count = 0
	for _, inst in workspace:GetDescendants() do
		if inst:IsA("SpawnLocation") then
			count += 1
			check(inst)
		end
	end
	print(string.format("[SpawnAudit] %d SpawnLocation(s) checked; only %s stays on", count, SpawnAudit.ALLOWED))
	workspace.DescendantAdded:Connect(function(inst)
		if inst:IsA("SpawnLocation") then
			task.defer(check, inst)
		end
	end)
end

return SpawnAudit
