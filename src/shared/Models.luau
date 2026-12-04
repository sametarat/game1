--!strict
-- Model registry: looks up Studio-made models in ReplicatedStorage.Assets.Models[ID].
-- Every caller has a simple Part fallback, so models can be added one at a time.
-- (Uses Roblox APIs; the size math is in Fit, which is tested.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fit = require(script.Parent.Fit)

local Models = {}

local function folder(): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	return assets and assets:FindFirstChild("Models")
end

-- The template model for an id, or nil if nobody has made one yet.
function Models.get(id: string): Model?
	local f = folder()
	local found = f and f:FindFirstChild(id)
	if found and found:IsA("Model") then
		return found
	end
	return nil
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

-- Clones model `id`, scales its largest side to `maxSize`, and stands it on `cframe`
-- (the bottom of the model touches cframe's position). Returns nil when there is no model.
function Models.place(id: string, cframe: CFrame, maxSize: number, parent: Instance, collide: boolean?): Model?
	local template = Models.get(id)
	if not template then
		return nil
	end
	local model = template:Clone()
	local _, size = model:GetBoundingBox()
	local factor = Fit.scaleFactor(size.X, size.Y, size.Z, maxSize)
	if factor ~= 1 then
		model:ScaleTo(model:GetScale() * factor)
	end
	model:PivotTo(cframe)
	-- Lift so the bounding box bottom sits on the target position.
	local box, boxSize = model:GetBoundingBox()
	local bottom = box.Position.Y - boxSize.Y / 2
	model:PivotTo(model:GetPivot() + Vector3.new(0, cframe.Position.Y - bottom, 0))
	setParts(model, true, collide == true)
	model.Parent = parent
	return model
end

-- Clones model `id` sized to `maxSize` and welds it to `attachTo` at `offset` (for equipped
-- items that follow a character). Returns nil when there is no model.
function Models.attach(id: string, attachTo: BasePart, offset: CFrame, maxSize: number, parent: Instance): Model?
	local template = Models.get(id)
	if not template then
		return nil
	end
	local model = template:Clone()
	local _, size = model:GetBoundingBox()
	local factor = Fit.scaleFactor(size.X, size.Y, size.Z, maxSize)
	if factor ~= 1 then
		model:ScaleTo(model:GetScale() * factor)
	end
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
