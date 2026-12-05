--!strict
-- SERVER ONLY: the 3 short goals at the side of the screen (G16). Pure, tested with Lune.
-- Goals are picked from the player's situation and are always doable with what is open: a goal
-- that needs a locked ingredient (or a recipe no open ingredient can make) is never given.

local Catalog: typeof(require(game.ReplicatedStorage.Shared.Catalog)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Catalog)
	else (require :: any)("../shared/Catalog")
local Progression: typeof(require(game.ReplicatedStorage.Shared.Progression)) = if script
	then require(game:GetService("ReplicatedStorage").Shared.Progression)
	else (require :: any)("../shared/Progression")
local RecipeBook = if script then require(script.Parent.RecipeBook) else require("./RecipeBook")

local Goals = {}

Goals.COUNT = 3

export type Goal = {
	id: string, -- template id
	kind: string, -- event that counts: mix, discover, rarity, egg, collect, sell, unlock
	param: string?, -- rarity or zone id
	target: number,
	have: number,
}

-- What the player can do right now (built by Goals.context).
export type Context = {
	totalMixes: number,
	discoveries: number,
	unlocked: { [string]: boolean },
	undiscoveredOpen: number, -- recipes not found yet that open ingredients can make
	openRarity: { [string]: boolean }, -- rarities some open recipe makes
	eggOpen: number, -- undiscovered Rare/Epic recipes with open ingredients (they become eggs)
	nextZone: string?,
	need: number, -- discoveries still missing for nextZone
}

type Template = {
	id: string,
	kind: string,
	param: string?,
	target: number,
	-- Coins paid on completion. A goal that buying ingredients can complete (mix, sell, rarity)
	-- pays less than buying and selling for it loses, so goals never make a coin loop (economy.spec).
	coins: number,
	newPlayer: boolean?, -- one of the first steps
	ok: (Context) -> boolean,
}

local TEMPLATES: { Template } = {
	{
		id = "collect2",
		coins = 10,
		kind = "collect",
		target = 2,
		newPlayer = true,
		ok = function()
			return true
		end,
	},
	{
		id = "mix1",
		coins = 5,
		kind = "mix",
		target = 1,
		newPlayer = true,
		ok = function()
			return true
		end,
	},
	{
		id = "discover1",
		coins = 25,
		kind = "discover",
		target = 1,
		newPlayer = true,
		ok = function(c)
			return c.undiscoveredOpen >= 1
		end,
	},
	{
		id = "mix3",
		coins = 6,
		kind = "mix",
		target = 3,
		ok = function()
			return true
		end,
	},
	{
		id = "collect5",
		coins = 20,
		kind = "collect",
		target = 5,
		ok = function()
			return true
		end,
	},
	{
		id = "discover2",
		coins = 40,
		kind = "discover",
		target = 2,
		ok = function(c)
			return c.undiscoveredOpen >= 2
		end,
	},
	{
		id = "sell2",
		coins = 4,
		kind = "sell",
		target = 2,
		ok = function(c)
			return c.totalMixes >= 2
		end,
	},
	{
		id = "rare1",
		coins = 4,
		kind = "rarity",
		param = "Rare",
		target = 1,
		ok = function(c)
			return c.openRarity.Rare == true
		end,
	},
	{
		id = "epic1",
		coins = 8,
		kind = "rarity",
		param = "Epic",
		target = 1,
		ok = function(c)
			return c.openRarity.Epic == true and c.discoveries >= 6
		end,
	},
	{
		id = "egg1",
		coins = 25,
		kind = "egg",
		target = 1,
		ok = function(c)
			return c.eggOpen >= 1
		end,
	},
	{
		id = "egg2",
		coins = 40,
		kind = "egg",
		target = 2,
		ok = function(c)
			return c.eggOpen >= 2
		end,
	},
	{
		id = "unlock",
		coins = 50,
		kind = "unlock",
		target = 1,
		ok = function(c)
			-- Suggested when the next zone is near and the open recipes can still reach it.
			return c.nextZone ~= nil and c.need <= 3 and c.undiscoveredOpen >= c.need
		end,
	},
}

local byId: { [string]: Template } = {}
for _, t in TEMPLATES do
	byId[t.id] = t
end

function Goals.coinsFor(id: string): number
	local t = byId[id]
	return if t then t.coins else 0
end

-- Template ids and kinds, for tests.
function Goals.templates(): {
	{
		id: string,
		kind: string,
		param: string?,
		target: number,
		coins: number,
		newPlayer: boolean,
	}
}
	local list = {}
	for _, t in TEMPLATES do
		table.insert(list, {
			id = t.id,
			kind = t.kind,
			param = t.param,
			target = t.target,
			coins = t.coins,
			newPlayer = t.newPlayer == true,
		})
	end
	return list
end

function Goals.isTemplate(id: unknown): boolean
	return type(id) == "string" and byId[id] ~= nil
end

-- The player's situation for goal picking.
function Goals.context(discovered: { [string]: boolean }, unlocked: { [string]: boolean }, totalMixes: number): Context
	local discoveries, undiscoveredOpen, eggOpen = 0, 0, 0
	local openRarity = {}
	for _ in discovered do
		discoveries += 1
	end
	for _, key in RecipeBook.getRecipeKeys() do
		local a, b = Catalog.parseKey(key)
		if a and b and Progression.isIngredientOpen(a, unlocked) and Progression.isIngredientOpen(b, unlocked) then
			local resultId = RecipeBook.getResultForKey(key) :: string
			local rarity = Catalog.Results[resultId].rarity
			openRarity[rarity] = true
			if not discovered[key] then
				undiscoveredOpen += 1
				if rarity == "Rare" or rarity == "Epic" then
					eggOpen += 1
				end
			end
		end
	end
	local nextZone, threshold = Progression.nextLock(unlocked)
	return {
		totalMixes = totalMixes,
		discoveries = discoveries,
		unlocked = unlocked,
		undiscoveredOpen = undiscoveredOpen,
		openRarity = openRarity,
		eggOpen = eggOpen,
		nextZone = nextZone,
		need = math.max(0, threshold - discoveries),
	}
end

local function make(t: Template, c: Context): Goal
	return {
		id = t.id,
		kind = t.kind,
		param = if t.kind == "unlock" then c.nextZone else t.param,
		target = t.target,
		have = 0,
	}
end

-- Fills `goals` up to COUNT with doable goals of kinds not already there. New players (fewer
-- than 3 mixes) get the first steps first; a near zone lock is suggested first. `roll` in
-- [0, 1) picks among the rest. Returns the goals added.
function Goals.fill(goals: { Goal }, c: Context, roll: number): { Goal }
	local added = {}
	local function has(kind: string): boolean
		for _, g in goals do
			if g.kind == kind then
				return true
			end
		end
		return false
	end
	local function add(t: Template)
		local g = make(t, c)
		table.insert(goals, g)
		table.insert(added, g)
	end
	local function candidates(filter: (Template) -> boolean): { Template }
		local list = {}
		for _, t in TEMPLATES do
			if filter(t) and t.ok(c) and not has(t.kind) then
				table.insert(list, t)
			end
		end
		return list
	end
	-- 1) a near zone lock
	if #goals < Goals.COUNT then
		local unlock = byId.unlock
		if unlock.ok(c) and not has("unlock") then
			add(unlock)
		end
	end
	-- 2) first steps for new players, in order
	if c.totalMixes < 3 then
		for _, t in
			candidates(function(t)
				return t.newPlayer == true
			end)
		do
			if #goals < Goals.COUNT and not has(t.kind) then
				add(t)
			end
		end
	end
	-- 3) the rest, rotating with the roll
	local pool = candidates(function(t)
		return t.newPlayer ~= true and t.id ~= "unlock"
	end)
	local start = math.floor(math.clamp(roll, 0, 0.999) * math.max(#pool, 1))
	for i = 1, #pool do
		if #goals >= Goals.COUNT then
			break
		end
		local t = pool[(start + i - 1) % #pool + 1]
		if not has(t.kind) then
			add(t)
		end
	end
	-- 4) never fewer than COUNT: repeatable goals of any kind (always doable)
	for _, id in { "collect5", "mix3", "sell2" } do
		if #goals < Goals.COUNT and byId[id].ok(c) then
			-- One goal per kind: collect2 and collect5 together would both count one pickup (G16b).
			if not has(byId[id].kind) then
				add(byId[id])
			end
		end
	end
	return added
end

-- Counts an event; returns the goals it completed (removed from `goals`).
function Goals.record(goals: { Goal }, kind: string, param: string?, amount: number?): { Goal }
	local done = {}
	for i = #goals, 1, -1 do
		local g = goals[i]
		if g.kind == kind and (g.param == nil or g.param == param) then
			g.have = math.min(g.target, g.have + (amount or 1))
			if g.have >= g.target then
				table.insert(done, 1, table.remove(goals, i) :: Goal)
			end
		end
	end
	return done
end

-- Repairs saved goals: known templates only, numbers clamped, at most COUNT.
function Goals.sanitize(value: unknown): { Goal }
	local out = {}
	if type(value) ~= "table" then
		return out
	end
	for _, g in value :: { any } do
		if #out >= Goals.COUNT then
			break
		end
		if type(g) == "table" and Goals.isTemplate(g.id) then
			local t = byId[g.id]
			local have = if type(g.have) == "number" and g.have == g.have then g.have else 0
			table.insert(out, {
				id = t.id,
				kind = t.kind,
				param = if type(g.param) == "string" then g.param else t.param,
				target = t.target,
				have = math.clamp(math.floor(have), 0, t.target - 1),
			})
		end
	end
	return out
end

-- A goal that can no longer be done (e.g. "find 2 eggs" after the last egg recipe): replaced.
function Goals.prune(goals: { Goal }, c: Context): number
	local removed = 0
	for i = #goals, 1, -1 do
		local g = goals[i]
		local left = g.target - g.have
		local stale
		if g.kind == "unlock" then
			stale = g.param ~= c.nextZone or c.nextZone == nil
		elseif g.kind == "discover" then
			stale = c.undiscoveredOpen < left
		elseif g.kind == "egg" then
			stale = c.eggOpen < left
		else
			stale = not byId[g.id].ok(c)
		end
		if stale then
			table.remove(goals, i)
			removed += 1
		end
	end
	return removed
end

return Goals
