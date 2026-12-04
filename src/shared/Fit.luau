--!strict
-- Size math for placing Studio-made models. Pure.

local Fit = {}

-- Uniform scale factor so the model's largest side becomes `maxSize`.
function Fit.scaleFactor(sizeX: number, sizeY: number, sizeZ: number, maxSize: number): number
	local largest = math.max(sizeX, sizeY, sizeZ)
	if largest ~= largest or largest <= 0 or maxSize ~= maxSize or maxSize <= 0 then
		return 1
	end
	return maxSize / largest
end

return Fit
