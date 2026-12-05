--!strict
-- Local ProximityPrompts for spawn points and the shop. (The cauldron uses the big mix panel.)
-- Prompts work with touch, mouse/keyboard and gamepad. They only send requests;
-- the server re-checks distance and everything else.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local PromptView = require(script.Parent.PromptView)
local L = require(script.Parent.L)
local WorldParts = require(script.Parent.WorldParts)

export type Callbacks = {
	onCollect: (spawnId: number, ingredientId: string, position: Vector3) -> (),
	onShopOpen: (selectedIngredient: string?) -> (),
	onMixOpen: () -> (),
	onShopClose: () -> (),
	onBoutiqueOpen: (tab: string?) -> (), -- mirror ("Try on") and mannequins
}

local Prompts = {}

local function makePrompt(parent: Instance, action: string, object: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	PromptView.style(prompt) -- kit look (Client.PromptView)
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
	local prompt = makePrompt(part, L.t("prompt.pickUp"), "")
	local function refresh()
		local ingredient = part:GetAttribute("Ingredient")
		local info = if type(ingredient) == "string" then Catalog.IngredientInfo[ingredient] else nil
		prompt.Enabled = info ~= nil
		prompt.ObjectText = if info then L.ingredient(ingredient :: string) else ""
	end
	part:GetAttributeChangedSignal("Ingredient"):Connect(refresh)
	refresh()
	prompt.Triggered:Connect(function()
		local spawnId = part:GetAttribute("SpawnId")
		local ingredient = part:GetAttribute("Ingredient")
		if type(spawnId) == "number" and Catalog.isIngredient(ingredient) then
			callbacks.onCollect(spawnId, ingredient :: string, part.Position)
		end
	end)
end

function Prompts.start(callbacks: Callbacks)
	local world = workspace:WaitForChild("MixWorld")

	local spawnFolder = world:WaitForChild("IngredientSpawns")
	for _, part in spawnFolder:GetChildren() do
		watchSpawn(part, callbacks)
	end
	spawnFolder.ChildAdded:Connect(function(part)
		watchSpawn(part, callbacks)
	end)

	local shop = world:WaitForChild("Shop") :: BasePart
	local shopPrompt = makePrompt(shop, L.t("prompt.open"), L.t("prompt.shop"))
	shopPrompt.Triggered:Connect(function()
		callbacks.onShopOpen(nil)
	end)
	-- Close the shop when the player walks away.
	shopPrompt.PromptHidden:Connect(callbacks.onShopClose)

	-- Mix Computer: "Mix" opens the mix panel (it also opens by itself when standing close).
	local computer = WorldParts.wait(world, "MixComputer", 30)
	if computer then
		local mixPrompt = makePrompt(computer, L.t("prompt.mix"), L.t("world.computer"))
		mixPrompt.Triggered:Connect(callbacks.onMixOpen)
	end

	-- Display tables in front of the market: "Buy" opens the shop with that ingredient picked.
	-- (Buying itself still goes through the shop panel and is validated by the server.)
	local displays = world:WaitForChild("ShopDisplays", 30)
	if displays then
		local function watchDisplay(inst: Instance)
			if not inst:IsA("BasePart") then
				return
			end
			local id = inst:GetAttribute("DisplayIngredient")
			if type(id) ~= "string" or not Catalog.isIngredient(id) then
				return
			end
			local prompt = makePrompt(inst, L.t("prompt.buy"), L.ingredient(id))
			prompt.MaxActivationDistance = 8
			prompt.Triggered:Connect(function()
				callbacks.onShopOpen(id)
			end)
		end
		for _, inst in displays:GetDescendants() do
			watchDisplay(inst)
		end
		displays.DescendantAdded:Connect(watchDisplay)
	end

	-- Boutique (G12): the mirror's "Try on" and each mannequin open the Boutique panel. Trying
	-- and buying happen there (Buy is never one prompt press away).
	task.spawn(function()
		local boutique = world:WaitForChild("Boutique", 30)
		if not boutique then
			return
		end
		for _, inst in boutique:GetDescendants() do
			if inst:IsA("BasePart") and inst:GetAttribute("BoutiqueMirror") then
				local prompt = makePrompt(inst, L.t("prompt.try"), L.t("prompt.mirror"))
				prompt.Triggered:Connect(function()
					callbacks.onBoutiqueOpen(nil)
				end)
			elseif inst:IsA("BasePart") and type(inst:GetAttribute("MannequinSet")) == "string" then
				local prompt = makePrompt(inst, L.t("prompt.open"), L.t("prompt.boutique"))
				prompt.MaxActivationDistance = 8
				prompt.Triggered:Connect(function()
					callbacks.onBoutiqueOpen(if inst:GetAttribute("MannequinSet") == "Coin" then "Hat" else "Extras")
				end)
			end
		end
	end)
end

return Prompts
