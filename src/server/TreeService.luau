--!strict
-- The community tree on this server (G18c): builds the giant tree while Winter Mix is on, counts
-- the snowflakes everybody gives (TreeService.contribute, called by server code only, never by
-- a remote) and shows each new stage. Published for clients as attributes on the tree model:
-- Stage, Count, Goal, Need (flakes for the next stage) and Next (its name); clients draw the
-- card and celebrate when Stage goes up. The star gives everyone here a small gift. Memory only:
-- a new server starts bare.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Billboard = require(script.Parent.Billboard)
local CommunityTree = require(ReplicatedStorage.Shared.CommunityTree)
local KarDedeGift = require(ReplicatedStorage.Shared.KarDedeGift)
local EventService = require(script.Parent.EventService)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)
local WinterTree = require(script.Parent.WinterTree)

local TreeService = {}

-- Gives the star gift to one player (GameService.giveGift, set by init: GameService itself
-- uses TreeService for snowflakes, so it is passed in instead of required).
local giveGift: ((Player, number, number, string, string?) -> ())? = nil

function TreeService.setGiftGiver(fn: (Player, number, number, string, string?) -> ())
	giveGift = fn
end

local state: CommunityTree.State? = nil
local ornaments: { KarDedeGift.Ornament } = {} -- named ornaments from Kar Dede gifts (G18i)
local ornamentSeq = 0
local tree: WinterTree.Tree? = nil

local function publish()
	if not state or not tree then
		return
	end
	local view = CommunityTree.view(state)
	local model = tree.model
	model:SetAttribute("Count", state.count)
	model:SetAttribute("Goal", state.goal)
	model:SetAttribute("Need", view.need)
	model:SetAttribute("Next", view.nextStage or "")
	tree.setStage(state.stage)
end

-- Adds snowflakes given by `player` (already checked and taken by the caller).
function TreeService.contribute(player: Player, amount: number)
	local s = state
	if not s or not tree then
		return
	end
	local reached = CommunityTree.add(s, amount, #Players:GetPlayers())
	publish()
	for _, stage in reached do
		local name = CommunityTree.STAGES[stage]
		print(("[Tree] stage %s (user %d gave the last flakes)"):format(name, player.UserId))
		task.spawn(Billboard.addTree, name)
		if stage == #CommunityTree.STAGES then
			-- Everyone here right now gets the gift (also players who gave nothing).
			local give = giveGift
			if give then
				for _, p in Players:GetPlayers() do
					task.spawn(give, p, CommunityTree.GIFT.coins, CommunityTree.GIFT.xp, "TreeGift", "treeStar")
				end
			end
		end
	end
end

-- Hangs a named ornament for a creature given to Kar Dede (G18i). `name` is already filtered
-- (TextFilter.playerName). Clients draw them from the tree's "Ornaments" attribute.
function TreeService.addOrnament(userId: number, name: string, itemId: string, tier: KarDedeGift.Tier)
	if not tree then
		return
	end
	ornamentSeq += 1
	KarDedeGift.addOrnament(
		ornaments,
		{ seq = ornamentSeq, userId = userId, name = name, itemId = itemId, tier = tier }
	)
	tree.model:SetAttribute("Ornaments", HttpService:JSONEncode(ornaments))
end

function TreeService.isOn(): boolean
	return state ~= nil
end

function TreeService.start(root: Instance)
	EventService.onChanged(function(id: string, on: boolean)
		if id ~= WinterLook.EVENT then
			return
		end
		if on then
			local folder = EventService.folder(id)
			if folder and not tree then
				tree = WinterTree.build(folder, WinterTree.groundY(root))
				state = CommunityTree.new(#Players:GetPlayers())
				publish()
			end
		else
			-- The model went with the event folder.
			tree = nil
			state = nil
			table.clear(ornaments)
		end
	end)
end

return TreeService
