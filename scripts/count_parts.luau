-- Counts the map's parts without Studio: runs Server.MapBuilder (plus the Hidden Discovery Spot
-- anchors) on Lune's Roblox instance library with small stubs for engine services, then prints
-- part totals per top-level folder and the render settings (CastShadow, CanCollide, ...).
-- Usage: lune run scripts/count_parts
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local game = roblox.Instance.new("DataModel")
local workspace = game:GetService("Workspace")
local rs = game:GetService("ReplicatedStorage")

local stubTween = {
	Create = function()
		return { Play = function() end, Cancel = function() end, Completed = { Connect = function() end } }
	end,
}
local stubPlayers = {
	CreateHumanoidModelFromDescription = function()
		error("no humanoid rigs in Lune")
	end,
	GetPlayers = function()
		return {}
	end,
}
local services = { TweenService = stubTween, Players = stubPlayers }
local gameProxy = setmetatable({}, {
	__index = function(_, key)
		if key == "GetService" then
			return function(_, name)
				return services[name] or game:GetService(name)
			end
		end
		return (game :: any)[key]
	end,
})

-- Module path markers: script.Parent.X and ReplicatedStorage.Shared.X resolve to files.
local loaded = {}
local function marker(dir: string)
	return setmetatable({ __dir = dir }, {
		__index = function(self, key)
			local dir = rawget(self, "__dir")
			if key == "Parent" then
				return marker(string.match(dir, "^(.*)/[^/]+$") or "src")
			end
			-- Folder modules (Shared.Zones): list the module files next to init.luau.
			if key == "GetChildren" then
				return function()
					local children = {}
					for _, name in fs.readDir(dir) do
						local base = string.match(name, "^(.+)%.luau$")
						if base and base ~= "init" then
							table.insert(children, marker(dir .. "/" .. base))
						end
					end
					return children
				end
			end
			if key == "IsA" then
				return function()
					return true
				end
			end
			return marker(rawget(self, "__dir") .. "/" .. key)
		end,
	})
end
local loadModule
local function req(target)
	if type(target) == "table" and rawget(target, "__dir") then
		local path = rawget(target, "__dir") .. ".luau"
		if not fs.isFile(path) then
			path = rawget(target, "__dir") .. "/init.luau"
		end
		return loadModule(path)
	end
	error("unsupported require " .. tostring(target))
end
-- ReplicatedStorage.Shared -> src/shared; keep Assets lookups empty (no Studio models here).
services.ReplicatedStorage = setmetatable({}, {
	__index = function(_, key)
		if key == "Shared" then
			return marker("src/shared")
		end
		if key == "FindFirstChild" or key == "WaitForChild" then
			return function()
				return nil
			end
		end
		return (rs :: any)[key]
	end,
})
function loadModule(path: string)
	if loaded[path] then
		return loaded[path]
	end
	local source = fs.readFile(path)
	-- Lune parts have no derived Position property; read it through the CFrame.
	source = string.gsub(source, "return counter%.Position", "return counter.CFrame.Position")
	-- Animation hookups (bobbing balloons etc.) are skipped: they add no parts.
	source = string.gsub(source, "local start = balloon:GetPivot%(%)", "local start = CFrame.new()")
	source = string.gsub(source, "bob%.Changed:Connect%(", "local _ = (function(...) end)(")
	local env = setmetatable({
		game = gameProxy,
		workspace = workspace,
		script = marker((string.gsub(string.gsub(path, "/init%.luau$", ""), "%.luau$", ""))),
		require = req,
		Instance = roblox.Instance,
		Vector3 = roblox.Vector3,
		Vector2 = roblox.Vector2,
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
		ColorSequence = roblox.ColorSequence,
		ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		NumberSequence = roblox.NumberSequence,
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		NumberRange = roblox.NumberRange,
		UDim2 = roblox.UDim2,
		UDim = roblox.UDim,
		Enum = roblox.Enum,
		Random = {
			new = function()
				return {
					NextNumber = function()
						return 0.5
					end,
					NextInteger = function(_, a)
						return a
					end,
				}
			end,
		},
		task = { spawn = function() end, delay = function() end, wait = function() end, defer = function() end },
		warn = function() end,
		TweenInfo = {
			new = function()
				return {}
			end,
		},
		typeof = roblox.typeof or typeof,
	}, { __index = _G })
	local fn = luau.load(luau.compile(source), { debugName = path, environment = env })
	local result = fn()
	loaded[path] = result
	return result
end

-- Models: no Studio models here, and Lune's Model has no geometry methods. Same part counts as
-- the real placeholders: an ingredient's shape, or a result's two shapes; map objects -> nil.
do
	local Shapes = loadModule("src/shared/Shapes.luau")
	local Catalog = loadModule("src/shared/Catalog.luau")
	local function make(id: string)
		local specs = {}
		if Shapes.Ingredients[id] then
			specs = Shapes.Ingredients[id]
		elseif Catalog.Results[id] then
			local v = Catalog.Results[id].visual
			specs = table.clone(Shapes.Ingredients[v.base])
			if v.extra then
				for _, spec in Shapes.Ingredients[v.extra] do
					table.insert(specs, spec)
				end
			end
		else
			return nil
		end
		local model = roblox.Instance.new("Model")
		model.Name = id
		for _ in specs do
			local part = roblox.Instance.new("Part")
			part.Parent = model
		end
		return model
	end
	loaded["src/shared/Models.luau"] = {
		SIZE = { Ingredient = 2, Pet = 2, Gear = 1.5 },
		get = function()
			return nil
		end,
		make = make,
		place = function(id, _, _, parent, collide)
			local model = make(id)
			if model then
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = collide == true
						d.CanTouch = false
						if not collide then
							d.CanQuery = false
						end
					end
				end
				model.Parent = parent
			end
			return model
		end,
	}
end

local MapBuilder = loadModule("src/server/MapBuilder.luau")
local ok, err = pcall(MapBuilder.build)
if not ok then
	print("build failed: " .. tostring(err))
	return
end
local root = workspace:FindFirstChild("MixWorld")
local total, shadow, collide, query, touch, unanchored, neon = 0, 0, 0, 0, 0, 0, 0
local perFolder = {}
for _, d in root:GetDescendants() do
	if d:IsA("BasePart") then
		total += 1
		if d.CastShadow then
			shadow += 1
		end
		if d.CanCollide then
			collide += 1
		end
		if d.CanQuery then
			query += 1
		end
		if d.CanTouch then
			touch += 1
		end
		if not d.Anchored then
			unanchored += 1
		end
		if d.Material == roblox.Enum.Material.Neon then
			neon += 1
		end
		local top = d
		while top.Parent and top.Parent ~= root do
			top = top.Parent
		end
		perFolder[top.Name] = (perFolder[top.Name] or 0) + 1
	end
end
print(
	string.format(
		"parts=%d castShadow=%d canCollide=%d canQuery=%d canTouch=%d unanchored=%d neon=%d",
		total,
		shadow,
		collide,
		query,
		touch,
		unanchored,
		neon
	)
)
local names = {}
for name in perFolder do
	table.insert(names, name)
end
table.sort(names, function(a, b)
	return perFolder[a] > perFolder[b]
end)
for i = 1, math.min(15, #names) do
	print(string.format("  %-28s %d", names[i], perFolder[names[i]]))
end

local process = require("@lune/process")
if process.args[1] == "names" then
	local byName = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			local s = d.Size
			local key = string.format(
				"%s [%s] max=%.1f t=%.1f col=%s",
				d.Name,
				d.Parent.Name,
				math.max(s.X, s.Y, s.Z),
				d.Transparency,
				tostring(d.CanCollide)
			)
			byName[key] = (byName[key] or 0) + 1
		end
	end
	local keys = {}
	for k in byName do
		table.insert(keys, k)
	end
	table.sort(keys)
	for _, k in keys do
		print(byName[k], k)
	end
end

-- `flags`: CanTouch / CanQuery of the interactive parts (tests/partrules.spec.luau reads this).
if process.args[1] == "flags" then
	local seen = {}
	for _, d in root:GetDescendants() do
		if
			d:IsA("BasePart")
			and (d.Name == "Shop" or d.Name == "MixComputer" or d.Name == "Cauldron" or d.Name == "PlayerSpawn" or d.Name == "DisplayAnchor")
			and not seen[d.Name]
		then
			seen[d.Name] = true
			print(string.format("FLAG %s touch=%s query=%s", d.Name, tostring(d.CanTouch), tostring(d.CanQuery)))
		end
	end
end
