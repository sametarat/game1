--!strict
-- Model registry: looks up Studio-made models in ReplicatedStorage.Assets.Models[ID].
-- Ingredients and results always get a model: when no Studio model exists yet, a placeholder
-- is built from Shared.Shapes (results combine their two ingredient shapes). Map objects
-- return nil instead, and their callers build simple Parts.
-- (Uses Roblox APIs; the size math is in Fit and the shape data in Shapes, both tested.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(script.Parent.Catalog)
local Fit = require(script.Parent.Fit)
local Shapes = require(script.Parent.Shapes)
local Shapes3D = require(script.Parent.Shapes3D)

local Models = {}

-- Target size (largest side, studs) per kind, so AI models of any size look consistent.
Models.SIZE = {
	Ingredient = 2.5,
	Pet = 2,
	Gear = 1.5,
}

local function folder(): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	return assets and assets:FindFirstChild("Models")
end

-- The Studio template model for an id, or nil if nobody has made one yet.
function Models.get(id: string): Model?
	local f = folder()
	local found = f and f:FindFirstChild(id)
	if found and found:IsA("Model") then
		return found
	end
	return nil
end

-- Default target size for an ingredient or result id.
function Models.sizeFor(id: string): number
	local result = Catalog.Results[id]
	if result then
		return Models.SIZE[result.kind]
	end
	return Models.SIZE.Ingredient
end

local function buildParts(model: Model, specs: { Shapes.PartSpec }, offset: CFrame, scale: number, tint: Color3?)
	for _, spec in specs do
		local part: BasePart
		if spec.kind == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local p = Instance.new("Part")
			p.Shape = if spec.kind == "Cylinder" then Enum.PartType.Cylinder else Enum.PartType.Block
			part = p
		end
		local s, c, r = spec.size, spec.pos, spec.rot or { 0, 0, 0 }
		local size = Vector3.new(s[1], s[2], s[3]) * scale
		if spec.kind == "Ball" then
			Shapes3D.makeRound(part :: Part, size) -- ellipsoids stay ellipsoids
		else
			part.Size = size
		end
		part.CFrame = offset
			* CFrame.new(c[1] * scale, c[2] * scale, c[3] * scale)
			* CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
		local color = Color3.fromRGB(spec.color[1], spec.color[2], spec.color[3])
		part.Color = if tint and not spec.keep then color:Lerp(tint, 0.55) else color
		part.Material = (Enum.Material :: any)[spec.material or "SmoothPlastic"]
		part.Transparency = spec.transparency or 0
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CastShadow = false
		part.Parent = model
	end
end

-- Placeholder model built from shapes, or nil for ids without a shape.
local function buildPlaceholder(id: string): Model?
	local model = Instance.new("Model")
	model.Name = id
	local ingredient = Shapes.Ingredients[id]
	local result = Catalog.Results[id]
	local special = Shapes.Specials[id]
	if special then
		buildParts(model, special, CFrame.new(), 1, nil)
	elseif ingredient then
		buildParts(model, ingredient, CFrame.new(), 1, nil)
	elseif result then
		local visual = result.visual
		local base = Shapes.Ingredients[visual.base]
		local tint = Color3.fromRGB(visual.color[1], visual.color[2], visual.color[3])
		-- Gloop is a brown blob; real results keep the base shape's own colours mostly.
		buildParts(model, base, CFrame.new(), 1, if visual.extra then nil else tint)
		local extra = visual.extra and Shapes.Ingredients[visual.extra]
		if extra then
			local _, _, _, _, top = Shapes.bounds(base)
			-- Pets wear the second ingredient on top; gear holds it on the side.
			local offset = if result.kind == "Pet"
				then CFrame.new(0, top - 0.25, 0.1)
				else CFrame.new(1.1, 0.4, 0) * CFrame.Angles(0, 0, math.rad(-20))
			buildParts(model, extra, offset, 0.55, nil)
		end
		if visual.effect == "Fire" or visual.effect == "Sparkles" or visual.effect == "Smoke" then
			local first = model:FindFirstChildWhichIsA("BasePart")
			if first then
				local effect = Instance.new(visual.effect :: any)
				if effect:IsA("Fire") then
					effect.Size = 2
				end
				effect.Parent = first
			end
		end
	else
		model:Destroy()
		return nil
	end
	return model
end

-- The code-built placeholder for `id` only (never the Studio model), pivot at its centre. Used
-- when a Studio model's meshes cannot load (Client.Pets).
function Models.makePlaceholder(id: string): Model?
	local model = buildPlaceholder(id)
	if not model then
		return nil
	end
	local box = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(box.Position)
	return model
end

-- A new copy of the model for `id` (Studio model first, then placeholder), with its pivot at the
-- centre of its bounding box. Nil for map objects without a Studio model.
function Models.make(id: string): Model?
	local template = Models.get(id)
	local model = if template then template:Clone() else buildPlaceholder(id)
	if not model then
		return nil
	end
	local box = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(box.Position)
	return model
end

local function setParts(model: Model, anchored: boolean, collide: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = anchored
			d.CanCollide = collide
			d.CanTouch = false
			if not collide then
				d.CanQuery = false
			end
			d.Massless = not anchored
		end
	end
end

local function fitTo(model: Model, maxSize: number)
	local _, size = model:GetBoundingBox()
	local factor = Fit.scaleFactor(size.X, size.Y, size.Z, maxSize)
	if factor ~= 1 then
		model:ScaleTo(model:GetScale() * factor)
	end
end

-- Makes model `id`, scales its largest side to `maxSize`, and stands it on `cframe`
-- (the bottom of the model touches cframe's position). Returns nil when there is no model.
function Models.place(id: string, cframe: CFrame, maxSize: number, parent: Instance, collide: boolean?): Model?
	local model = Models.make(id)
	if not model then
		return nil
	end
	fitTo(model, maxSize)
	model:PivotTo(cframe)
	-- Lift so the bounding box bottom sits on the target position.
	local box, boxSize = model:GetBoundingBox()
	local bottom = box.Position.Y - boxSize.Y / 2
	model:PivotTo(model:GetPivot() + Vector3.new(0, cframe.Position.Y - bottom, 0))
	setParts(model, true, collide == true)
	model.Parent = parent
	return model
end

-- Makes model `id` sized to `maxSize`, centred on `cframe`, anchored, no collisions. For effects.
function Models.spawnAt(id: string, cframe: CFrame, maxSize: number, parent: Instance): Model?
	local model = Models.make(id)
	if not model then
		return nil
	end
	fitTo(model, maxSize)
	model:PivotTo(cframe)
	setParts(model, true, false)
	model.Parent = parent
	return model
end

-- Makes model `id` sized to `maxSize` and welds it to `attachTo` at `offset` (for equipped
-- items that follow a character). Returns nil when there is no model.
function Models.attach(id: string, attachTo: BasePart, offset: CFrame, maxSize: number, parent: Instance): Model?
	local model = Models.make(id)
	if not model then
		return nil
	end
	fitTo(model, maxSize)
	model:PivotTo(attachTo.CFrame * offset)
	setParts(model, false, false)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = attachTo
			weld.Part1 = d
			weld.Parent = d
		end
	end
	model.Parent = parent
	return model
end

return Models
