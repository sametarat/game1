--!strict
-- What PolicyService allows for a player (G18g), read on the client with
-- PolicyService:GetPolicyInfoForPlayerAsync. Pure, tested with Lune. When the call fails (or
-- gives nothing), the player counts as restricted: the safe side.
--   social: invite button and any social links are shown
--   paidRandom: paid random items could be sold (the game sells none; kept for the rule)

local Policy = {}

export type Rules = { social: boolean, paidRandom: boolean, known: boolean }

function Policy.restricted(): Rules
	return { social = false, paidRandom = false, known = false }
end

function Policy.fromInfo(ok: boolean, info: unknown): Rules
	if not ok or type(info) ~= "table" then
		return Policy.restricted()
	end
	local t = info :: { [string]: any }
	local china = t.IsSubjectToChinaPolicies == true
	return {
		-- Only an explicit "allowed": a missing field is not permission.
		social = not china and t.IsContentSharingAllowed ~= false and t.AllowedExternalLinkReferences ~= nil,
		paidRandom = t.ArePaidRandomItemsRestricted == false,
		known = true,
	}
end

return Policy
