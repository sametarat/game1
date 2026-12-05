--!strict
-- Makes the ingredient models at spawn points float up and down and sway (local only; the
-- server keeps them still). Purely visual. TweenService does the motion (7d): each model's parts
-- are welded locally to one main part, and only that part is tweened, so no Lua runs per frame.

local TweenService = game:GetService("TweenService")

local IngredientBob = {}

local BOB_HEIGHT = 0.35
local BOB_SECONDS = 1.6 -- one way; the tween reverses and repeats forever
local SWAY_DEGREES = 35

local function animate(model: Model)
	local main = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not main then
		return
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= main then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = main
			weld.Part1 = d
			weld.Parent = d
			d.Anchored = false
		end
	end
	local base = main.CFrame
	-- Different start phases so the spawns do not all bob in step.
	local tween = TweenService:Create(
		main,
		TweenInfo.new(
			BOB_SECONDS,
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut,
			-1,
			true,
			math.random() * BOB_SECONDS
		),
		{ CFrame = base * CFrame.new(0, BOB_HEIGHT, 0) * CFrame.Angles(0, math.rad(SWAY_DEGREES), 0) }
	)
	tween:Play()
	model.Destroying:Once(function()
		tween:Cancel()
	end)
end

function IngredientBob.start(spawnFolder: Instance)
	local function track(spawnPart: Instance)
		local function onChild(child: Instance)
			if child.Name == "IngredientModel" and child:IsA("Model") then
				task.delay(0.2, animate, child) -- let its parts replicate first
			end
		end
		spawnPart.ChildAdded:Connect(onChild)
		for _, child in spawnPart:GetChildren() do
			onChild(child)
		end
	end
	for _, child in spawnFolder:GetChildren() do
		track(child)
	end
	spawnFolder.ChildAdded:Connect(track)
end

return IngredientBob
