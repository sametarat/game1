--!strict
-- Makes the ingredient models at spawn points float up and down and spin slowly (local only;
-- the server keeps them still). Purely visual.

local RunService = game:GetService("RunService")

local IngredientBob = {}

local BOB_HEIGHT = 0.35
local BOB_SPEED = 2
local SPIN_SPEED = 0.9 -- radians per second
-- Only models near the camera move (cheap on phones: most of the 23 are far away).
local ACTIVE_DISTANCE = 80

type Entry = { model: Model, base: CFrame, phase: number }

function IngredientBob.start(spawnFolder: Instance)
	local entries: { [Instance]: Entry } = {}

	local function track(spawnPart: Instance)
		local function refresh()
			local model = spawnPart:FindFirstChild("IngredientModel")
			if model and model:IsA("Model") then
				entries[spawnPart] = { model = model, base = model:GetPivot(), phase = math.random() * math.pi * 2 }
			else
				entries[spawnPart] = nil
			end
		end
		spawnPart.ChildAdded:Connect(refresh)
		spawnPart.ChildRemoved:Connect(refresh)
		refresh()
	end

	for _, child in spawnFolder:GetChildren() do
		track(child)
	end
	spawnFolder.ChildAdded:Connect(track)
	spawnFolder.ChildRemoved:Connect(function(child)
		entries[child] = nil
	end)

	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		for key, e in entries do
			if not e.model.Parent then
				entries[key] = nil
			elseif (e.base.Position - eye).Magnitude <= ACTIVE_DISTANCE then
				local y = (math.sin(t * BOB_SPEED + e.phase) + 1) / 2 * BOB_HEIGHT
				e.model:PivotTo(e.base * CFrame.new(0, y, 0) * CFrame.Angles(0, t * SPIN_SPEED + e.phase, 0))
			end
		end
	end)
end

return IngredientBob
