--!strict
-- The UI design kit's rules as pure data and maths (G17a, docs/ARAYUZ.md), tested with Lune:
-- the palette, text contrast, the screen scale (touch screens never shrink a tap target under
-- 44 px), the touch safe zones and where every HUD element sits. Client.UiKit and Client.Hud
-- build from these numbers, so the tests check what players actually get.
--
-- Units: "design px" on an 800x450 base (Client.Ui), scaled with one UIScale. The kit is drawn
-- at 1280x720; its safe zones are given in kit px and turned into design px here.

local UiLayout = {}

UiLayout.BASE = { 800, 450 }
UiLayout.KIT = { 1280, 720 }
UiLayout.MIN_SCALE = 0.7
UiLayout.MAX_SCALE = 1.6
UiLayout.MIN_TOUCH_PX = 44 -- smallest tap target on screen (Apple HIG / Android 48 dp)
UiLayout.MIN_TARGET = 48 -- smallest tap target we build, in design px
UiLayout.MARGIN = 8

-------------------------------------------------------------------------------- palette
-- "Chunky candy" (docs/ARAYUZ.md). Hex strings so the doc and the code read the same.
UiLayout.Palette = {
	ink = "140B33",
	purple = "9B5CFF",
	purpleText = "7B3FE0", -- purple under white text (#9B5CFF only reaches 3.9:1 with white)
	yellow = "FFC83D",
	green = "4CFF8A",
	pink = "FF8FC7",
	cream = "F2E3C6",
	white = "FFFFFF",
	ground = "F7F2FF", -- panel ground
	track = "E7DDF7", -- progress bar track, empty slot
	textDim = "4A3F73",
	headerText = "CFC4F2", -- small text on ink
	red = "FF6B6B",
	common = "9AA0B5",
	rare = "4C8DFF",
	rareText = "2F6FE0", -- rare under white text
	epic = "9B5CFF",
	snow = "4C8DFF",
	snowGround = "EEF4FF",
	pine = "3FA86B",
	goalHighlight = "FFF6D6",
} :: { [string]: string }

-- Text colour on each surface, as the screens use them. The contrast test walks this list.
UiLayout.TEXT_ON = {
	{ "ink", "white" },
	{ "ink", "ground" },
	{ "ink", "yellow" },
	{ "ink", "green" },
	{ "ink", "pink" },
	{ "ink", "purple" },
	{ "ink", "red" },
	{ "ink", "track" },
	{ "ink", "common" },
	{ "ink", "rare" },
	{ "ink", "goalHighlight" },
	{ "ink", "snowGround" },
	{ "textDim", "white" },
	{ "textDim", "ground" },
	{ "white", "ink" },
	{ "headerText", "ink" },
	{ "white", "purpleText" },
	{ "white", "rareText" },
	{ "yellow", "ink" },
} :: { { string } }

function UiLayout.rgb(hex: string): (number, number, number)
	return tonumber(string.sub(hex, 1, 2), 16) :: number,
		tonumber(string.sub(hex, 3, 4), 16) :: number,
		tonumber(string.sub(hex, 5, 6), 16) :: number
end

local function luminance(hex: string): number
	local r, g, b = UiLayout.rgb(hex)
	local function channel(c: number): number
		local v = c / 255
		return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
end

-- WCAG contrast ratio of two hex colours (1-21).
function UiLayout.contrast(a: string, b: string): number
	local la, lb = luminance(a), luminance(b)
	if la < lb then
		la, lb = lb, la
	end
	return (la + 0.05) / (lb + 0.05)
end

-------------------------------------------------------------------------------- scale
-- UIScale for a viewport. Fit the 800x450 base, within limits; on touch screens never so small
-- that a MIN_TARGET button drops under MIN_TOUCH_PX (the HUD then spreads over a wider canvas).
function UiLayout.scale(width: number, height: number, touch: boolean): number
	local s = math.clamp(
		math.min(width / UiLayout.BASE[1], height / UiLayout.BASE[2]),
		UiLayout.MIN_SCALE,
		UiLayout.MAX_SCALE
	)
	if touch then
		s = math.max(s, UiLayout.MIN_TOUCH_PX / UiLayout.MIN_TARGET)
	end
	return s
end

-- The canvas in design px (what the screen holds at that scale).
function UiLayout.canvas(width: number, height: number, touch: boolean): (number, number, number)
	local s = UiLayout.scale(width, height, touch)
	return width / s, height / s, s
end

-------------------------------------------------------------------------------- safe zones
export type Rect = { name: string, x: number, y: number, w: number, h: number, interactive: boolean }

-- Kit px: Roblox menu (top left), thumbstick (bottom left), jump button (bottom right).
UiLayout.SAFE_KIT = {
	{ name = "robloxMenu", x = 0, y = 0, w = 140, h = 80 },
	{ name = "thumbstick", x = 0, y = 480, w = 320, h = 240 },
	{ name = "jump", x = 1060, y = 500, w = 220, h = 220 },
}

function UiLayout.safeZones(w: number, h: number): { Rect }
	local sx, sy = w / UiLayout.KIT[1], h / UiLayout.KIT[2]
	local list = {}
	for _, z in UiLayout.SAFE_KIT do
		table.insert(
			list,
			{ name = z.name, x = z.x * sx, y = z.y * sy, w = z.w * sx, h = z.h * sy, interactive = false }
		)
	end
	return list
end

local function zone(w: number, h: number, name: string): Rect
	for _, z in UiLayout.safeZones(w, h) do
		if z.name == name then
			return z
		end
	end
	error(name)
end

function UiLayout.overlaps(a: Rect, b: Rect): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

-------------------------------------------------------------------------------- HUD
-- Sizes in design px (kit px x 0.625, tap targets raised to MIN_TARGET).
UiLayout.HUD = {
	coins = { w = 120, h = 40 },
	level = { w = 180, h = 48 }, -- opens the level panel
	topGap = 10,
	notice = { y = 64, w = 360, h = 36 },
	goals = { w = 168, header = 48, row = 46, gap = 6 },
	menu = { w = 56, button = 50, settings = 48, gap = 6 }, -- Boutique, Book, Me, Items, Settings
	menuButtons = 4,
	slot = 48,
	slotGap = 6,
	eventCard = { w = 168, h = 64, gap = 8 }, -- winter cards (KisHUD.png): tree, Kar Dede
	snowball = 64, -- throw button (G18e), square
	invite = 48, -- invite friends (G18g), square
	bagPad = 6,
}

-- Bag slots that fit in one row between the thumbstick and the jump button (the rest scroll).
function UiLayout.bagColumns(w: number, h: number, slots: number): number
	local H = UiLayout.HUD
	local left = zone(w, h, "thumbstick")
	local right = zone(w, h, "jump")
	local avail = (right.x - UiLayout.MARGIN) - (left.x + left.w + UiLayout.MARGIN) - 2 * H.bagPad
	local fit = math.floor((avail + H.slotGap) / (H.slot + H.slotGap))
	return math.max(1, math.min(slots, fit))
end

-- Every HUD element's rectangle on a canvas of w x h design px.
function UiLayout.hud(w: number, h: number, bagSlots: number): { [string]: Rect }
	local H = UiLayout.HUD
	local out: { [string]: Rect } = {}
	local function put(name: string, x: number, y: number, rw: number, rh: number, interactive: boolean)
		out[name] = { name = name, x = x, y = y, w = rw, h = rh, interactive = interactive }
	end
	-- Top centre: coins and level pills, the notice strip under them.
	local row = H.coins.w + H.topGap + H.level.w
	local x0 = w / 2 - row / 2
	put("coins", x0, 8, H.coins.w, H.coins.h, false)
	put("level", x0 + H.coins.w + H.topGap, 4, H.level.w, H.level.h, true)
	put("notice", w / 2 - H.notice.w / 2, H.notice.y, H.notice.w, H.notice.h, false)
	-- Invite friends (G18g, hidden when not supported or restricted): right of the level pill.
	put("invite", x0 + row + 8, 4, H.invite, H.invite, true)
	-- Left: goals under the Roblox menu.
	local menuZone = zone(w, h, "robloxMenu")
	local gy = math.max(menuZone.y + menuZone.h + UiLayout.MARGIN, H.notice.y)
	put("goalsHeader", 12, gy, H.goals.w, H.goals.header, true)
	for i = 1, 3 do
		put(
			"goal" .. i,
			12,
			gy + H.goals.header + H.goals.gap + (i - 1) * (H.goals.row + H.goals.gap),
			H.goals.w,
			H.goals.row,
			false
		)
	end
	-- Right: the menu column, ending above the jump button.
	local column = H.menuButtons * (H.menu.button + H.menu.gap) + H.menu.settings
	local jump = zone(w, h, "jump")
	local top = math.clamp(jump.y - UiLayout.MARGIN - column, 10, 64)
	local mx = w - 12 - H.menu.w
	for i, name in { "menuBoutique", "menuBook", "menuMe", "menuItems" } do
		put(name, mx, top + (i - 1) * (H.menu.button + H.menu.gap), H.menu.w, H.menu.button, true)
	end
	put(
		"menuSettings",
		mx + (H.menu.w - H.menu.settings) / 2,
		top + H.menuButtons * (H.menu.button + H.menu.gap),
		H.menu.settings,
		H.menu.settings,
		true
	)
	-- Right, left of the menu: event cards (community tree, Kar Dede) under the notice strip.
	local cardX = mx - H.eventCard.gap - H.eventCard.w
	local cardY = H.notice.y + H.notice.h + H.eventCard.gap
	for i = 1, 2 do
		put(
			"eventCard" .. i,
			cardX,
			cardY + (i - 1) * (H.eventCard.h + H.eventCard.gap),
			H.eventCard.w,
			H.eventCard.h,
			false
		)
	end
	-- Bottom: the bag row, centred in the space between thumbstick and jump button.
	local cols = UiLayout.bagColumns(w, h, bagSlots)
	local bw = cols * (H.slot + H.slotGap) - H.slotGap + 2 * H.bagPad
	local bh = H.slot + 2 * H.bagPad
	local stick = zone(w, h, "thumbstick")
	local centre = ((stick.x + stick.w) + jump.x) / 2
	local bx = centre - bw / 2
	local by = h - UiLayout.MARGIN - bh
	put("bag", bx, by, bw, bh, false)
	-- Snowball throw button (G18e, only while you carry snowballs): above the bag, by the jump.
	local ball = H.snowball
	put("snowball", jump.x - ball - 8, by - ball - 8, ball, ball, true)
	-- Give the snowball to your Snow Buddy (G18j, only while it follows you): left of it.
	put("buddyFeed", jump.x - 2 * ball - 16, by - ball - 8, ball, ball, true)
	-- Get off the flying sleigh (G18k, only while riding): left of those.
	put("sleighLeave", jump.x - 3 * ball - 24, by - ball - 8, ball, ball, true)
	for i = 1, cols do
		put("slot" .. i, bx + H.bagPad + (i - 1) * (H.slot + H.slotGap), by + H.bagPad, H.slot, H.slot, true)
	end
	return out
end

-- Problems with a layout: tap targets too small on screen, interactive elements in a safe zone,
-- anything off the canvas or two elements on top of each other.
function UiLayout.problems(w: number, h: number, scale: number, rects: { [string]: Rect }): { string }
	local list = {}
	local zones = UiLayout.safeZones(w, h)
	local names = {}
	for name in rects do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local r = rects[name]
		if r.x < 0 or r.y < 0 or r.x + r.w > w + 0.01 or r.y + r.h > h + 0.01 then
			table.insert(list, name .. " is off screen")
		end
		if r.interactive then
			if math.min(r.w, r.h) * scale < UiLayout.MIN_TOUCH_PX - 0.01 then
				table.insert(list, string.format("%s is %.0f px", name, math.min(r.w, r.h) * scale))
			end
			for _, z in zones do
				if UiLayout.overlaps(r, z) then
					table.insert(list, name .. " is in the " .. z.name .. " zone")
				end
			end
		end
	end
	-- Overlaps between top-level elements (a slot sits in the bag, a goal row under its header).
	local top = {
		"coins",
		"level",
		"notice",
		"goalsHeader",
		"goal3",
		"menuItems",
		"menuSettings",
		"bag",
		"eventCard1",
		"eventCard2",
		"snowball",
		"buddyFeed",
		"sleighLeave",
		"invite",
	}
	for i, a in top do
		for j = i + 1, #top do
			local b = top[j]
			if rects[a] and rects[b] and UiLayout.overlaps(rects[a], rects[b]) then
				table.insert(list, a .. " overlaps " .. b)
			end
		end
	end
	return list
end

-- Phones and tablets the tests check (logical px, landscape, touch) plus a desktop.
UiLayout.DEVICES = {
	{ name = "small phone", w = 667, h = 375, touch = true },
	{ name = "large phone", w = 926, h = 428, touch = true },
	{ name = "tablet", w = 1024, h = 768, touch = true },
	{ name = "desktop", w = 1920, h = 1080, touch = false },
}

return UiLayout
