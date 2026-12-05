--!strict
-- Kar Dede grows with the community's snowballs (G18j). One Shared.KarDedeGrowth state per
-- server while Winter Mix is on: it starts small, every snowball given adds points, and at each
-- new height Kar Dede is rebuilt bigger and everyone here gets that height's fixed gift (once).
-- The numbers are published on the event folder for the HUD card ("Kar Dede: 3/5").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Billboard = require(script.Parent.Billboard)
local DailyGiftService = require(script.Parent.DailyGiftService)
local EventService = require(script.Parent.EventService)
local KarDedeGrowth = require(ReplicatedStorage.Shared.KarDedeGrowth)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)

local KarDedeGrowthService = {}

local state: KarDedeGrowth.State? = nil
-- Gives one player a height's gift (GameService; passed in to avoid a require cycle).
local giveGift: ((Player, number, boolean) -> ())? = nil
local onGrew: ((number) -> ())? = nil

local function publish()
	local s = state
	local folder = EventService.folder(WinterLook.EVENT)
	if not s or not folder then
		return
	end
	folder:SetAttribute("KarDedeStep", s.step)
	folder:SetAttribute("KarDedePoints", s.points)
	folder:SetAttribute("KarDedeGoal", s.goal)
end

function KarDedeGrowthService.isOn(): boolean
	return state ~= nil
end

-- Fully grown: snowballs are not taken any more.
function KarDedeGrowthService.isGiant(): boolean
	local s = state
	return s ~= nil and s.step >= KarDedeGrowth.MAX_STEP
end

-- A snowball worth `points` from `player` (already checked and used by the caller).
function KarDedeGrowthService.give(player: Player, points: number)
	local s = state
	if not s then
		return
	end
	local now = os.time()
	local reached = KarDedeGrowth.add(s, points, #Players:GetPlayers(), player.UserId, now)
	publish()
	for _, step in reached do
		print(("[KarDede] height %d (user %d gave the last snowball)"):format(step, player.UserId))
		DailyGiftService.setKarDedeScale(KarDedeGrowth.SCALES[step])
		task.spawn(Billboard.addSnowman, step)
		local grew = onGrew
		if grew then
			grew(step)
		end
		-- Everyone here right now gets it (also players who gave nothing), once per height.
		local give = giveGift
		if give then
			for _, p in Players:GetPlayers() do
				if KarDedeGrowth.claim(s, step, p.UserId) then
					task.spawn(give, p, step, KarDedeGrowth.isHelper(s, p.UserId, now))
				end
			end
		end
	end
end

function KarDedeGrowthService.start(gift: (Player, number, boolean) -> (), grew: (number) -> ())
	giveGift = gift
	onGrew = grew
	EventService.onChanged(function(id: string, on: boolean)
		if id ~= WinterLook.EVENT then
			return
		end
		if on then
			state = KarDedeGrowth.new(#Players:GetPlayers())
			task.defer(publish) -- the folder exists once every onChanged listener ran
		else
			state = nil
		end
	end)
end

return KarDedeGrowthService
