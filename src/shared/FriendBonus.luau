--!strict
-- Playing with a friend (G18g): when a Roblox friend has been in the same server for
-- TOGETHER_SECONDS, both get a small XP bonus, at most once per COOLDOWN (saved, so leaving and
-- rejoining does not reset it). Pure, tested with Lune; Server.FriendService does the friend
-- checks and the timing.

local FriendBonus = {}

FriendBonus.XP = 25
FriendBonus.TOGETHER_SECONDS = 300 -- 5 minutes in the same server
FriendBonus.COOLDOWN = 3600 -- once an hour at most

-- `since[userId]` = when that friend was first seen here with us. Friends who left are dropped
-- (the 5 minutes start again when they come back).
function FriendBonus.track(since: { [number]: number }, friendsHere: { number }, now: number)
	local here: { [number]: boolean } = {}
	for _, id in friendsHere do
		here[id] = true
		if since[id] == nil then
			since[id] = now
		end
	end
	for id in since do
		if not here[id] then
			since[id] = nil
		end
	end
end

-- Is the bonus due: a friend here long enough and the hour since the last bonus over?
-- `lastBonus` is a saved os.time() (0 = never).
function FriendBonus.isDue(since: { [number]: number }, lastBonus: number, now: number): boolean
	if lastBonus > 0 and now - lastBonus < FriendBonus.COOLDOWN then
		return false
	end
	for _, at in since do
		if now - at >= FriendBonus.TOGETHER_SECONDS then
			return true
		end
	end
	return false
end

return FriendBonus
