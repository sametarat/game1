--!strict
-- The giant billboard's rotating pages (G12f). Pure, tested with Lune. The server only sends
-- event data (Shared.DiscoveryFeed snapshot); each client builds the texts in its own language
-- with the translator it passes in. Order of pages, which ones have something to show, the
-- slogan's rotating calls and the queue of priority events (new discoveries, egg hunts).

local Catalog = if script then require(script.Parent.Catalog) else require("./Catalog")

local BillboardPages = {}

BillboardPages.ORDER = { "discovery", "mixes", "slogan", "top", "counter" }
-- Seconds per page: long enough for an 8-10 year old to read it (a slide takes 0.5 s of it).
BillboardPages.PAGE_SECONDS = { discovery = 7, mixes = 10, slogan = 5, top = 7, counter = 7 } :: { [string]: number }
BillboardPages.MIX_LINES = 2 -- mixes shown at once (two lines each), big enough to read
BillboardPages.NAME_CHARS = 12 -- longer player names end in "…" on the board
BillboardPages.PRIORITY_SECONDS = 4 -- each priority event stays at least this long
BillboardPages.MAX_PRIORITY = 5 -- a busy server keeps only the newest events
BillboardPages.MIX_PUBLISH_INTERVAL = 0.5 -- mix updates reach clients at most twice a second
BillboardPages.SLOGAN_CALLS = { "billboard.call1", "billboard.call2", "billboard.call3" }

export type Mix = { name: string, a: string, b: string, resultId: string, first: boolean }
export type Snapshot = {
	recent: { any },
	top: { { name: string, count: number } },
	mixes: { Mix }?,
	mixCount: number?,
	found: number?,
	total: number?,
}
export type Translate = (key: string, params: { [string]: any }?) -> string

-- Does `page` have anything to show? The slogan always does.
function BillboardPages.hasContent(page: string, snap: Snapshot): boolean
	if page == "slogan" then
		return true
	elseif page == "discovery" then
		return #snap.recent > 0
	elseif page == "mixes" then
		return snap.mixes ~= nil and #snap.mixes > 0
	elseif page == "top" then
		return #snap.top > 0
	elseif page == "counter" then
		return (snap.mixCount or 0) > 0
	end
	return false
end

-- The pages worth showing now, in order (empty ones skipped).
function BillboardPages.available(snap: Snapshot): { string }
	local list = {}
	for _, page in BillboardPages.ORDER do
		if BillboardPages.hasContent(page, snap) then
			table.insert(list, page)
		end
	end
	return list
end

-- The page after `current` that has content (wraps around; the slogan always qualifies).
function BillboardPages.nextPage(current: string?, snap: Snapshot): string
	local order = BillboardPages.ORDER
	local start = (current and table.find(order, current)) or 0
	for step = 1, #order do
		local page = order[(start + step - 1) % #order + 1]
		if BillboardPages.hasContent(page, snap) then
			return page
		end
	end
	return "slogan"
end

-- The slogan's call for its n-th showing (rotates).
function BillboardPages.sloganCall(n: number): string
	local calls = BillboardPages.SLOGAN_CALLS
	return calls[(n - 1) % #calls + 1]
end

-- Priority queue: oldest first; at most MAX_PRIORITY (the oldest are dropped).
function BillboardPages.push<T>(queue: { T }, item: T)
	table.insert(queue, item)
	while #queue > BillboardPages.MAX_PRIORITY do
		table.remove(queue, 1)
	end
end

function BillboardPages.pop<T>(queue: { T }): T?
	return table.remove(queue, 1)
end

-- Seconds to wait before the next mix update may be published (0 = now).
function BillboardPages.publishDelay(lastPublish: number, now: number): number
	return math.max(0, BillboardPages.MIX_PUBLISH_INTERVAL - (now - lastPublish))
end

function BillboardPages.secondsFor(page: string): number
	return BillboardPages.PAGE_SECONDS[page] or 6
end

-- A player name cut to NAME_CHARS characters (UTF-8 safe), with "…" when cut.
function BillboardPages.shortName(name: string): string
	local length = utf8.len(name)
	if not length or length <= BillboardPages.NAME_CHARS then
		return name
	end
	local cut = utf8.offset(name, BillboardPages.NAME_CHARS + 1) :: number
	return string.sub(name, 1, cut - 1) .. "…"
end

-- One line of the "last mixes" page. Gloop is shown funnily; a first discovery gets a star;
-- any other result its own icon.
function BillboardPages.mixLine(mix: Mix, t: Translate): string
	local params: { [string]: any } = {
		player = BillboardPages.shortName(mix.name),
		a = t("ingredient." .. mix.a),
		b = t("ingredient." .. mix.b),
		result = t("result." .. mix.resultId),
	}
	if mix.resultId == Catalog.GLOOP then
		return t("billboard.mixGloop", params)
	elseif mix.first then
		return t("billboard.mixFirst", params)
	end
	local info = Catalog.Results[mix.resultId]
	local base = info and Catalog.IngredientInfo[info.visual.base]
	params.icon = if base then base.icon else "✨"
	return t("billboard.mixLine", params)
end

-- Title and lines of a text page (mixes, slogan, top, counter); the discovery page has its own
-- spotlight look. `showing` counts slogan showings, for the rotating call.
function BillboardPages.texts(page: string, snap: Snapshot, t: Translate, showing: number): (string, { string })
	local lines = {}
	if page == "mixes" then
		local mixes: { Mix } = snap.mixes or {}
		for i = 1, math.min(#mixes, BillboardPages.MIX_LINES) do
			table.insert(lines, BillboardPages.mixLine(mixes[i], t))
		end
		return t("billboard.mixesTitle"), lines
	elseif page == "top" then
		for i, top in snap.top do
			table.insert(
				lines,
				t("billboard.topLine", { rank = i, player = BillboardPages.shortName(top.name), count = top.count })
			)
		end
		return t("billboard.topTitle"), lines
	elseif page == "counter" then
		table.insert(
			lines,
			t("billboard.counter", { n = snap.mixCount or 0, k = snap.found or 0, total = snap.total or 0 })
		)
		return t("billboard.counterTitle"), lines
	end
	table.insert(lines, t(BillboardPages.sloganCall(showing), { total = snap.total or 0 }))
	return t("billboard.slogan"), lines
end

return BillboardPages
