--!strict
-- Content ids that must never be used where they are (pure, tested with Lune). Server.AssetAudit
-- clears them from the place at start and names where they were.
-- 203785492 is a SOUND ("Pop Close Sound"); a Studio/Toolbox object used it as an image or
-- texture, which made Roblox log "Asset type does not match requested type".

local AssetRules = {}

-- Bad id -> why (shown in the Studio warning).
AssetRules.BAD_IDS = {
	["203785492"] = "a sound id used as an image/texture",
} :: { [string]: string }

-- Content properties that load an asset of a fixed type.
AssetRules.CONTENT_PROPERTIES = {
	"Image",
	"Texture",
	"TextureID",
	"TextureId",
	"MeshId",
	"ColorMap",
	"MetalnessMap",
	"NormalMap",
	"RoughnessMap",
	"SkyboxBk",
	"SkyboxDn",
	"SkyboxFt",
	"SkyboxLf",
	"SkyboxRt",
	"SkyboxUp",
	"SunTextureId",
	"MoonTextureId",
	"HoverImage",
	"PressedImage",
	"AnimationId",
	"SoundId",
}

-- The numeric id inside a content string ("rbxassetid://123", "http://www.roblox.com/asset/?id=123").
function AssetRules.idOf(content: string): string?
	return string.match(content, "rbxassetid://(%d+)")
		or string.match(content, "[?&]id=(%d+)")
		or string.match(content, "^(%d+)$")
end

-- Why `content` is bad for `property`, or nil when it is fine. A bad id is only bad where it
-- is loaded as something else (203785492 stays fine as a SoundId).
function AssetRules.problem(property: string, content: unknown): string?
	if type(content) ~= "string" or content == "" then
		return nil
	end
	local id = AssetRules.idOf(content)
	if not id then
		return nil
	end
	local reason = AssetRules.BAD_IDS[id]
	if reason and property ~= "SoundId" then
		return reason
	end
	return nil
end

return AssetRules
