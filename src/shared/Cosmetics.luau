--!strict
-- Builds the boutique items a character wears (hat, cape, aura, trail) from Shared.CosmeticLooks.
-- The server builds the real ones (everyone sees them); the client uses the same code for the
-- local "Try on" preview (folder "TryOn") and the character screen's 3D view. A full set adds a soft matching glow. Everything is
-- massless, non-colliding and welded, so it never changes how the character moves. Other
-- players' far-away effects are thinned out on each client (Client.CosmeticLod).

local CosmeticLooks = require(script.Parent.CosmeticLooks)

local Cosmetics = {}

local FOLDER = "Cosmetics"
local SLOTS = { "Hat", "Back", "Aura", "Trail" }

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function sequence(colors: { { number } }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(rgb(colors[1]))
	end
	local keys = {}
	for i, c in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), rgb(c)))
	end
	return ColorSequence.new(keys)
end

local function attachPoint(character: Model, kind: string): BasePart?
	local name = if kind == "Head" then "Head" elseif kind == "Torso" then "UpperTorso" else "HumanoidRootPart"
	local found = character:FindFirstChild(name)
	if not found and kind == "Torso" then
		found = character:FindFirstChild("Torso") -- R6
	end
	return if found and found:IsA("BasePart") then found else nil
end

local function emitter(parent: Instance, spec: CosmeticLooks.EmitterSpec, name: string): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = spec.texture
	e.Color = sequence(spec.colors)
	e.Rate = math.min(spec.rate, CosmeticLooks.MAX_RATE)
	e.Lifetime = NumberRange.new(spec.lifetime[1], spec.lifetime[2])
	e.Speed = NumberRange.new(spec.speed[1], spec.speed[2])
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, spec.size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.LightEmission = math.min(spec.lightEmission, CosmeticLooks.MAX_EMISSION)
	e.Shape = Enum.ParticleEmitterShape.Box
	-- Base rate for Client.CosmeticLod / QualityView (they thin it out, never raise it).
	e:SetAttribute("CosmeticBaseRate", e.Rate)
	e:SetAttribute("QualityManaged", true)
	e.Parent = parent
	return e
end

local function build(folder: Folder, character: Model, slot: string, itemId: string, tag: string)
	local look = CosmeticLooks.get(itemId)
	if not look then
		return
	end
	local anchor = attachPoint(character, look.attachTo)
	if not anchor then
		return
	end
	local model = Instance.new("Model")
	model.Name = slot
	model:SetAttribute("ItemId", itemId)
	-- Hats sit on top of the head, capes on the back.
	local top = if look.attachTo == "Head" then anchor.Size.Y / 2 else 0
	for _, spec in look.parts do
		local p = Instance.new("Part")
		p.Name = spec.name
		p.Shape = (Enum.PartType :: any)[spec.shape]
		p.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
		local r = spec.rotation or { 0, 0, 0 }
		p.CFrame = anchor.CFrame
			* CFrame.new(spec.offset[1], top + spec.offset[2], spec.offset[3])
			* CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
		p.Color = rgb(spec.color)
		p.Material = (Enum.Material :: any)[spec.material or "SmoothPlastic"]
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = anchor
		weld.Part1 = p
		weld.Parent = p
		p.Parent = model
	end
	if look.emitter then
		local attachment = Instance.new("Attachment")
		attachment.Name = tag .. slot .. "Attachment"
		attachment.Parent = anchor
		model:SetAttribute("Attachment", attachment.Name)
		emitter(attachment, look.emitter, "AuraEmitter")
	end
	if look.trail then
		local a0 = Instance.new("Attachment")
		a0.Name = tag .. "TrailTop"
		a0.Position = Vector3.new(0, 0.9, 0)
		a0.Parent = anchor
		local a1 = Instance.new("Attachment")
		a1.Name = tag .. "TrailBottom"
		a1.Position = Vector3.new(0, -0.9, 0)
		a1.Parent = anchor
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Color = sequence(look.trail.colors)
		trail.Lifetime = look.trail.lifetime
		trail.WidthScale = NumberSequence.new(look.trail.width, 0)
		trail.Transparency = NumberSequence.new(0.3, 1)
		trail.LightEmission = math.min(look.trail.lightEmission, CosmeticLooks.MAX_EMISSION)
		trail.FaceCamera = true
		trail.Parent = model
	end
	model.Parent = folder
end

-- Removes the attachments a previous build (same folder) left on the body parts.
local OWN_ATTACHMENTS = { AuraAttachment = true, SetGlowAttachment = true, TrailTop = true, TrailBottom = true }
local function clearAttachments(character: Model, tag: string)
	for _, d in character:GetDescendants() do
		if
			d:IsA("Attachment")
			and string.sub(d.Name, 1, #tag) == tag
			and OWN_ATTACHMENTS[string.sub(d.Name, #tag + 1)]
		then
			d:Destroy()
		end
	end
end

-- (Re)builds everything worn in the boutique slots, plus the full-set glow. `folderName` is
-- "Cosmetics" (server, default) or "TryOn" (client preview, only the player sees it).
function Cosmetics.apply(character: Model, wearing: { [string]: string }, folderName: string?)
	local name = folderName or FOLDER
	local tag = if name == FOLDER then "" else name
	local old = character:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	clearAttachments(character, tag)
	local folder = Instance.new("Folder")
	folder.Name = name
	for _, slot in SLOTS do
		local id = wearing[slot]
		if id then
			build(folder, character, slot, id, tag)
		end
	end
	local set = CosmeticLooks.fullSet(wearing)
	local root = character:FindFirstChild("HumanoidRootPart")
	if set and root then
		folder:SetAttribute("FullSet", set)
		local attachment = Instance.new("Attachment")
		attachment.Name = tag .. "SetGlowAttachment"
		attachment.Parent = root
		local look = CosmeticLooks.get(set .. "Aura")
		emitter(attachment, {
			texture = "rbxasset://textures/particles/sparkles_main.dds",
			colors = if look and look.emitter then look.emitter.colors else { { 255, 255, 255 } },
			rate = 3,
			lifetime = { 0.8, 1.2 },
			speed = { 0.2, 0.5 },
			size = 0.25,
			lightEmission = 0.4,
		}, "SetGlow")
	end
	folder.Parent = character
end

-- Removes a folder's build (the try-on preview when it ends).
function Cosmetics.clear(character: Model, folderName: string)
	local old = character:FindFirstChild(folderName)
	if old then
		old:Destroy()
	end
	clearAttachments(character, if folderName == FOLDER then "" else folderName)
end

return Cosmetics
