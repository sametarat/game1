--!strict
-- Local ProximityPrompts for spawn points, the cauldron and the shop.
-- Prompts work with touch, mouse/keyboard and gamepad. They only send requests;
-- the server re-checks distance and everything else.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Recipes = require(ReplicatedStorage.Shared.Recipes)

export type Callbacks = {
	onCollect: (spawnId: number) -> (),
	onCauldron: () -> (),
	onShopOpen: () -> (),
	onShopClose: () -> (),
}

local Prompts = {}

local function makePrompt(parent: Instance, action: string, object: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.MaxActivationDistance = Config.INTERACT_RANGE
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

local function watchSpawn(part: Instance, callbacks: Callbacks)
	if not part:IsA("BasePart") then
		return
	end
	local prompt = makePrompt(part, "Pick up", "")
	local function refresh()
		local ingredient = part:GetAttribute("Ingredient")
		local info = if type(ingredient) == "string" then Recipes.IngredientInfo[ingredient] else nil
		prompt.Enabled = info ~= nil
		prompt.ObjectText = if info then info.displayName else ""
	end
	part:GetAttributeChangedSignal("Ingredient"):Connect(refresh)
	refresh()
	prompt.Triggered:Connect(function()
		local spawnId = part:GetAttribute("SpawnId")
		if type(spawnId) == "number" then
			callbacks.onCollect(spawnId)
		end
	end)
end

function Prompts.start(callbacks: Callbacks): BasePart
	local world = workspace:WaitForChild("MixWorld")

	local spawnFolder = world:WaitForChild("IngredientSpawns")
	for _, part in spawnFolder:GetChildren() do
		watchSpawn(part, callbacks)
	end
	spawnFolder.ChildAdded:Connect(function(part)
		watchSpawn(part, callbacks)
	end)

	local cauldron = world:WaitForChild("Cauldron") :: BasePart
	makePrompt(cauldron, "Mix", "Cauldron").Triggered:Connect(callbacks.onCauldron)

	local shop = world:WaitForChild("Shop") :: BasePart
	local shopPrompt = makePrompt(shop, "Open", "Shop")
	shopPrompt.Triggered:Connect(callbacks.onShopOpen)
	-- Close the shop when the player walks away.
	shopPrompt.PromptHidden:Connect(callbacks.onShopClose)

	return cauldron
end

return Prompts
