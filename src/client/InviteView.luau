--!strict
-- "Invite" button (G18g): next to the level pill, opens Roblox's own friend invite
-- (SocialService:PromptGameInvite). Shown only when Roblox says this player can send invites and
-- PolicyService allows social features; any failed call keeps it hidden (Shared.Policy).

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local L = require(script.Parent.L)
local Policy = require(ReplicatedStorage.Shared.Policy)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local UiKit = require(script.Parent.UiKit)
local UiLayout = require(ReplicatedStorage.Shared.UiLayout)

local InviteView = {}

function InviteView.start(isPanelOpen: () -> boolean)
	local player = Players.LocalPlayer
	local gui = Ui.make("ScreenGui", {
		Name = "Invite",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 2,
		Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	Ui.bindScale(Ui.make("UIScale", { Parent = gui }))
	local size = UiLayout.HUD.invite
	local button = UiKit.button({
		Size = UDim2.fromOffset(size, size),
		Text = "",
		BackgroundColor3 = UiKit.C.pink,
		Parent = gui,
	})
	-- Wave on top, the word under it, both inside the button (the notice strip is just below).
	Ui.label({
		Size = UDim2.new(1, 0, 0.6, 0),
		Text = "👋",
		MaxTextSize = 22,
		Parent = button,
	})
	Ui.label({
		Size = UDim2.new(1, 4, 0.36, 0),
		Position = UDim2.new(0, -2, 0.58, 0),
		Text = L.t("hud.invite"),
		MaxTextSize = 11,
		Parent = button,
	})
	local function layout()
		local scale = math.max(UiKit.scale, 0.01)
		local w, h = gui.AbsoluteSize.X / scale, gui.AbsoluteSize.Y / scale
		if w <= 0 or h <= 0 then
			return
		end
		local r = UiLayout.hud(w, h, Progression.MAX_BAG).invite
		button.Position = UDim2.fromOffset(r.x, r.y)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	button.Activated:Connect(function()
		Sfx.play("ui.click")
		pcall(function()
			SocialService:PromptGameInvite(player)
		end)
	end)

	task.spawn(function()
		local okPolicy, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		local rules = Policy.fromInfo(okPolicy, info)
		local okInvite, canInvite = pcall(function()
			return SocialService:CanSendGameInviteAsync(player)
		end)
		if not (rules.social and okInvite and canInvite == true) then
			return -- stays hidden
		end
		gui.Enabled = true
		-- Panels cover it (like the other HUD extras).
		while gui.Parent do
			button.Visible = not isPanelOpen()
			task.wait(0.25)
		end
	end)
end

return InviteView
