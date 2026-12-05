--!strict
-- Client-side text lookup in the player's language (Shared.Strings; English fallback).
-- Also localizes world labels: the server tags TextLabels with a "TextKey" attribute
-- (and optional "TextParams" JSON) and this module fills in the text locally.

local HttpService = game:GetService("HttpService")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage.Shared.Strings)

local L = {}

local ok, localeId = pcall(function()
	return LocalizationService.RobloxLocaleId
end)
L.locale = Strings.resolveLocale(if ok then localeId else nil)

function L.t(key: string, params: { [string]: any }?): string
	return Strings.get(L.locale, key, params)
end

-- Is there a text for `key` (English at least)?
function L.has(key: string): boolean
	return Strings.Tables.en[key] ~= nil
end

function L.ingredient(id: string): string
	return L.t("ingredient." .. id)
end

function L.result(id: string): string
	return L.t("result." .. id)
end

-- Name of anything a player can own: a boutique item, a set product, a pass, or a result.
function L.item(id: string): string
	if string.match(id, "Set$") then
		return L.t("set." .. string.sub(id, 1, -4))
	end
	local key = "product." .. id
	local text = L.t(key)
	if text ~= key then
		return text
	end
	return L.result(id)
end

local function apply(label: TextLabel)
	local key = label:GetAttribute("TextKey")
	if type(key) ~= "string" or key == "" then
		label.Text = ""
		return
	end
	local params = nil
	local raw = label:GetAttribute("TextParams")
	if type(raw) == "string" and raw ~= "" then
		local decoded, value = pcall(HttpService.JSONDecode, HttpService, raw)
		params = if decoded and type(value) == "table" then value else nil
	end
	label.Text = L.t(key, params)
end

local function watch(inst: Instance)
	if inst:IsA("TextLabel") and inst:GetAttribute("TextKey") ~= nil then
		apply(inst)
		inst:GetAttributeChangedSignal("TextKey"):Connect(function()
			apply(inst)
		end)
		inst:GetAttributeChangedSignal("TextParams"):Connect(function()
			apply(inst)
		end)
	end
end

-- Localizes every tagged label under root, now and when added later.
function L.bindWorld(root: Instance)
	for _, inst in root:GetDescendants() do
		watch(inst)
	end
	root.DescendantAdded:Connect(watch)
end

return L
