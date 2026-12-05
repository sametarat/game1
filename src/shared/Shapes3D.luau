--!strict
-- Roblox Ball parts are always perfect spheres (setting Shape = Ball forces a uniform size).
-- For eggs, clouds, bodies and other ellipsoids, a Block with a Sphere SpecialMesh stretches to
-- any size. Collision becomes the box, which is fine for decor and pickups.

local Shapes3D = {}

-- Makes `part` round with the given size: a real Ball when uniform, else a stretched sphere.
function Shapes3D.makeRound(part: Part, size: Vector3)
	if math.abs(size.X - size.Y) < 1e-3 and math.abs(size.Y - size.Z) < 1e-3 then
		part.Shape = Enum.PartType.Ball
		part.Size = size
		return
	end
	part.Shape = Enum.PartType.Block
	part.Size = size
	local mesh = part:FindFirstChildOfClass("SpecialMesh") or Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.one
	mesh.Parent = part
end

return Shapes3D
