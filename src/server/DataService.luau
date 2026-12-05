--!strict
-- Loads and saves player data with ProfileStore (session locked, autosaved).
-- In Studio a mock store is used unless ServerScriptService has the attribute UseRealDataStore = true.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local PlayerData = require(script.Parent.PlayerData)
local Strings = require(game:GetService("ReplicatedStorage").Shared.Strings)

type Data = PlayerData.Data

-- v2: trend ingredient set (G10g); v1 ids are gone. The engine-test build (scripts/engine-test.sh)
-- marks Workspace with IsTestPlace: it shares the universe, so it must never touch real profiles.
local STORE_NAME = if workspace:GetAttribute("IsTestPlace") == true then "PlayerData_test" else "PlayerData_v2"

local DataService = {}

local useRealStore = not RunService:IsStudio() or ServerScriptService:GetAttribute("UseRealDataStore") == true
local baseStore = ProfileStore.New(STORE_NAME, PlayerData.newTemplate())
local store = if useRealStore then baseStore else baseStore.Mock

if RunService:IsStudio() then
	print(
		if useRealStore
			then "[DataService] Studio: using the REAL DataStore (UseRealDataStore = true)"
			else "[DataService] Studio: using the MOCK DataStore (data resets when the test ends)"
	)
end

local profiles: { [Player]: any } = {}
local loadedCallbacks: { (Player, Data) -> () } = {}

-- Runs callback for every player whose data finishes loading (and for players already loaded).
function DataService.onLoaded(callback: (Player, Data) -> ())
	table.insert(loadedCallbacks, callback)
	for player, profile in profiles do
		task.spawn(callback, player, profile.Data)
	end
end

-- Returns the player's data only while the session is active on this server.
function DataService.getData(player: Player): Data?
	local profile = profiles[player]
	if profile and profile:IsActive() then
		return profile.Data
	end
	return nil
end

-- Saves the player's profile now and waits until a save whose data passes `isSaved` has gone
-- through (receipts: PurchaseGranted only after the PurchaseId is stored). False on timeout or
-- when the session is gone.
function DataService.saveAndWait(player: Player, isSaved: (savedData: any) -> boolean, timeout: number): boolean
	local profile = profiles[player]
	if not profile or not profile:IsActive() then
		return false
	end
	if isSaved(profile.LastSavedData) then
		return true
	end
	local done = false
	local conn = profile.OnAfterSave:Connect(function(saved)
		if isSaved(saved) then
			done = true
		end
	end)
	profile:Save()
	local untilTime = os.clock() + timeout
	while not done and os.clock() < untilTime and profile:IsActive() do
		task.wait(0.2)
	end
	conn:Disconnect()
	return done
end

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync("Player_" .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if profile == nil then
		-- Could not get the session (DataStore down or another server holds it too long).
		if player.Parent == Players then
			player:Kick(Strings.get(Strings.resolveLocale(player.LocaleId), "kick.loadFailed"))
		end
		return
	end

	profile:AddUserId(player.UserId) -- GDPR
	profile:Reconcile()
	PlayerData.sanitize(profile.Data)

	-- A brew still pending at load means the last server crashed mid-brew: finish it now.
	PlayerData.finishBrew(profile.Data, os.time(), PlayerData.newRolls())

	-- Runs synchronously right before the final save (leave, shutdown or another server taking over),
	-- so a brew in progress is granted and saved instead of lost. Must not yield.
	profile.OnLastSave:Connect(function()
		local outcome = PlayerData.finishBrew(profile.Data, os.time(), PlayerData.newRolls())
		if outcome then
			-- XP, goals and zone unlocks of that brew are kept too (G16b); none of this yields.
			local news = PlayerData.newNews()
			PlayerData.recordOutcome(profile.Data, news, outcome, false)
			PlayerData.settle(profile.Data, news, math.random())
		end
	end)

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		if player.Parent == Players then
			player:Kick(Strings.get(Strings.resolveLocale(player.LocaleId), "kick.otherServer"))
		end
	end)

	if player.Parent ~= Players then
		-- Left while loading.
		profile:EndSession()
		return
	end

	profiles[player] = profile
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, profile.Data)
	end
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	if profile then
		-- EndSession fires OnLastSave, which finishes any pending brew before saving.
		profile:EndSession()
	end
end

function DataService.start()
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	-- ProfileStore saves all active profiles on shutdown itself (firing OnLastSave first).
	-- This extra hook covers the mock store, which skips the shutdown save, so the
	-- in-memory data stays consistent too.
	game:BindToClose(function()
		for _, profile in profiles do
			PlayerData.finishBrew(profile.Data, os.time(), PlayerData.newRolls())
		end
	end)
end

return DataService
