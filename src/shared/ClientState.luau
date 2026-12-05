--!strict
-- Shape of the state snapshot the server sends to each client (StateUpdate remote).

export type ClientState = {
	coins: number,
	inventory: { string },
	collection: { [string]: number }, -- result id -> count
	sellValues: { [string]: number }, -- result id -> coins, only for owned results
	wearing: { [string]: string }, -- slot -> item id (Shared.Slots)
	owned: { [string]: boolean }, -- boutique items owned
	stashCount: number, -- bought ingredients waiting for room in the bag
	quickBrew: boolean,
	reduceEffects: boolean,
	achievements: { [string]: { have: number, need: number } },
	discovered: { [string]: string }, -- recipe key -> result id, only this player's discoveries
	recipeCount: number, -- total recipes, for the Discovery Book
	completion: number, -- 0-100
	totalMixes: number,
	guidePartners: { string }, -- first-minute hint; empty after the first brew
	isBrewing: boolean,
	brewSecondsLeft: number,
	volumes: { [string]: number }, -- slider (Ambience, Effects) -> 0-1
	hasEgg: boolean, -- a Mystery Egg is waiting somewhere on the map (mixing is paused)
	introSeen: boolean, -- first-visit tour already shown
	secretSpots: { [string]: boolean }, -- Hidden Discovery Spots this player collected ("Pearl:3")
	progress: Progress, -- G16 (PlayerData.progressState)
	snowflakes: number, -- Snowflakes ever picked up (G18e)
	noSnowballs: boolean, -- settings: snowballs pass through me (G18e)
	karGiftsLeft: number, -- gifts Kar Dede still takes from you today (G18i)
	buddyLevel: number, -- Snow Buddy level 1-5 (G18j)
	buddyToNext: number?, -- points to its next level, nil at the top
	daily: { day: number, ready: boolean, wait: number }, -- daily gift (G18d): next row day, ready today, seconds to the next UTC day
}

export type Goal = { id: string, kind: string, param: string?, target: number, have: number }

export type Progress = {
	xp: number,
	level: number,
	into: number, -- XP into this level
	need: number, -- XP this level needs
	unlockedZones: { [string]: boolean },
	goals: { Goal },
	upgrades: { fastMix: number, bigBag: number },
	shinyFound: { [string]: boolean },
	bagSize: number,
	allFound: boolean,
	discoveries: number,
	hint: string?, -- an open ingredient with something still to discover (lock gate hint, G16b)
}

return {}
