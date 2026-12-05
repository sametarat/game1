--!strict
-- Clears content ids that Shared.AssetRules marks as wrong from objects that are not built by
-- code (Studio models in ReplicatedStorage.Assets, things placed by hand in the place file),
-- and warns where they were so they can be removed in Studio for good.

local MarketplaceService = game:GetService("MarketplaceService")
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

-- [AssetMeshes]: which Studio model (ReplicatedStorage.Assets.Models) uses which mesh/texture
-- ids, one line per model; docs/ASSETS.md explains how to read it. Ids in the series that a
-- proxy is known to block (AssetRules.BLOCKED_PREFIXES) are marked "(blocked here?)".
function AssetAudit.meshReport(): number
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("Models")
	if not models then
		print("[AssetMeshes] no ReplicatedStorage.Assets.Models: every model is a code-built placeholder (no meshes)")
		return 0
	end
	local count = 0
	for _, model in models:GetChildren() do
		local ids = {}
		for _, d in model:GetDescendants() do
			local values: { string } = {}
			if d:IsA("MeshPart") then
				values = { d.MeshId, d.TextureID }
			elseif d:IsA("SpecialMesh") then
				values = { d.MeshId, d.TextureId }
			end
			for _, v in values do
				if v ~= "" then
					local mark = if AssetRules.isBlockedSeries(v) then " (blocked here?)" else ""
					ids[v .. mark] = true
				end
			end
		end
		local list = {}
		for id in ids do
			table.insert(list, id)
		end
		table.sort(list)
		print(
			string.format(
				"[AssetMeshes] %s: %s",
				model.Name,
				if #list == 0 then "no meshes" else table.concat(list, ", ")
			)
		)
		count += 1
	end
	task.spawn(AssetAudit.ownerReport, models)
	return count
end

-- [AssetOwners]: who owns each mesh/texture id and whether this game may load it. A mesh owned
-- by another account that is not public (not on the Creator Store as free to use) loads only
-- for its owner; that is one reason a model can stay invisible. One line per id; runs in the
-- background (one web call per id, with pcall), only in Studio and on the test place.
function AssetAudit.ownerReport(models: Instance)
	local seen: { [string]: boolean } = {}
	for _, d in models:GetDescendants() do
		local values: { string } = {}
		if d:IsA("MeshPart") then
			values = { d.MeshId, d.TextureID }
		elseif d:IsA("SpecialMesh") then
			values = { d.MeshId, d.TextureId }
		end
		for _, v in values do
			local id = tonumber(string.match(v, "(%d+)$"))
			if id and not seen[v] then
				seen[v] = true
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(id)
				end)
				if ok and type(info) == "table" then
					local creator = info.Creator or {}
					print(
						string.format(
							"[AssetOwners] %d: owner %s (%s), public domain %s, type %s",
							id,
							tostring(creator.Name),
							tostring(creator.CreatorType),
							tostring(info.IsPublicDomain),
							tostring(info.AssetTypeId)
						)
					)
				else
					print(string.format("[AssetOwners] %d: no info (%s)", id, tostring(info)))
				end
			end
		end
	end
end

return AssetAudit
