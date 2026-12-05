--!strict
-- The result card's timeline (docs/mix-efektleri-tasarim.md section 2, M4 / Ö3).
-- Pure, tested with Lune; the HUD plays the steps at these times. Time 0 is the moment the
-- result opens (after the mix show). Tapping the screen jumps straight to the "fly" step.

local Reveal = {}

export type Step = { name: string, at: number, duration: number }
export type Timeline = { steps: { Step }, flyAt: number, total: number }

Reveal.FLY_SECONDS = 0.5 -- the "+1" flight (section 3)
Reveal.SHRINK_SECONDS = 0.4 -- the card shrinks away while the icon flies
Reveal.SHAKE_PIXELS = 2 -- at most 2 px (0.5: gentle)
Reveal.SHAKE_SECONDS = 0.15
-- "Efektleri azalt" (Ö11): everything takes this share of the time, no shake.
Reveal.REDUCED_SPEED = 0.6

-- Ordered steps. New discovery ~2.2 s, known recipe ~0.8 s (card opens -> icon lands).
-- `rarity` is kept for the rarity tiers (Ö5), which will scale the effects.
function Reveal.timeline(isNewForPlayer: boolean, rarity: string, reduceEffects: boolean?): Timeline
	local steps: { Step } = {}
	local function add(name: string, at: number, duration: number)
		table.insert(steps, { name = name, at = at, duration = duration })
	end
	local flyAt
	if isNewForPlayer then
		if not reduceEffects then
			add("shake", 0, Reveal.SHAKE_SECONDS)
		end
		add("card", 0.05, 0.35) -- grows 0 -> 1.15 -> 1 (Back easing)
		add("name", 0.2, 0.5) -- typed letter by letter, rarity label under it
		add("banner", 0.4, 0.3) -- "NEW!" / "FIRST ON THIS SERVER!"
		flyAt = 1.7
	else
		add("card", 0, 0.25)
		add("name", 0.05, 0.2)
		flyAt = 0.3
	end
	add("fly", flyAt, Reveal.FLY_SECONDS)
	-- Done when the icon has landed (the card shrinks away during the flight).
	local total = flyAt + Reveal.FLY_SECONDS
	if reduceEffects then
		for _, step in steps do
			step.at *= Reveal.REDUCED_SPEED
			step.duration *= Reveal.REDUCED_SPEED
		end
		flyAt *= Reveal.REDUCED_SPEED
		total *= Reveal.REDUCED_SPEED
	end
	return { steps = steps, flyAt = flyAt, total = total }
end

-- The step with this name, or nil.
function Reveal.step(timeline: Timeline, name: string): Step?
	for _, step in timeline.steps do
		if step.name == name then
			return step
		end
	end
	return nil
end

-- Steps still to run after skipping at `elapsed`: everything before "fly" is dropped,
-- "fly" starts now.
function Reveal.skip(timeline: Timeline, elapsed: number): { Step }
	local rest = {}
	for _, step in timeline.steps do
		if step.name == "fly" then
			table.insert(rest, { name = "fly", at = elapsed, duration = step.duration })
		end
	end
	return rest
end

-- Banner text key for the card, or nil for a known recipe. World-first comes with Ö12.
function Reveal.bannerKey(isNewForPlayer: boolean, isFirstInServer: boolean, isFirstGlobal: boolean?): string?
	if not isNewForPlayer then
		return nil
	end
	if isFirstGlobal then
		return "reveal.bannerWorldFirst"
	elseif isFirstInServer then
		return "reveal.bannerServerFirst"
	end
	return "reveal.bannerNew"
end

-- The mix show before the card: the camera move and the black silhouette only play for a new
-- discovery; a known recipe opens straight away (flash + card + flight).
function Reveal.intro(isNewForPlayer: boolean): { cinematic: boolean, silhouette: boolean }
	return { cinematic = isNewForPlayer, silhouette = isNewForPlayer }
end

return Reveal
