--!strict
-- First-minute guide: step text for the HUD and a glowing trail on the ground (Beam)
-- to the best ingredient, then to the cauldron. Disappears after the first brew.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientStateTypes = require(ReplicatedStorage.Shared.ClientState)
local Tutorial = require(ReplicatedStorage.Shared.Tutorial)
local Progression = require(ReplicatedStorage.Shared.Progression)
local L = require(script.Parent.L)

type ClientState = ClientStateTypes.ClientState

local Guide = {}

local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local UPDATE_INTERVAL = 0.25

-- While paused (the first-visit tour) the guide shows nothing; it comes back right after.
local paused = false
function Guide.setPaused(value: boolean)
	paused = value
end

function Guide.start(
	spawnFolder: Instance,
	cauldron: BasePart,
	getState: () -> ClientState?,
	isNearCauldron: () -> boolean,
	setGuideText: (string?) -> ()
)
	local player = Players.LocalPlayer

	-- The beam's far end lives on an invisible local anchor that we move to the target.
	local anchor = Instance.new("Part")
	anchor.Name = "GuideTarget"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Parent = workspace
	local targetAttachment = Instance.new("Attachment")
	targetAttachment.Parent = anchor

	local beam = Instance.new("Beam")
	beam.Texture = SPARKLE_TEXTURE
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = 3
	beam.TextureSpeed = 1.5
	beam.Width0 = 1.6
	beam.Width1 = 1.6
	beam.LightEmission = 0.4
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 220, 80))
	beam.Transparency = NumberSequence.new(0.2)
	beam.Segments = 1
	beam.Enabled = false
	beam.Attachment1 = targetAttachment
	beam.Parent = anchor

	local footAttachment: Attachment? = nil
	local function attachToCharacter(character: Model)
		local rootPart = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if not rootPart then
			return
		end
		local foot = Instance.new("Attachment")
		foot.Name = "GuideFoot"
		foot.Position = Vector3.new(0, -2.6, 0) -- near the ground
		foot.Parent = rootPart
		footAttachment = foot
		beam.Attachment0 = foot
	end
	player.CharacterAdded:Connect(attachToCharacter)
	if player.Character then
		task.spawn(attachToCharacter, player.Character)
	end

	local function rootPosition(): Vector3?
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if rootPart then rootPart.Position else nil
	end

	local function nearestSpawnFor(state: ClientState, from: Vector3): BasePart?
		local candidates: { Tutorial.Candidate } = {}
		for _, part in spawnFolder:GetChildren() do
			local ingredient = part:GetAttribute("Ingredient")
			-- Never towards a lock fence (G16): spawns of zones this player has not opened are skipped.
			local open = type(ingredient) == "string"
				and (state.progress == nil or Progression.isIngredientOpen(ingredient, state.progress.unlockedZones))
			if part:IsA("BasePart") and type(ingredient) == "string" and ingredient ~= "" and open then
				table.insert(candidates, {
					id = part,
					ingredient = ingredient,
					distance = (part.Position - from).Magnitude,
				})
			end
		end
		return Tutorial.pickTarget(state.inventory, candidates, state.guidePartners)
	end

	task.spawn(function()
		while true do
			local state = getState()
			local from = rootPosition()
			local step = if state and not paused
				then Tutorial.getStep(#state.inventory, state.totalMixes, state.isBrewing, isNearCauldron())
				else 0
			setGuideText(if step > 0 then L.t(Tutorial.STEP_KEYS[step]) else nil)

			local target: Vector3? = nil
			if state and from and footAttachment then
				if step == 1 then
					local part = nearestSpawnFor(state, from)
					target = if part then part.Position - Vector3.new(0, 1.2, 0) else nil
				elseif step == 2 then
					target = Vector3.new(cauldron.Position.X, from.Y - 2.6, cauldron.Position.Z)
				end
			end
			beam.Enabled = target ~= nil
			if target then
				anchor.Position = target
			end
			task.wait(UPDATE_INTERVAL)
		end
	end)
end

return Guide
