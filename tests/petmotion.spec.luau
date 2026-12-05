local T = require("./TestLib")
local PetMotion = require("../src/shared/PetMotion")
local PetVisual = require("../src/shared/PetVisual")

local function target(x: number, z: number, speed: number?): any
	return { x = x, y = 0, z = z, ownerX = x - 3, ownerZ = z, speed = speed or 0, moveYaw = 0 }
end

-- Runs `seconds` towards a fixed target 10 studs away; returns the distance left.
local function chase(fps: number, seconds: number): number
	local state = PetMotion.new(target(0, 0), 0, 0)
	local goal = target(10, 0)
	local dt = 1 / fps
	for i = 1, math.floor(seconds * fps + 0.5) do
		state = PetMotion.step(state, goal, 0, dt, i * dt)
	end
	return 10 - state.x
end

return T.describe("Pet motion (G14)", function()
	T.it("30 and 144 FPS close in on the target alike (within 5%)", function()
		for _, seconds in { 1 / 6, 1 / 3, 0.5, 1 } do -- whole frames at both rates
			local slow, fast = chase(30, seconds), chase(144, seconds)
			T.expectTrue(
				math.abs(slow - fast) <= 0.05 * math.max(slow, fast),
				string.format("%.2fs: %.3f vs %.3f", seconds, slow, fast)
			)
		end
	end)

	T.it("standing still, small shuffles never make the pet turn back and forth", function()
		local state = PetMotion.new(target(3, 0), 0, 0)
		local yaws = {}
		for i = 1, 600 do
			local noise = math.sin(i * 1.7) * 0.15 -- the owner sways a little
			local goal = target(3 + noise, noise)
			goal.ownerX, goal.ownerZ = noise, noise
			state = PetMotion.step(state, goal, 0, 1 / 60, i / 60)
			if i > 120 then
				table.insert(yaws, state.yaw)
			end
		end
		local low, high = math.huge, -math.huge
		for _, yaw in yaws do
			low, high = math.min(low, yaw), math.max(high, yaw)
		end
		T.expectTrue(high - low < math.rad(1), string.format("yaw wobbles %.2f deg", math.deg(high - low)))
	end)

	T.it("more than 25 studs away: the pet jumps there instead of flying across", function()
		local state = PetMotion.new(target(0, 0), 0, 0)
		local next = PetMotion.step(state, target(30, 0), 0, 1 / 60, 0)
		T.expectTrue(next.teleported)
		T.expectEqual(next.x, 30)
		local near = PetMotion.step(state, target(20, 0), 0, 1 / 60, 0)
		T.expectTrue(not near.teleported)
	end)

	T.it("never more than 1 stud below the floor, even when the floor jumps up", function()
		local state = PetMotion.new(target(0, 0), 0, 0)
		for i = 1, 240 do
			local floor = if i > 30 then 4 else 0 -- a high step
			state = PetMotion.step(state, target(0, 0), floor, 1 / 60, i / 60)
			T.expectTrue(
				state.renderY >= floor - 1,
				string.format("frame %d: %.2f vs floor %d", i, state.renderY, floor)
			)
		end
	end)

	T.it("bobs at most 0.3 studs, pets out of step", function()
		T.expectTrue(PetMotion.BOB_HEIGHT <= 0.3)
		local a = PetMotion.new(target(0, 0), 0, 0)
		local b = PetMotion.new(target(0, 0), 0, 2)
		local high, low = -math.huge, math.huge
		for i = 1, 300 do
			a = PetMotion.step(a, target(0, 0), 0, 1 / 60, i / 60)
			b = PetMotion.step(b, target(0, 0), 0, 1 / 60, i / 60)
			high, low = math.max(high, a.renderY - a.y), math.min(low, a.renderY - a.y)
		end
		T.expectTrue(high <= 0.3 and low >= -0.3)
		T.expectTrue(math.abs(a.renderY - b.renderY) > 0.01, "same rhythm")
	end)

	T.it("walk, turn, jump, teleport, stairs: no frame jumps 0.6 studs or more (60 FPS)", function()
		local report = PetMotion.simulate(PetMotion.sampleWalk(60), 60, PetVisual.OFFSET)
		T.expectTrue(report.maxJump < 0.6, string.format("max jump %.2f", report.maxJump))
		T.expectEqual(report.teleports, 1)
		T.expectTrue(report.minAboveFloor >= -1)
	end)

	T.it("far pets of other players are hidden or updated less often; yours always fully", function()
		T.expectEqual(PetMotion.updateMode(true, 1000), "full")
		T.expectEqual(PetMotion.updateMode(false, 200), "hidden")
		T.expectEqual(PetMotion.updateMode(false, 100), "slow")
		T.expectEqual(PetMotion.updateMode(false, 20), "full")
	end)

	T.it("yaw stays within one turn when the owner walks in circles", function()
		local state = PetMotion.new(target(0, 0), 0, 0)
		for i = 1, 3000 do
			local a = i * 0.05
			local goal = target(math.cos(a) * 5, math.sin(a) * 5, 16)
			goal.moveYaw = a * 3
			state = PetMotion.step(state, goal, 0, 1 / 60, i / 60)
			T.expectTrue(state.yaw >= -math.pi - 1e-9 and state.yaw < math.pi + 1e-9, tostring(state.yaw))
		end
	end)
end)
