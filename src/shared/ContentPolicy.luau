--!strict
-- Content safety for everything the game shows (docs/mix-efektleri-tasarim.md, section 0.1).
-- Pure, tested with Lune: tests/content.spec.luau scans every item, ingredient and zone name (and
-- all other UI text) in both languages against this list, so a bad name can never ship.
-- The list is deliberately broad for an audience of children; if a harmless name trips it,
-- rename the item rather than weakening the list.

local ContentPolicy = {}

-- Whole words (compared after lower-casing, split on anything that is not a letter).
local BANNED_WORDS = {
	-- violence and weapons
	"blood",
	"bloody",
	"kill",
	"killer",
	"murder",
	"dead",
	"death",
	"die",
	"gun",
	"pistol",
	"rifle",
	"knife",
	"bomb",
	"grenade",
	"war",
	"weapon",
	"stab",
	"shoot",
	"gore",
	"corpse",
	"skull",
	"kan",
	"kanlı",
	"öldür",
	"öldürmek",
	"katil",
	"cinayet",
	"ölü",
	"ölüm",
	"silah",
	"tabanca",
	"tüfek",
	"bıçak",
	"bomba",
	"savaş",
	"kafatası",
	"ceset",
	-- horror
	"zombie",
	"demon",
	"devil",
	"satan",
	"horror",
	"nightmare",
	"creepy",
	"zombi",
	"iblis",
	"şeytan",
	"korku",
	"kâbus",
	"kabus",
	-- alcohol, tobacco, drugs
	"beer",
	"wine",
	"vodka",
	"whisky",
	"whiskey",
	"alcohol",
	"drunk",
	"cigarette",
	"cigar",
	"tobacco",
	"drug",
	"drugs",
	"weed",
	"vape",
	"bira",
	"şarap",
	"rakı",
	"votka",
	"alkol",
	"sarhoş",
	"sigara",
	"puro",
	"tütün",
	"uyuşturucu",
	-- gambling
	"casino",
	"gamble",
	"gambling",
	"bet",
	"jackpot",
	"lottery",
	"poker",
	"roulette",
	"kumar",
	"bahis",
	"piyango",
	"rulet",
	"kumarhane",
	-- romance / adult
	"sexy",
	"sex",
	"kiss",
	"naked",
	"nude",
	"seksi",
	"öpücük",
	"çıplak",
	-- insults
	"stupid",
	"idiot",
	"dumb",
	"loser",
	"ugly",
	"aptal",
	"salak",
	"gerizekalı",
	"çirkin",
	"ezik",
}

local banned: { [string]: boolean } = {}
for _, word in BANNED_WORDS do
	banned[word] = true
end

-- Lower-cases ASCII and the Turkish capitals (string.lower only knows ASCII).
local UPPER_TR = {
	["Ç"] = "ç",
	["Ğ"] = "ğ",
	["İ"] = "i",
	["I"] = "ı",
	["Ö"] = "ö",
	["Ş"] = "ş",
	["Ü"] = "ü",
	["Â"] = "â",
}
function ContentPolicy.lower(text: string): string
	local out = string.gsub(text, "[\195\196\197][\128-\191]", function(ch: string): string
		return UPPER_TR[ch] or ch
	end)
	return string.lower(out)
end

-- Banned words found in `text` (empty when it is fine).
function ContentPolicy.findBanned(text: string, locale: string?): { string }
	local found = {}
	local lowered = if locale == "tr"
		then ContentPolicy.lower((string.gsub(text, "I", "ı")))
		else ContentPolicy.lower(text)
	-- Words: runs of ASCII letters or multi-byte (UTF-8) letters.
	for word in string.gmatch(lowered, "[%a\128-\255]+") do
		if banned[word] then
			table.insert(found, word)
		end
	end
	return found
end

-- Scans a { key = text } table; returns "key: word" for every problem.
function ContentPolicy.scan(texts: { [string]: string }, locale: string?): { string }
	local problems = {}
	for key, text in texts do
		for _, word in ContentPolicy.findBanned(text, locale) do
			table.insert(problems, key .. ": " .. word)
		end
	end
	table.sort(problems)
	return problems
end

-- Shown instead of a player's text when the filter could not run (fail closed).
ContentPolicy.FALLBACK_NAME = "Alchemist"

-- Result of a text-filter call: the filtered text, or the fallback if the call failed or gave
-- nothing usable. Never returns the original, unfiltered text.
function ContentPolicy.safeText(ok: boolean, filtered: unknown): string
	if ok and type(filtered) == "string" and string.match(filtered, "%S") then
		return filtered
	end
	return ContentPolicy.FALLBACK_NAME
end

return ContentPolicy
