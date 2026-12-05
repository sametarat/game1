--!strict
-- Onboarding funnel bookkeeping for one new player. Pure, tested with Lune.
-- Steps must be logged in order. If a later step happens first (e.g. the proximity poll missed
-- "ReachedCauldron" but the player already mixed), the skipped steps are logged at the same time.

local Funnel = {}
Funnel.__index = Funnel

Funnel.STEPS = {
	"Joined",
	"FirstIngredient",
	"ReachedCauldron",
	"FirstMix",
	"FirstDiscovery",
	"SecondMix",
	-- G16: progression milestones (measured at the first release).
	"FirstUnlock",
	"Level5",
	"Level10",
}

-- Boutique funnel (G12): one session per boutique visit, logged with LogFunnelStepEvent.
Funnel.BOUTIQUE_STEPS = { "BoutiqueOpened", "ItemTried", "PurchaseStarted", "PurchaseCompleted" }

-- The step number of a boutique step name, or nil (client input is checked with this).
function Funnel.boutiqueStep(name: unknown): number?
	if type(name) ~= "string" then
		return nil
	end
	return table.find(Funnel.BOUTIQUE_STEPS, name)
end

local STEP_INDEX: { [string]: number } = {}
for i, name in Funnel.STEPS do
	STEP_INDEX[name] = i
end

export type StepEvent = { step: number, name: string, seconds: number }

export type Funnel = typeof(setmetatable({} :: { joinTime: number, done: number }, Funnel))

-- Starts a funnel; "Joined" (step 1) is done at joinTime.
function Funnel.new(joinTime: number): (Funnel, { StepEvent })
	local self = setmetatable({ joinTime = joinTime, done = 1 }, Funnel)
	return self, { { step = 1, name = "Joined", seconds = 0 } }
end

-- Marks a step as reached at time `now`. Returns the newly completed steps (possibly several,
-- possibly none if it was already done or the name is unknown).
function Funnel.mark(self: Funnel, name: string, now: number): { StepEvent }
	local target = STEP_INDEX[name]
	local events = {}
	if not target or target <= self.done then
		return events
	end
	local seconds = math.max(0, math.floor((now - self.joinTime) * 10 + 0.5) / 10)
	for step = self.done + 1, target do
		table.insert(events, { step = step, name = Funnel.STEPS[step], seconds = seconds })
	end
	self.done = target
	return events
end

function Funnel.isComplete(self: Funnel): boolean
	return self.done >= #Funnel.STEPS
end

return Funnel
