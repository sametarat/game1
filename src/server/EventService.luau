--!strict
-- Turns timed events on and off (G18a). The server's own clock (os.time, UTC) decides through
-- Shared.Events; the result is published as workspace attributes ("Event_<id>" true/false and
-- "EventEnds_<id>" = the real end, for the countdown), so every client draws the same thing.
-- Event-only world content lives in MixWorld.Events.<id>; that folder is created when the event
-- starts and destroyed when it ends, so nothing event-only is left behind. Saved rewards stay.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Events = require(ReplicatedStorage.Shared.Events)

local EventService = {}

local active: { [string]: boolean } = {}
local listeners: { (id: string, on: boolean) -> () } = {}
local root: Instance? = nil

local function forced(): string?
	return Events.resolveForce(Config.ForceEvent, workspace:GetAttribute("ForceEvent"), RunService:IsStudio())
end

-- The folder for an event's world content (nil while the event is off).
function EventService.folder(id: string): Folder?
	local parent = root and root:FindFirstChild("Events")
	return if parent then parent:FindFirstChild(id) :: Folder? else nil
end

function EventService.isActive(id: string): boolean
	return active[id] == true
end

-- Called with (id, on) whenever an event starts or ends (and once for events already on).
function EventService.onChanged(callback: (id: string, on: boolean) -> ())
	table.insert(listeners, callback)
	for id, on in active do
		if on then
			task.spawn(callback, id, true)
		end
	end
end

local function update()
	local now = os.time()
	local set = Events.active(now, forced())
	for _, event in Events.LIST do
		local on = set[event.id] == true
		workspace:SetAttribute(Events.endAttribute(event.id), event.endUtc)
		if on ~= (active[event.id] == true) then
			active[event.id] = on
			workspace:SetAttribute(Events.activeAttribute(event.id), on)
			local holder = root and root:FindFirstChild("Events")
			if holder then
				local existing = holder:FindFirstChild(event.id)
				if on and not existing then
					local folder = Instance.new("Folder")
					folder.Name = event.id
					folder.Parent = holder
				elseif not on and existing then
					existing:Destroy() -- everything event-only goes with it
				end
			end
			print(("[Events] %s %s"):format(event.id, if on then "on" else "off"))
			for _, callback in listeners do
				task.spawn(callback, event.id, on)
			end
		elseif workspace:GetAttribute(Events.activeAttribute(event.id)) == nil then
			workspace:SetAttribute(Events.activeAttribute(event.id), on)
		end
	end
end

function EventService.start(worldRoot: Instance)
	root = worldRoot
	local holder = Instance.new("Folder")
	holder.Name = "Events"
	holder.Parent = worldRoot
	update()
	-- Re-check at the next start/end (exact) and at least once a minute (clock drift, Studio).
	task.spawn(function()
		while true do
			local untilChange = Events.nextChange(os.time()) or 60
			task.wait(math.clamp(untilChange, 1, 60))
			update()
		end
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("ForceEvent"):Connect(update)
	end
end

return EventService
