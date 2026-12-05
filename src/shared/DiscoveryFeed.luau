--!strict
-- Data behind the giant discovery billboard (pure, tested): the latest entries of this server
-- and the top discoverers of this session. The server owns it and replicates it as JSON;
-- clients only draw it. Names are Roblox display names; no free text is ever shown.

local DiscoveryFeed = {}

DiscoveryFeed.RECENT_COUNT = 3
DiscoveryFeed.TOP_COUNT = 3
DiscoveryFeed.MIX_COUNT = 3 -- "last mixes" page (G12f)

-- hunt: a mystery egg is out there (G10k); unlock: a player opened a zone (G16)
export type Kind = "discovery" | "hunt" | "unlock" | "tree" | "gift" | "snowman" -- tree: a community tree stage (G18c), no player;
-- gift: an Epic given to Kar Dede (G18i); snowman: Kar Dede grew, `stage` is the height (G18j)
export type Entry = {
	seq: number, -- increases by one per entry; clients show new entries in order
	kind: Kind,
	userId: number,
	name: string,
	resultId: string?, -- nil for a hunt (the result is still a secret)
	rarity: string?,
	zone: string?, -- the zone an "unlock" entry opened
	stage: string?, -- the community tree stage of a "tree" entry
}
export type Top = { userId: number, name: string, count: number }
export type Mix = { name: string, a: string, b: string, resultId: string, first: boolean }
export type Feed = {
	seq: number,
	recent: { Entry }, -- newest first
	counts: { [number]: { name: string, count: number, firstSeq: number } },
	mixes: { Mix }, -- newest first
	mixCount: number, -- every finished mix on this server
	found: { [string]: boolean }, -- recipe keys found on this server (by anyone)
	foundCount: number,
}

function DiscoveryFeed.new(): Feed
	return { seq = 0, recent = {}, counts = {}, mixes = {}, mixCount = 0, found = {}, foundCount = 0 }
end

-- A finished mix. `resultId` nil = a Mystery Egg (the result is still secret: counted, not
-- listed). `recipeKey` nil for Gloop (no recipe found).
function DiscoveryFeed.addMix(
	feed: Feed,
	name: string,
	a: string,
	b: string,
	resultId: string?,
	first: boolean,
	recipeKey: string?
)
	feed.mixCount += 1
	if recipeKey and not feed.found[recipeKey] then
		feed.found[recipeKey] = true
		feed.foundCount += 1
	end
	if resultId then
		table.insert(feed.mixes, 1, { name = name, a = a, b = b, resultId = resultId, first = first })
		while #feed.mixes > DiscoveryFeed.MIX_COUNT do
			table.remove(feed.mixes)
		end
	end
end

-- Adds an entry and returns it. Only real discoveries count for the top list.
function DiscoveryFeed.add(
	feed: Feed,
	kind: Kind,
	userId: number,
	name: string,
	resultId: string?,
	rarity: string?,
	zone: string?,
	stage: string?
): Entry
	feed.seq += 1
	local entry: Entry = {
		seq = feed.seq,
		kind = kind,
		userId = userId,
		name = name,
		resultId = if kind == "discovery" or kind == "gift" then resultId else nil,
		rarity = rarity,
		zone = if kind == "unlock" then zone else nil,
		stage = if kind == "tree" or kind == "snowman" then stage else nil,
	}
	table.insert(feed.recent, 1, entry)
	while #feed.recent > DiscoveryFeed.RECENT_COUNT do
		table.remove(feed.recent)
	end
	if kind == "discovery" then
		local c = feed.counts[userId]
		if c then
			c.count += 1
			c.name = name
		else
			feed.counts[userId] = { name = name, count = 1, firstSeq = feed.seq }
		end
	end
	return entry
end

-- Top discoverers: most discoveries first; ties go to whoever started first.
function DiscoveryFeed.getTop(feed: Feed): { Top }
	local list = {}
	for userId, c in feed.counts do
		table.insert(list, { userId = userId, name = c.name, count = c.count, firstSeq = c.firstSeq })
	end
	table.sort(list, function(a, b)
		if a.count ~= b.count then
			return a.count > b.count
		end
		return a.firstSeq < b.firstSeq
	end)
	local top: { Top } = {}
	for i = 1, math.min(DiscoveryFeed.TOP_COUNT, #list) do
		table.insert(top, { userId = list[i].userId, name = list[i].name, count = list[i].count })
	end
	return top
end

-- The plain table that is replicated to clients.
function DiscoveryFeed.snapshot(
	feed: Feed,
	total: number?
): {
	recent: { Entry },
	top: { Top },
	mixes: { Mix },
	mixCount: number,
	found: number,
	total: number,
}
	return {
		recent = table.clone(feed.recent),
		top = DiscoveryFeed.getTop(feed),
		mixes = table.clone(feed.mixes),
		mixCount = feed.mixCount,
		found = feed.foundCount,
		total = total or 0,
	}
end

-- Entries a client has not shown yet (seq > lastShown), oldest first, so it can show them
-- one after another when several arrive at once.
function DiscoveryFeed.unseen(recent: { Entry }, lastShown: number): { Entry }
	local list = {}
	for i = #recent, 1, -1 do
		if recent[i].seq > lastShown then
			table.insert(list, recent[i])
		end
	end
	return list
end

return DiscoveryFeed
