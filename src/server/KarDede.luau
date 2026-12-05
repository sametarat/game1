--!strict
-- Kar Dede (G18d): the giant, friendly snowman next to the Christmas tree, ~25 studs at scale 1:
-- three snow balls, coal eyes and buttons, carrot nose, red scarf, top hat, stick arms. The
-- right arm ("WaveArm", pivot at the shoulder) is waved by each client (Client.DailyGiftView).
-- The model carries DailyGiver: clients put the "Get your gift" prompt on it. `scale` lets him
-- grow (G18j). Only the bottom ball is solid.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shapes3D = require(ReplicatedStorage.Shared.Shapes3D)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)

local KarDede = {}

local SNOW = Color3.fromRGB(WinterLook.SNOW[1], WinterLook.SNOW[2], WinterLook.SNOW[3]) -- not pure white (glare)
local COAL = Color3.fromRGB(20, 11, 51)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

function KarDede.build(parent: Instance, groundY: number, scale: number?): Model
	local s = scale or 1
	local x, z = WinterLook.KAR_DEDE[1], WinterLook.KAR_DEDE[2]
	-- Face the plaza centre: front is -Z.
	local base = CFrame.lookAt(Vector3.new(x, groundY, z), Vector3.new(0, groundY, 0))
	local function at(px: number, py: number, pz: number): CFrame
		return base * CFrame.new(px * s, py * s, pz * s)
	end
	local model = Instance.new("Model")
	model.Name = "KarDede"
	model:SetAttribute("DailyGiver", true)

	type Ball = { name: string, size: number, y: number }
	local balls: { Ball } = {
		{ name = "Body", size = 9, y = 4.5 },
		{ name = "Belly", size = 7, y = 11.2 },
		{ name = "Head", size = 5.4, y = 16.6 },
	}
	local body: Part? = nil
	for i, b in balls do
		local d = b.size * s
		local p = part(model, {
			Name = b.name,
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(d, d, d),
			CFrame = at(0, b.y, 0),
			Color = SNOW,
			Material = Enum.Material.Snow,
			CanCollide = i == 1,
		})
		if i == 1 then
			body = p
		end
	end
	model.PrimaryPart = body
	-- Face: coal eyes and a carrot nose (pointing forward), rosy cheeks.
	for _, side in { -1, 1 } do
		part(model, {
			Name = "Eye",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 0.7 * s,
			CFrame = at(side * 0.9, 17.4, -2.35),
			Color = COAL,
		})
		local cheek = part(model, {
			Name = "Cheek",
			CFrame = at(side * 1.6, 16.4, -2.2),
			Color = Color3.fromRGB(255, 170, 200),
		})
		Shapes3D.makeRound(cheek, Vector3.new(0.9, 0.5, 0.3) * s)
	end
	part(model, {
		Name = "Nose",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.2, 0.55, 0.55) * s,
		CFrame = at(0, 16.6, -3.4) * CFrame.Angles(0, math.rad(90), 0),
		Color = Color3.fromRGB(255, 140, 40),
	})
	for i = 1, 2 do
		part(model, {
			Name = "Button",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 0.8 * s,
			CFrame = at(0, 10 + i * 1.6, -3.3),
			Color = COAL,
		})
	end
	-- Scarf: a ring at the neck and a hanging end.
	part(model, {
		Name = "Scarf",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.1, 5.6, 5.6) * s,
		CFrame = at(0, 14.2, 0) * UPRIGHT,
		Color = Color3.fromRGB(255, 107, 107),
		Material = Enum.Material.Fabric,
	})
	part(model, {
		Name = "ScarfEnd",
		Size = Vector3.new(1, 3, 0.4) * s,
		CFrame = at(1.4, 12.6, -2.8) * CFrame.Angles(math.rad(-15), 0, 0),
		Color = Color3.fromRGB(255, 107, 107),
		Material = Enum.Material.Fabric,
	})
	-- Top hat.
	part(model, {
		Name = "HatBrim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 5.2, 5.2) * s,
		CFrame = at(0, 19.1, 0) * UPRIGHT,
		Color = COAL,
	})
	part(model, {
		Name = "HatTop",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(4.4, 3.6, 3.6) * s,
		CFrame = at(0, 21.4, 0) * UPRIGHT,
		Color = COAL,
	})
	-- Stick arms from the belly's sides; the right one waves (clients turn it at "Shoulder").
	local wood = Color3.fromRGB(120, 80, 50)
	part(model, {
		Name = "Arm",
		Size = Vector3.new(6, 0.5, 0.5) * s,
		CFrame = at(-5.6, 12.4, 0) * CFrame.Angles(0, 0, math.rad(-25)),
		Color = wood,
	})
	local shoulder = at(3.2, 12, 0)
	local wave = part(model, {
		Name = "WaveArm",
		Size = Vector3.new(6, 0.5, 0.5) * s,
		CFrame = shoulder * CFrame.Angles(0, 0, math.rad(40)) * CFrame.new(3 * s, 0, 0),
		Color = wood,
	})
	local pivot = Instance.new("Attachment")
	pivot.Name = "Shoulder"
	pivot.Parent = wave -- parent first: a world frame needs the part
	pivot.WorldCFrame = shoulder
	model.Parent = parent
	return model
end

return KarDede
