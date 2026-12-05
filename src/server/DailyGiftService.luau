--!strict
-- Who hands out the daily gift (G18d): the gift box on the plaza, or Kar Dede during Winter Mix
-- (the box is put away meanwhile and comes back after). Server.GameService asks where the giver
-- is for the distance check of a ClaimDaily request.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventService = require(script.Parent.EventService)
local KarDede = require(script.Parent.KarDede)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)

local DailyGiftService = {}

local box: Model? = nil
local boxParent: Instance? = nil
local karDede: Model? = nil
local karScale = 1
local winterRoot: Instance? = nil

local function groundY(root: Instance, x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { root }
	local hit = workspace:Raycast(Vector3.new(x, 100, z), Vector3.new(0, -140, 0), params)
	return if hit then hit.Position.Y else 0
end

-- Where the current giver stands (nil while neither exists).
function DailyGiftService.giverPosition(): Vector3?
	local giver = karDede or (box and box.Parent and box)
	if giver then
		return giver:GetPivot().Position
	end
	return nil
end

-- How close a player must be: the prompt distance plus the giver's own size.
function DailyGiftService.reach(): number
	return if karDede then WinterLook.KAR_DEDE_RADIUS + 12 else 12 + 2
end

-- Rebuilds Kar Dede at a new size (G18j: he grows with the community's snowballs).
function DailyGiftService.setKarDedeScale(scale: number)
	karScale = scale
	local old = karDede
	local folder = EventService.folder(WinterLook.EVENT)
	local root = winterRoot
	if not old or not folder or not root then
		return
	end
	karDede = KarDede.build(folder, groundY(root, WinterLook.KAR_DEDE[1], WinterLook.KAR_DEDE[2]), scale)
	old:Destroy()
end

-- Kar Dede's model while the event is on (for the growth show).
function DailyGiftService.karDede(): Model?
	return karDede
end

function DailyGiftService.start(root: Instance, startScale: number?)
	winterRoot = root
	karScale = startScale or 1
	local found = root:FindFirstChild("GiftBox")
	if found and found:IsA("Model") then
		box = found
		boxParent = root
	end
	EventService.onChanged(function(id: string, on: boolean)
		if id ~= WinterLook.EVENT then
			return
		end
		if on then
			local folder = EventService.folder(id)
			if folder and not karDede then
				karDede = KarDede.build(folder, groundY(root, WinterLook.KAR_DEDE[1], WinterLook.KAR_DEDE[2]), karScale)
			end
			if box then
				box.Parent = nil -- Kar Dede gives the gift now
			end
		else
			karDede = nil -- went with the event folder
			if box then
				box.Parent = boxParent
			end
		end
	end)
end

return DailyGiftService
