--!strict
-- Clears content ids that Shared.AssetRules marks as wrong from objects that are not built by
-- code (Studio models in ReplicatedStorage.Assets, things placed by hand in the place file),
-- and warns where they were so they can be removed in Studio for good.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AssetRules = require(ReplicatedStorage.Shared.AssetRules)

local AssetAudit = {}

local function check(instance: Instance): number
	local fixed = 0
	for _, property in AssetRules.CONTENT_PROPERTIES do
		local ok, value = pcall(function()
			return (instance :: any)[property]
		end)
		if ok then
			local reason = AssetRules.problem(property, value)
			if reason then
				local cleared = pcall(function()
					(instance :: any)[property] = ""
				end)
				warn(
					string.format(
						"[AssetAudit] %s.%s = %s (%s)%s",
						instance:GetFullName(),
						property,
						tostring(value),
						reason,
						if cleared then "; cleared" else "; could not clear, remove it in Studio"
					)
				)
				fixed += 1
			end
		end
	end
	return fixed
end

local ROOTS = {
	"Workspace",
	"ReplicatedStorage",
	"ReplicatedFirst",
	"StarterGui",
	"StarterPack",
	"StarterPlayer",
	"Lighting",
	"SoundService",
}

-- Checks everything once (call first, before the world is built and models are cloned).
function AssetAudit.run(): number
	local fixed = 0
	for _, name in ROOTS do
		local ok, root = pcall(function(): Instance
			return game:GetService(name :: any)
		end)
		if ok and root then
			for _, instance in root:GetDescendants() do
				fixed += check(instance)
			end
		end
	end
	return fixed
end

return AssetAudit
