--!strict
-- Backup look for pets whose meshes cannot load (e.g. a proxy blocking the asset CDN: NetFail).
-- For every equipped pet (the server marks it with a PetId attribute) the client preloads the
-- pet's mesh/texture ids; if any fails, or nothing of the pet is visible, the mesh parts are
-- hidden locally and the pet's code-built placeholder (a ball as last resort) is welded in
-- their place. Studio prints one warning per pet naming the ids that failed. Local only;
-- the server's pet (and its following) is unchanged. Rules in Shared.PetVisual.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Models = require(ReplicatedStorage.Shared.Models)
local PetVisual = require(ReplicatedStorage.Shared.PetVisual)

local PetFallback = {}

local FALLBACK_NAME = "PetFallback"
local warned: { [string]: boolean } = {}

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
	-- First choice: the code-built placeholder (the pet's two ingredient shapes), at the pet's
	-- size; a plain coloured ball only if even that cannot be made.
	local _, size = model:GetBoundingBox()
	local target = math.max(size.X, size.Y, size.Z, PetVisual.FALLBACK_SIZE)
	local placeholder = Models.makePlaceholder(petId)
	if placeholder then
		placeholder.Name = FALLBACK_NAME
		local _, psize = placeholder:GetBoundingBox()
		local largest = math.max(psize.X, psize.Y, psize.Z)
		if largest > 0 then
			placeholder:ScaleTo(placeholder:GetScale() * target / largest)
		end
		placeholder:PivotTo(main.CFrame)
		for _, d in placeholder:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = false
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
				d.Massless = true
				d.CastShadow = false
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = main
				weld.Part1 = d
				weld.Parent = d
			end
		end
		placeholder.Parent = model
		return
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
	ball.Parent = model -- (Client.PetMotion adds the name tag to every pet)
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
		if RunService:IsStudio() and not warned[petId] then
			warned[petId] = true
			warn(
				string.format(
					"[PetEquip] Assets.Models.%s could not load its meshes (%s): showing the placeholder. See docs/ASSETS.md.",
					petId,
					if #failed == 0 then "nothing visible" else table.concat(failed, ", ")
				)
			)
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
