--!strict
-- Thin wrapper around AnalyticsService: onboarding funnel for new players and custom events.
-- In Studio calls are skipped (set ServerScriptService attribute AnalyticsDebug = true to print
-- them instead). Every real call is wrapped in pcall so analytics can never break gameplay.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local Funnel = require(script.Parent.Funnel)

local Analytics = {}

local IS_STUDIO = RunService:IsStudio()
local POLL_SECONDS = 1

local funnels: { [Player]: Funnel.Funnel } = {}
local joinTimes: { [Player]: number } = {}
local getCauldronPosition: (() -> Vector3)? = nil
local boutiqueSessions: { [Player]: string } = {} -- current boutique funnel session per player
local boutiqueCounter = 0

local FIELD = {
	Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
}

local function fields(a: string?, b: string?, c: string?): { [string]: string }
	local result = {}
	for i, value in { a, b, c } :: { string? } do
		if value then
			result[FIELD[i]] = value
		end
	end
	return result
end

local function debugPrint(...: any)
	if ServerScriptService:GetAttribute("AnalyticsDebug") == true then
		print("[Analytics]", ...)
	end
end

local function logFunnelStep(player: Player, event: Funnel.StepEvent)
	if IS_STUDIO then
		debugPrint("funnel", event.step, event.name, event.seconds .. "s")
		return
	end
	local ok, err = pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, event.step, event.name)
		-- Seconds since joining, per step (the funnel event itself has no duration).
		AnalyticsService:LogCustomEvent(player, "OnboardingStepSeconds", event.seconds, fields(event.name))
	end)
	if not ok then
		warn("[Analytics] funnel step failed: " .. tostring(err))
	end
end

local function logCustom(player: Player, name: string, value: number, customFields: { [string]: string }?)
	if IS_STUDIO then
		debugPrint(name, value, customFields)
		return
	end
	local ok, err = pcall(function()
		AnalyticsService:LogCustomEvent(player, name, value, customFields)
	end)
	if not ok then
		warn("[Analytics] " .. name .. " failed: " .. tostring(err))
	end
end

local function markFunnel(player: Player, step: string)
	local funnel = funnels[player]
	if not funnel then
		return
	end
	for _, event in funnel:mark(step, os.clock()) do
		logFunnelStep(player, event)
	end
	if funnel:isComplete() then
		funnels[player] = nil
	end
end

-- Call once when the player's data has loaded. Only brand-new players get the funnel.
function Analytics.playerJoined(player: Player, isNewPlayer: boolean)
	joinTimes[player] = os.clock()
	if isNewPlayer then
		local funnel, events = Funnel.new(os.clock())
		funnels[player] = funnel
		for _, event in events do
			logFunnelStep(player, event)
		end
	end
end

function Analytics.playerLeft(player: Player)
	local joined = joinTimes[player]
	if joined then
		logCustom(player, "SessionSeconds", math.floor(os.clock() - joined))
	end
	joinTimes[player] = nil
	funnels[player] = nil
	boutiqueSessions[player] = nil
end

function Analytics.ingredientGained(player: Player)
	markFunnel(player, "FirstIngredient")
end

function Analytics.shopBuy(player: Player, ingredientId: string, price: number)
	logCustom(player, "ShopBuy", price, fields(ingredientId))
end

function Analytics.sell(player: Player, resultId: string, coins: number)
	logCustom(player, "Sell", coins, fields(resultId))
end

-- After a brew finished on the timer. totalMixes is the count after this brew.
function Analytics.mix(player: Player, resultId: string, isNewDiscovery: boolean, reward: number, totalMixes: number)
	local isGloop = resultId == Catalog.GLOOP
	local info = Catalog.Results[resultId]
	local rarity = if isGloop then "Gloop" elseif info then info.rarity else "Unknown"
	logCustom(player, "Mix", 1, fields(rarity, resultId, if isGloop then "Gloop" else "Recipe"))
	if isNewDiscovery then
		logCustom(player, "Discovery", reward, fields(rarity, resultId))
	end
	markFunnel(player, "FirstMix")
	if isNewDiscovery then
		markFunnel(player, "FirstDiscovery")
	end
	if totalMixes >= 2 then
		markFunnel(player, "SecondMix")
	end
end

-- Progression milestones (G16): a zone opened, Mixer Level 5 and 10.
function Analytics.progress(player: Player, zones: { string }, levelUps: { number })
	if #zones > 0 then
		markFunnel(player, "FirstUnlock")
		for _, zone in zones do
			logCustom(player, "ZoneUnlocked", 1, fields(zone))
		end
	end
	for _, level in levelUps do
		logCustom(player, "LevelUp", level)
		if level == 5 then
			markFunnel(player, "Level5")
		elseif level == 10 then
			markFunnel(player, "Level10")
		end
	end
end

-- Boutique funnel (G12): a new session starts with every "BoutiqueOpened".

function Analytics.boutiqueStep(player: Player, stepName: string, itemId: string?)
	local step = Funnel.boutiqueStep(stepName)
	if not step then
		return
	end
	if step == 1 or not boutiqueSessions[player] then
		boutiqueCounter += 1
		boutiqueSessions[player] = tostring(player.UserId) .. "-" .. boutiqueCounter
	end
	local session = boutiqueSessions[player]
	if IS_STUDIO then
		debugPrint("boutique", step, stepName, itemId)
		return
	end
	local ok, err = pcall(function()
		AnalyticsService:LogFunnelStepEvent(player, "Boutique", session, step, stepName, fields(itemId))
	end)
	if not ok then
		warn("[Analytics] boutique funnel failed: " .. tostring(err))
	end
end

-- A completed Robux purchase (Developer Product or Game Pass) or a coin purchase.
function Analytics.purchase(player: Player, productKey: string, price: number)
	logCustom(player, "Purchase", price, fields(productKey))
	Analytics.boutiqueStep(player, "PurchaseCompleted", productKey)
end

-- Polls new players' distance to the cauldron for the "ReachedCauldron" funnel step.
function Analytics.start(cauldronPosition: () -> Vector3)
	getCauldronPosition = cauldronPosition
	task.spawn(function()
		while true do
			task.wait(POLL_SECONDS)
			local getter = getCauldronPosition
			if getter then
				for player, funnel in funnels do
					local character = player.Character
					local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
					if rootPart and funnel.done == 2 then -- only after the first ingredient
						local offset = rootPart.Position - getter()
						if Vector3.new(offset.X, 0, offset.Z).Magnitude <= Config.CAULDRON_PANEL_RANGE then
							markFunnel(player, "ReachedCauldron")
						end
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(Analytics.playerLeft)
end

return Analytics
