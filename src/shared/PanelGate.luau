--!strict
-- When the big mix panel at the Mix Computer may open by itself. Pure, tested with Lune.
-- After a mix the player is still standing at the computer; reopening the panel right away
-- covered the result card and the "... discovered X for the first time!" announcement. So:
--   * while a mix show runs (mixing, reveal, result card, announcement) the panel stays shut;
--   * after the show it does not reopen by itself: the player presses the Mix prompt again
--     (or walks away and comes back, which is a fresh arrival).

local PanelGate = {}

PanelGate.IDLE_SECONDS = 0.5 -- the card and announcement must be gone this long before the show counts as over
PanelGate.MAX_SHOW_SECONDS = 30 -- safety: a show never blocks the panel longer than this

export type Gate = {
	showing: boolean,
	awaitingResult: boolean, -- mix started, its result card has not appeared yet
	waitForPrompt: boolean, -- show over, panel only on an explicit prompt
	startedAt: number,
	idleSince: number?,
}

function PanelGate.new(): Gate
	return { showing = false, awaitingResult = false, waitForPrompt = false, startedAt = 0, idleSince = nil }
end

function PanelGate.mixStarted(gate: Gate, now: number)
	gate.showing = true
	gate.awaitingResult = true
	gate.waitForPrompt = true
	gate.startedAt = now
	gate.idleSince = nil
end

-- The result (card, egg flight or nothing) is on screen now; the show ends once things are quiet.
function PanelGate.resultShown(gate: Gate)
	gate.awaitingResult = false
end

-- Call often. `busy` = the result card or an announcement is still on screen.
function PanelGate.update(gate: Gate, now: number, busy: boolean)
	if not gate.showing then
		return
	end
	if now - gate.startedAt >= PanelGate.MAX_SHOW_SECONDS then
		gate.showing = false
		return
	end
	if gate.awaitingResult or busy then
		gate.idleSince = nil
		return
	end
	gate.idleSince = gate.idleSince or now
	if now - (gate.idleSince :: number) >= PanelGate.IDLE_SECONDS then
		gate.showing = false
	end
end

-- The player pressed the Mix prompt: opens again (not in the middle of a show).
function PanelGate.prompt(gate: Gate)
	if not gate.showing then
		gate.waitForPrompt = false
	end
end

-- Walking out of range: the next arrival opens the panel by itself again.
function PanelGate.setNear(gate: Gate, near: boolean)
	if not near and not gate.showing then
		gate.waitForPrompt = false
	end
end

function PanelGate.canOpen(gate: Gate, near: boolean): boolean
	return near and not gate.showing and not gate.waitForPrompt
end

return PanelGate
