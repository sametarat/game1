--!strict
-- Keeps boutique effects light on phones (G12): other players' auras beyond
-- CosmeticLooks.FAR_DISTANCE studs emit fewer particles and their trails switch off; with
-- "Reduce effects" on, every aura (also your own) is thinned and other players' trails are off.
-- Reads the base rate the builder stored ("CosmeticBaseRate") and never raises it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticLooks = require(ReplicatedStorage.Shared.CosmeticLooks)
local QualityView = require(script.Parent.QualityView)

local CosmeticLod = {}

local INTERVAL = 1 -- seconds between checks (cheap: a few instances per player)

local reduceEffects = false

function CosmeticLod.setReduceEffects(on: boolean)
	reduceEffects = on
end

local function update(me: BasePart?)
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character and root then
			local isMe = other == Players.LocalPlayer
			local distance = if isMe or not me then 0 else (root.Position - me.Position).Magnitude
			local folder = character:FindFirstChild("Cosmetics")
			-- Emitters/trails live under the Cosmetics folder; their attachments sit on body parts.
			local list = {}
			if folder then
				for _, model in folder:GetChildren() do
					for _, d in model:GetChildren() do
						table.insert(list, d)
					end
					local attachmentName = model:GetAttribute("Attachment")
					local a = if type(attachmentName) == "string"
						then character:FindFirstChild(attachmentName, true)
						else nil
					if a then
						for _, d in a:GetChildren() do
							table.insert(list, d)
						end
					end
				end
			end
			local glow = character:FindFirstChild("SetGlowAttachment", true)
			if glow then
				for _, d in glow:GetChildren() do
					table.insert(list, d)
				end
			end
			for _, d in list do
				if d:IsA("ParticleEmitter") then
					local base = d:GetAttribute("CosmeticBaseRate")
					if type(base) == "number" then
						d.Rate = QualityView.rate(CosmeticLooks.rateFor(base, distance, reduceEffects))
					end
				elseif d:IsA("Trail") and d.Parent and d.Parent.Parent and d.Parent.Parent.Name == "Cosmetics" then
					local far = distance > CosmeticLooks.FAR_DISTANCE
					d.Enabled = isMe or not (far or reduceEffects)
				end
			end
		end
	end
end

function CosmeticLod.start()
	task.spawn(function()
		while true do
			local character = Players.LocalPlayer.Character
			local me = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			pcall(update, me)
			task.wait(INTERVAL)
		end
	end)
end

return CosmeticLod
