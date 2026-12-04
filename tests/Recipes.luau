-- Test helper: one table that exposes both the shared Catalog and the server-only RecipeBook,
-- so older tests can keep using `Recipes.X`.
local Catalog = require("../src/shared/Catalog")
local RecipeBook = require("../src/server/RecipeBook")

return setmetatable({}, {
	__index = function(_, key)
		local value = RecipeBook[key]
		if value == nil then
			value = Catalog[key]
		end
		return value
	end,
})
