--!strict
-- Backup look for pets whose meshes cannot load (e.g. a proxy blocking the asset CDN: NetFail).
-- For every equipped pet (the server marks it with a PetId attribute) the client preloads the
-- pet's mesh/texture ids; if any fails, or nothing of the pet is visible, the mesh parts are
-- hidden locally and a coloured ball with the pet's name is welded in their place. Local only;
-- the server's pet (and its following) is unchanged. Rules in Shared.PetVisual.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local PetVisual = require(ReplicatedStorage.Shared.PetVisual)
local L = require(script.Parent.L)

local PetFallback = {}

local FALLBACK_NAME = "PetFallback"

local function contentOf(model: Model): { string }
	local values = {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			table.insert(values, d.MeshId)
			table.insert(values, d.TextureID)
		elseif d:IsA("SpecialMesh") then
			table.insert(values, d.MeshId)
			table.insert(values, d.TextureId)
		end
	end
	return PetVisual.contentIds(values)
end

local function visibleParts(model: Model): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			n += 1
		end
	end
	return n
end

local function addFallback(model: Model, petId: string)
	if model:FindFirstChild(FALLBACK_NAME) then
		return
	end
	local main = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not main then
		return
	end
	-- Hide what could not load, so no grey boxes or half-meshes show.
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		end
	end
	local info = Catalog.Results[petId]
	local c = if info then info.visual.color else { 255, 200, 120 }
	local ball = Instance.new("Part")
	ball.Name = FALLBACK_NAME
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * PetVisual.FALLBACK_SIZE
	ball.Color = Color3.fromRGB(c[1], c[2], c[3])
	ball.Material = Enum.Material.SmoothPlastic
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.Massless = true
	ball.CastShadow = false
	ball.CFrame = main.CFrame
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = main
	weld.Part1 = ball
	weld.Parent = ball
	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromOffset(140, 30)
	tag.StudsOffset = Vector3.new(0, PetVisual.FALLBACK_SIZE, 0)
	tag.AlwaysOnTop = false
	tag.MaxDistance = 40
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = L.result(petId)
	label.Parent = tag
	tag.Parent = ball
	ball.Parent = model
end

local function check(model: Model)
	local petId = model:GetAttribute("PetId")
	if type(petId) ~= "string" then
		return
	end
	local ids = contentOf(model)
	local statuses: { [string]: string } = {}
	if #ids > 0 then
		pcall(function()
			ContentProvider:PreloadAsync(ids, function(id: string, status: Enum.AssetFetchStatus)
				statuses[id] = status.Name
			end)
		end)
		for _, id in ids do
			statuses[id] = statuses[id] or "Failure"
		end
	end
	local visible = visibleParts(model)
	if PetVisual.needsFallback(statuses, visible) then
		local failed = {}
		for id, status in statuses do
			if status ~= "Success" then
				table.insert(failed, id .. "=" .. status)
			end
		end
		print(
			string.format(
				"[PetEquip] client: %s shows the backup look (visible parts %d; failed: %s)",
				petId,
				visible,
				if #failed == 0 then "none" else table.concat(failed, ", ")
			)
		)
		if model.Parent then
			addFallback(model, petId)
		end
	end
end

local function watchCharacter(character: Model)
	local function onChild(child: Instance)
		if child:IsA("Model") and child:GetAttribute("PetId") then
			task.spawn(check, child)
		end
	end
	character.ChildAdded:Connect(onChild)
	for _, child in character:GetChildren() do
		onChild(child)
	end
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

-- Watches every player's character (everyone's pets get the backup look when needed).
function PetFallback.start()
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerAdded:Connect(watchPlayer)
end

return PetFallback
