--!nocheck
-- In-engine map test (G10l). Runs inside the real Roblox engine through Open Cloud Luau
-- Execution on the TEST place (scripts/engine-test.sh). Server scripts do not auto-run there and
-- physics does not step, so this script builds the map itself and checks it with pathfinding,
-- raycasts and an audit. Returns { checks = { { name, ok, detail } } } as JSON-friendly data.

local Lighting = game:GetService("Lighting")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local MapLayout = require(ReplicatedStorage.Shared.MapLayout)
local MapBuilder = require(ServerScriptService.Server.MapBuilder)
local CommunityTree = require(ReplicatedStorage.Shared.CommunityTree)
local KarDede = require(ServerScriptService.Server.KarDede)
local SnowService = require(ServerScriptService.Server.SnowService)
local Sleigh = require(ReplicatedStorage.Shared.Sleigh)
local SleighService = require(ServerScriptService.Server.SleighService)
local WinterDecor = require(ServerScriptService.Server.WinterDecor)
local WinterLook = require(ReplicatedStorage.Shared.WinterLook)
local WinterTeaser = require(ReplicatedStorage.Shared.WinterTeaser)
local WinterTeaserService = require(ServerScriptService.Server.WinterTeaserService)
local WinterTree = require(ServerScriptService.Server.WinterTree)

local WALK_SPEED = 16 -- Roblox default Humanoid.WalkSpeed
local MAX_WALK_SECONDS = 15
local JUMP_HEIGHT = 7.2 -- Roblox default Humanoid.JumpHeight
local MAX_PARTS = 800
local MAX_LIGHT = 2
local MAX_EMISSION = 0.5

local checks = {}
local function check(name: string, ok: boolean, detail: string?)
	table.insert(checks, { name = name, ok = ok, detail = detail or "" })
	print(string.format("[%s] %s %s", if ok then "OK" else "FAIL", name, detail or ""))
end

local built = MapBuilder.build()
local root = built.root
-- Winter Mix content (G18b/G18c) is built too: every check below runs with the most that can
-- stand on the map (the event only adds things). The tree is shown complete.
local winterFolder = Instance.new("Folder")
winterFolder.Name = "WinterMix"
winterFolder.Parent = root:FindFirstChild("Events") or root
WinterDecor.build(root, winterFolder)
local winterTree = WinterTree.build(winterFolder, WinterTree.groundY(root))
winterTree.setStage(#CommunityTree.STAGES)
local karDede = KarDede.build(winterFolder, MapLayout.PLAZA_HEIGHT) -- (G18d) on the plaza edge
SnowService.buildPiles(root, winterFolder) -- (G18e) snow piles in every zone
SnowService.buildSecrets(root, winterFolder) -- (G18j) hidden Carrots and Coal
local winterSecrets = winterFolder:FindFirstChild("WinterSecrets") :: Folder
local snowPiles = winterFolder:FindFirstChild("SnowPiles") :: Folder
-- (G18k) reindeer by the tree, the Sleigh Stop and the sleigh parked at it (anchored here).
local reindeer = SleighService.buildReindeer(root, winterFolder)
local sleighStop = SleighService.buildStop(root, winterFolder)
local sleigh = SleighService.buildSleigh(winterFolder, SleighService.stopGround(root), true)
task.wait(1) -- let the navigation mesh catch up with the new geometry

local floorY = MapLayout.ZONE_FLOOR_TOP
local spawnPoint = Vector3.new(MapLayout.PLAYER_SPAWN[1], MapLayout.PLAZA_HEIGHT + 3, MapLayout.PLAYER_SPAWN[2])

------------------------------------------------------------------ targets
local targets = {}
for i = 1, MapLayout.MAX_SPAWNS do
	local zone, x, z = MapLayout.getSpawnPlacement(i)
	table.insert(targets, {
		name = "malzeme " .. i .. " (" .. MapLayout.Zones[zone].id .. ")",
		pos = Vector3.new(x, floorY + 3, z),
		ground = true,
	})
end
for zone = 1, #MapLayout.Zones do
	for spot = 1, MapLayout.EGG_SPOT_COUNT do
		local x, z = MapLayout.getEggSpot(zone, spot)
		table.insert(targets, {
			name = "yumurta " .. MapLayout.Zones[zone].id .. " #" .. spot,
			pos = Vector3.new(x, floorY + 3, z),
			ground = true,
		})
	end
end
do
	-- Stand in front of the shop counter (on the door side) and the Mix Computer.
	local shop = built.shopPosition
	local toPlaza = Vector3.new(-shop.X, 0, -shop.Z).Unit
	-- Where a broken path stops: just outside the door, just inside it, then the counter.
	local doorOut = MapLayout.SHOP_COUNTER_INSET + 3
	local doorIn = MapLayout.SHOP_COUNTER_INSET - 2.5
	table.insert(targets, {
		name = "dükkân kapısı önü",
		pos = Vector3.new(shop.X, floorY + 3, shop.Z) + toPlaza * doorOut,
		ground = false,
	})
	table.insert(targets, {
		name = "dükkân kapısı içi",
		pos = Vector3.new(shop.X, floorY + 3, shop.Z) + toPlaza * doorIn,
		ground = false,
	})
	table.insert(
		targets,
		{ name = "dükkân tezgâhı", pos = Vector3.new(shop.X, floorY + 3, shop.Z) + toPlaza * 2.5, ground = false }
	)
	-- Daily gift (G18d): the plaza gift box and Kar Dede, from the plaza side.
	table.insert(targets, {
		name = "Hediye kutusu",
		pos = Vector3.new(MapLayout.GIFT_BOX[1] - 3, MapLayout.PLAZA_HEIGHT + 3, MapLayout.GIFT_BOX[2] + 3),
		ground = false,
	})
	local kx, kz = WinterLook.KAR_DEDE[1], WinterLook.KAR_DEDE[2]
	local toPlaza = Vector3.new(-kx, 0, -kz).Unit
	table.insert(targets, {
		name = "Kar Dede önü",
		pos = Vector3.new(kx, MapLayout.PLAZA_HEIGHT + 3, kz) + toPlaza * (WinterLook.KAR_DEDE_RADIUS + 3),
		ground = false,
	})
	-- In front of the giant tree, on the plaza side (G18c).
	local tx, tz, tr = CommunityTree.footprint()
	local toCentre = Vector3.new(-tx, 0, -tz).Unit
	table.insert(targets, {
		name = "Yılbaşı ağacı önü",
		pos = Vector3.new(tx, MapLayout.PLAZA_HEIGHT + 3, tz) + toCentre * (tr + 2),
		ground = false,
	})
	-- Snow piles (G18e): reachable on foot, from the side towards the zone centre.
	for _, pile in WinterLook.snowPiles() do
		local cx, cz = MapLayout.getZoneCenter(pile.zoneIndex)
		local toCentre = Vector3.new(cx - pile.x, 0, cz - pile.z)
		local side = if toCentre.Magnitude > 0.1 then toCentre.Unit else Vector3.new(1, 0, 0)
		table.insert(targets, {
			name = "kar yığını " .. pile.id .. " (" .. MapLayout.Zones[pile.zoneIndex].id .. ")",
			pos = Vector3.new(pile.x, floorY + 3, pile.z) + side * 3.5,
			ground = true,
		})
	end
	-- Hidden Carrots and Coal (G18j): reachable on foot too.
	for _, secret in WinterLook.winterSecrets() do
		local cx, cz = MapLayout.getZoneCenter(secret.zoneIndex)
		local toCentre = Vector3.new(cx - secret.x, 0, cz - secret.z)
		local side = if toCentre.Magnitude > 0.1 then toCentre.Unit else Vector3.new(1, 0, 0)
		table.insert(targets, {
			name = "gizli " .. secret.item .. " " .. secret.id .. " (" .. MapLayout.Zones[secret.zoneIndex].id .. ")",
			pos = Vector3.new(secret.x, floorY + 3, secret.z) + side * 2.5,
			ground = true,
		})
	end
	-- The Sleigh Stop (G18k): where riders get on and are put down again.
	table.insert(targets, {
		name = "Kızak Durağı (iniş noktası)",
		pos = Vector3.new(Sleigh.EXIT[1], SleighService.stopGround(root) + 3, Sleigh.EXIT[2]),
		ground = true,
	})
	local c = built.computer.Position
	table.insert(
		targets,
		{ name = "Mix Bilgisayarı", pos = Vector3.new(c.X, MapLayout.PLAZA_HEIGHT + 3, c.Z + 3.5), ground = false }
	)
end

------------------------------------------------------------------ 1) pathfinding
local path =
	PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4 })
local pathFails = {}
local slowest, slowestName = 0, ""
for _, t in targets do
	local ok, err = pcall(function()
		path:ComputeAsync(spawnPoint, t.pos)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		table.insert(pathFails, t.name .. " (" .. (if ok then tostring(path.Status) else tostring(err)) .. ")")
	else
		local length, last = 0, spawnPoint
		for _, w in path:GetWaypoints() do
			length += (w.Position - last).Magnitude
			last = w.Position
		end
		local seconds = length / WALK_SPEED
		if seconds > slowest then
			slowest, slowestName = seconds, t.name
		end
		if seconds > MAX_WALK_SECONDS then
			table.insert(pathFails, string.format("%s çok uzak (%.1f sn)", t.name, seconds))
		end
	end
end
check(
	"Yol bulma: doğma noktasından " .. #targets .. " hedefe yol var ve ≤15 sn",
	#pathFails == 0,
	if #pathFails > 0 then table.concat(pathFails, "; ") else string.format("en uzak: %s %.1f sn", slowestName, slowest)
)
-- Boutique (G12): walkable to the mirror and inside to the mannequins; small part budget;
-- the mirror and the three mannequins carry their prompt attributes.
do
	local boutique = root:FindFirstChild("Boutique")
	if not boutique then
		check("Butik: haritada var", false, "MixWorld.Boutique yok")
	else
		local parts, mirror, mannequins = 0, nil, 0
		for _, d in boutique:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				if d:GetAttribute("BoutiqueMirror") then
					mirror = d
				end
				if type(d:GetAttribute("MannequinSet")) == "string" then
					mannequins += 1
				end
			end
		end
		check(
			"Butik: ≤ " .. MapLayout.BOUTIQUE_MAX_PARTS .. " parça, ayna + 3 manken",
			parts <= MapLayout.BOUTIQUE_MAX_PARTS and mirror ~= nil and mannequins == 3,
			string.format("%d parça, ayna %s, %d manken", parts, if mirror then "var" else "YOK", mannequins)
		)
		local x, z = MapLayout.getBoutique()
		local fx, fz = MapLayout.getBoutiqueFacing()
		local front = Vector3.new(fx - x, 0, fz - z).Unit
		local goals = {
			{
				"butik aynası önü",
				(if mirror then mirror.Position else Vector3.new(x, 0, z)) * Vector3.new(1, 0, 1) + front * 3,
			},
			{ "butik içi (mankenler)", Vector3.new(x, 0, z) + front * 0.5 },
		}
		local fails, detail = {}, {}
		for _, g in goals do
			local target = g[2] + Vector3.new(0, floorY + 3, 0)
			local ok = pcall(function()
				path:ComputeAsync(spawnPoint, target)
			end)
			if not ok or path.Status ~= Enum.PathStatus.Success then
				table.insert(fails, g[1] .. " (" .. tostring(path.Status) .. ")")
			else
				local length, last = 0, spawnPoint
				for _, w in path:GetWaypoints() do
					length += (w.Position - last).Magnitude
					last = w.Position
				end
				table.insert(detail, string.format("%s %.1f sn", g[1], length / WALK_SPEED))
			end
		end
		check(
			"Yol bulma: butik/ayna",
			#fails == 0,
			if #fails > 0 then table.concat(fails, "; ") else table.concat(detail, ", ")
		)
	end
end

------------------------------------------------------------------ 2) sight lines
local function clearLine(from: Vector3, to: Vector3, target: Instance): (boolean, string)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {}
	local hit = workspace:Raycast(from, to - from, params)
	if not hit or hit.Instance == target or hit.Instance:IsDescendantOf(target) then
		return true, ""
	end
	if (hit.Position - from).Magnitude >= (to - from).Magnitude - 1 then
		return true, ""
	end
	return false, hit.Instance:GetFullName()
end
local cauldronTop = built.cauldronBody.Position + Vector3.new(0, built.cauldronBody.Size.Y / 2, 0)
local okSee, blocker = clearLine(spawnPoint + Vector3.new(0, 2, 0), cauldronTop, built.cauldronBody)
check("Görüş: doğma noktasından kazan görünüyor", okSee, blocker)
local spec = MapLayout.CINEMATIC_CAMERA
local camera = Vector3.new(spec.position[1], spec.position[2], spec.position[3])
local resultSpot = cauldronTop + Vector3.new(0, 8, 0) -- the reveal plinth above the cauldron
local okResult, b1 = clearLine(camera, resultSpot, built.cauldronBody)
check("Görüş: sinematik kameradan kazan üstündeki sonuç", okResult, b1)
local okBoard, b2 = clearLine(camera, built.billboardScreen.Position, built.billboardScreen)
check("Görüş: sinematik kameradan billboard", okBoard, b2)
local okSpawnBoard, b3 =
	clearLine(spawnPoint + Vector3.new(0, 2, 0), built.billboardScreen.Position, built.billboardScreen)
check("Görüş: doğma noktasından billboard (kış ağacı dahil)", okSpawnBoard, b3)
do
	local treeParts, winterParts = 0, 0
	for _, d in winterTree.model:GetDescendants() do
		if d:IsA("BasePart") then
			treeParts += 1
		end
	end
	for _, d in winterFolder:GetDescendants() do
		if
			d:IsA("BasePart")
			and not d:IsDescendantOf(winterTree.model)
			and not d:IsDescendantOf(karDede)
			and not d:IsDescendantOf(snowPiles)
			and not d:IsDescendantOf(winterSecrets)
			and not d:IsDescendantOf(reindeer)
			and not d:IsDescendantOf(sleighStop)
			and not d:IsDescendantOf(sleigh)
		then
			winterParts += 1
		end
	end
	local pileParts, piles = 0, 0
	for _, d in snowPiles:GetDescendants() do
		if d:IsA("BasePart") then
			pileParts += 1
		elseif d:IsA("Model") then
			piles += 1
		end
	end
	check(
		"Kış: kar yığınları (" .. #WinterLook.snowPiles() .. " adet) ≤ 30 parça",
		piles == #WinterLook.snowPiles() and pileParts <= 30,
		piles .. " yığın, " .. pileParts .. " parça"
	)
	-- Every pile sits on its zone floor (not floating, not sunk in).
	local floating = {}
	for _, model in snowPiles:GetChildren() do
		local mound = (model :: Model).PrimaryPart :: BasePart
		local bottom = mound.Position.Y - mound.Size.Y / 2
		if math.abs(bottom - floorY) > 1 then
			table.insert(floating, model:GetAttribute("PileId") .. string.format(" (%.1f)", bottom - floorY))
		end
	end
	check("Kış: kar yığınları zeminde", #floating == 0, table.concat(floating, ", "))
	-- Hidden Carrots and Coal sit on the zone floor, small (G18j).
	local secretProblems, secretCount, secretParts = {}, 0, 0
	for _, model in winterSecrets:GetChildren() do
		secretCount += 1
		local cf, size = (model :: Model):GetBoundingBox()
		local bottom = cf.Position.Y - size.Y / 2
		if math.abs(bottom - floorY) > 0.6 or math.max(size.X, size.Y, size.Z) > 2.5 then
			table.insert(
				secretProblems,
				model:GetAttribute("SecretId") .. string.format(" (%.1f, %.1f)", bottom - floorY, size.Y)
			)
		end
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				secretParts += 1
			end
		end
	end
	check(
		"Kış: gizli Havuç/Kömür zeminde ve küçük (" .. #WinterLook.winterSecrets() .. " adet)",
		secretCount == #WinterLook.winterSecrets() and #secretProblems == 0 and secretParts <= 50,
		secretCount .. " nokta, " .. secretParts .. " parça " .. table.concat(secretProblems, ", ")
	)
	check(
		"Kış: ağaç parça bütçesi ≤ " .. CommunityTree.MAX_PARTS,
		treeParts <= CommunityTree.MAX_PARTS,
		treeParts .. " parça"
	)
	check("Kış: kar dekoru parça bütçesi ≤ 45", winterParts <= 45, winterParts .. " parça")
	local karParts = 0
	for _, d in karDede:GetDescendants() do
		if d:IsA("BasePart") then
			karParts += 1
		end
	end
	check("Kış: Kar Dede parça bütçesi ≤ 20", karParts <= 20, karParts .. " parça")
	-- (G18k) Reindeer: at most 25 parts each, standing on the ground; the sleigh at most 30.
	local deerProblems, deerCount = {}, 0
	for _, m in reindeer:GetChildren() do
		deerCount += 1
		local parts, lowest = 0, math.huge
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				lowest = math.min(lowest, d.Position.Y - d.Size.Y / 2)
			end
		end
		local body = (m :: Model).PrimaryPart :: BasePart
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { winterFolder }
		local hit = workspace:Raycast(body.Position + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), params)
		local ground = if hit then hit.Position.Y else -999
		if parts > 25 or math.abs(lowest - ground) > 0.6 then
			table.insert(
				deerProblems,
				string.format("%s: %d parça, %.1f", tostring(m:GetAttribute("Reindeer")), parts, lowest - ground)
			)
		end
	end
	check(
		"Kış: 3 geyik yerde, geyik başına ≤ 25 parça",
		deerCount == #Sleigh.REINDEER and #deerProblems == 0,
		deerCount .. " geyik " .. table.concat(deerProblems, ", ")
	)
	local sleighParts, seats = 0, 0
	for _, d in sleigh:GetDescendants() do
		if d:IsA("BasePart") then
			sleighParts += 1
		end
		if d:IsA("Seat") then
			seats += 1
		end
	end
	check(
		"Kış: kızak ≤ 30 parça, " .. Sleigh.SEATS .. " koltuk",
		sleighParts <= 30 and seats == Sleigh.SEATS,
		sleighParts .. " parça, " .. seats .. " koltuk"
	)
end
-- Every winter Beam ends where it belongs: light strings on an awning edge, the tree's lights
-- and garland around the tree (an attachment placed before its parent lands far away).
do
	local stripes = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "ShopAwning" or d.Name == "Awning") then
			table.insert(stripes, d)
		end
	end
	local tx, tz, tr = CommunityTree.footprint()
	local treeBase = winterTree.model:GetPivot().Position.Y - CommunityTree.TRUNK_HEIGHT / 2
	local wrong = {}
	for _, beam in winterFolder:GetDescendants() do
		if beam:IsA("Beam") and beam.Attachment0 and beam.Attachment1 then
			for _, att in { beam.Attachment0, beam.Attachment1 } do
				local p = att.WorldPosition
				local ok
				if beam:IsDescendantOf(winterTree.model) then
					local flat = Vector2.new(p.X - tx, p.Z - tz).Magnitude
					ok = flat <= tr + 1 and p.Y >= treeBase and p.Y <= treeBase + CommunityTree.HEIGHT
				else
					ok = false
					for _, s in stripes do
						if (s.Position - p).Magnitude <= math.max(s.Size.X, s.Size.Z) + 1 then
							ok = true
							break
						end
					end
				end
				if not ok then
					table.insert(wrong, string.format("%s (%.0f, %.0f, %.0f)", beam.Parent.Name, p.X, p.Y, p.Z))
				end
			end
		end
	end
	check(
		"Kış: ışık zinciri ve ağaç ışıkları yerinde",
		#wrong == 0,
		table.concat(wrong, ", ", 1, math.min(#wrong, 6))
	)
end

------------------------------------------------------------------ 3) falling / stuck
local fallFails, stuckFails = {}, {}
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
for _, t in targets do
	if t.ground then
		local hit = workspace:Raycast(Vector3.new(t.pos.X, floorY + 2, t.pos.Z), Vector3.new(0, -12, 0))
		if not hit then
			table.insert(fallFails, t.name)
		end
		local parts =
			workspace:GetPartBoundsInBox(CFrame.new(t.pos.X, floorY + 2.6, t.pos.Z), Vector3.new(2, 4.8, 2), overlap)
		for _, p in parts do
			if p.CanCollide and p.Transparency < 1 then
				table.insert(stuckFails, t.name .. " ⟂ " .. p.Name)
				break
			end
		end
	end
end
check(
	"Düşme: her malzeme ve saklanma noktasının altında 10 stud içinde zemin var",
	#fallFails == 0,
	table.concat(fallFails, ", ")
)
check("Sıkışma: hiçbir nokta bir objenin içinde değil", #stuckFails == 0, table.concat(stuckFails, ", "))

------------------------------------------------------------------ Winter Mix teaser
-- Never on the map together with the winter content: built, checked and removed before the audit.
do
	WinterTeaserService.setPhase(root, "teaser")
	local teaser = root:FindFirstChild("WinterTeaser")
	local frozen = teaser and teaser:FindFirstChild("Frozen")
	local ice = frozen and frozen:FindFirstChild("Ice")
	local parts, models = 0, 0
	if teaser then
		for _, d in teaser:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			elseif d:IsA("Model") and d.Parent == frozen then
				models += 1
			end
		end
	end
	check(
		"Kış teaser: buz kubbe, "
			.. #WinterTeaser.MODELS
			.. " donmuş model, ≤ "
			.. WinterTeaser.MAX_PARTS
			.. " parça",
		ice ~= nil and parts <= WinterTeaser.MAX_PARTS and models >= 1,
		parts .. " parça, " .. models .. " model"
	)
	-- From 12 directions at walking height, a ray towards the centre hits the ice: nobody walks in.
	local leaks = {}
	if ice then
		local cx, cz = WinterTeaser.POSITION[1], WinterTeaser.POSITION[2]
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { ice }
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			local from = Vector3.new(cx + math.cos(a) * 12, ice.Position.Y + 3, cz + math.sin(a) * 12)
			local to = Vector3.new(cx, ice.Position.Y + 3, cz)
			if not workspace:Raycast(from, to - from, params) then
				table.insert(leaks, tostring(i * 30) .. "°")
			end
		end
	end
	check("Kış teaser: kubbeye yürüyerek girilemiyor", ice ~= nil and #leaks == 0, table.concat(leaks, ", "))
	WinterTeaserService.setPhase(root, "open")
	task.wait(WinterTeaser.MELT_SECONDS + 0.5)
	local opened = root:FindFirstChild("WinterTeaser")
	check(
		"Kış teaser: başlayınca buz eriyor, tabela kalıyor",
		opened ~= nil and opened:FindFirstChild("Frozen") == nil and opened:FindFirstChild("Sign") ~= nil
	)
	WinterTeaserService.setPhase(root, "gone")
	check("Kış teaser: etkinlik bitince alan kaldırılıyor", root:FindFirstChild("WinterTeaser") == nil)
end

------------------------------------------------------------------ 4) audit
local partCount, neon, brightLights, brightParticles = 0, 0, {}, {}
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") then
		partCount += 1
		if d.Material == Enum.Material.Neon then
			neon += 1
		end
	elseif (d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight")) and d.Brightness > MAX_LIGHT then
		table.insert(brightLights, d:GetFullName() .. "=" .. d.Brightness)
	elseif (d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail")) and d.LightEmission > MAX_EMISSION then
		table.insert(brightParticles, d:GetFullName() .. "=" .. d.LightEmission)
	end
end
check(
	"Denetim: toplam parça < " .. MAX_PARTS,
	partCount < MAX_PARTS,
	partCount .. " parça (malzeme modelleri hariç; onlar oyunda World ile gelir)"
)
check("Denetim: ışıklar Brightness ≤ 2", #brightLights == 0, table.concat(brightLights, ", "))
check("Denetim: parçacık LightEmission ≤ 0.5", #brightParticles == 0, table.concat(brightParticles, ", "))
check("Denetim: Neon parça sayısı (sadece küçük vurgular)", neon <= 20, neon .. " Neon parça")
local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
check(
	"Denetim: Bloom G8 sınırında (Intensity ≤ 0.3, Threshold ≥ 2)",
	-- Small tolerance: the properties are float32 (0.3 reads back as 0.30000001).
	bloom ~= nil and bloom.Intensity <= 0.3 + 1e-4 and bloom.Threshold >= 2 - 1e-4,
	if bloom
		then string.format("Intensity %.2f Threshold %.2f Size %d", bloom.Intensity, bloom.Threshold, bloom.Size)
		else "Bloom yok"
)
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
check(
	"Denetim: Atmosphere okunabilir (Density ≤ 0.4)",
	atmosphere ~= nil and atmosphere.Density <= 0.4,
	if atmosphere
		then string.format("Density %.2f Haze %.2f", atmosphere.Density, atmosphere.Haze)
		else "Atmosphere yok"
)
check(
	"Denetim: Lighting.Brightness ≤ 2.5, ExposureCompensation ≤ 0",
	Lighting.Brightness <= 2.5 and Lighting.ExposureCompensation <= 0,
	string.format("Brightness %.2f Exposure %.2f", Lighting.Brightness, Lighting.ExposureCompensation)
)

------------------------------------------------------------------ 5) island border
-- A bot walking (and jumping) straight out towards the edge must be stopped before falling.
local gaps, lowSpots = {}, {}
for deg = 0, 359, 5 do
	local a = math.rad(deg)
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	local from = dir * (MapLayout.FENCE_RADIUS - 8) + Vector3.new(0, floorY + 1.5, 0)
	local hit = workspace:Raycast(from, dir * (MapLayout.ISLAND_RADIUS - MapLayout.FENCE_RADIUS + 14))
	if not hit or not hit.Instance.CanCollide then
		table.insert(gaps, deg .. "°")
	end
	-- Jump height: is there still a wall at the top of a jump?
	local high = workspace:Raycast(
		from + Vector3.new(0, JUMP_HEIGHT, 0),
		dir * (MapLayout.ISLAND_RADIUS - MapLayout.FENCE_RADIUS + 14)
	)
	if not high or not high.Instance.CanCollide then
		table.insert(lowSpots, deg .. "°")
	end
end
check(
	"Ada sınırı: kenara yürüyen bot çite takılıyor (72 yön)",
	#gaps == 0,
	if #gaps > 0 then "boşluk: " .. table.concat(gaps, ", ") else ""
)
check(
	"Ada sınırı: zıplayarak çit aşılamıyor",
	#lowSpots == 0,
	if #lowSpots > 0 then #lowSpots .. "/72 yönde zıplama yüksekliğinde engel yok" else ""
)
------------------------------------------------------------------ 6) equipped pet (G14)
-- Pets are drawn and moved by each client (Client.Pets) with Shared.PetMotion; the server only
-- sets the player's PetId attribute. Physics and clients do not run here, so a test character
-- is moved along a scripted walk (walk, turn, stand, jump, teleport, stairs) on the real map,
-- with real floor raycasts, and the pet's frame-to-frame jump is measured.
do
	local Players = game:GetService("Players")
	local EquipVisuals = require(ServerScriptService.Server.EquipVisuals)
	local Catalog = require(ReplicatedStorage.Shared.Catalog)
	local Models = require(ReplicatedStorage.Shared.Models)
	local PetMotion = require(ReplicatedStorage.Shared.PetMotion)
	local PetVisual = require(ReplicatedStorage.Shared.PetVisual)
	local petId = "PlushShark"

	-- The server side: only the attribute.
	local fake = { UserId = 0, Character = nil, attrs = {} }
	function fake:SetAttribute(k, v)
		self.attrs[k] = v
	end
	function fake:GetAttribute(k)
		return self.attrs[k]
	end
	local okAttr, errAttr = pcall(function()
		EquipVisuals.applySlot(fake :: any, "Follower", petId)
	end)
	check(
		"Pet: sunucu sadece PetId niteliğini yazıyor",
		okAttr and fake.attrs.PetId == petId,
		if okAttr then "PetId=" .. tostring(fake.attrs.PetId) else tostring(errAttr)
	)

	-- The client model: size.
	local info = Catalog.Results[petId]
	local size = PetVisual.sizeFor(info.rarity, info.visual.scale)
	local model = Models.spawnAt(petId, CFrame.new(spawnPoint), size, workspace)
	local largest = 0
	if model then
		local _, box = model:GetBoundingBox()
		largest = math.max(box.X, box.Y, box.Z)
	end
	check("Pet: modeli ≥ 3 stud", largest >= 3, string.format("en büyük kenar %.1f", largest))

	-- The motion, on the map.
	for _, rig in { Enum.HumanoidRigType.R15, Enum.HumanoidRigType.R6 } do
		local label = "Pet hareketi (" .. rig.Name .. "): kare arası sıçrama < 0,6 stud, zemine gömülmüyor"
		local ok, good, detail = pcall(function()
			local dummy = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), rig)
			dummy.Name = "PetDummy"
			dummy.Parent = workspace
			local rootPart = dummy:FindFirstChild("HumanoidRootPart") :: BasePart
			local ray = RaycastParams.new()
			ray.FilterType = Enum.RaycastFilterType.Exclude
			ray.FilterDescendantsInstances = { dummy, model }
			local fps = 60
			local dt = 1 / fps
			local state = nil
			local maxJump, teleports, lowest, maxDist = 0, 0, math.huge, 0
			local o = PetVisual.OFFSET
			for i, sample in PetMotion.sampleWalk(fps) do
				local facing = if sample.vx ~= 0 or sample.vz ~= 0 then PetMotion.yawOf(sample.vx, sample.vz) else nil
				local current = rootPart.CFrame
				local yaw = facing or select(2, current:ToOrientation())
				local cf = CFrame.new(spawnPoint + Vector3.new(sample.x, sample.y - 3, sample.z))
					* CFrame.Angles(0, yaw, 0)
				dummy:PivotTo(cf)
				local spot = (rootPart.CFrame * CFrame.new(o[1], o[2], o[3])).Position
				local hit =
					workspace:Raycast(Vector3.new(spot.X, rootPart.Position.Y + 2, spot.Z), Vector3.new(0, -30, 0), ray)
				local groundY = if hit then hit.Position.Y else nil
				local look = rootPart.CFrame.LookVector
				local target = {
					x = spot.X,
					y = spot.Y - size / 2,
					z = spot.Z,
					ownerX = rootPart.Position.X,
					ownerZ = rootPart.Position.Z,
					speed = math.sqrt(sample.vx ^ 2 + sample.vz ^ 2),
					moveYaw = PetMotion.yawOf(look.X, look.Z),
				}
				local before = state
				state = if before
					then PetMotion.step(before, target, groundY, dt, i * dt)
					else PetMotion.new(target, groundY, 0)
				if before then
					if state.teleported then
						teleports += 1
					else
						maxJump = math.max(maxJump, PetMotion.moved(before, state))
					end
				end
				if groundY then
					lowest = math.min(lowest, state.renderY - groundY)
				end
				maxDist = math.max(
					maxDist,
					math.sqrt((state.x - rootPart.Position.X) ^ 2 + (state.z - rootPart.Position.Z) ^ 2)
				)
			end
			dummy:Destroy()
			local text = string.format(
				"en büyük sıçrama %.2f, ışınlanma %d, zeminden en az %.2f, sahibe en fazla %.1f stud",
				maxJump,
				teleports,
				lowest,
				maxDist
			)
			return maxJump < 0.6 and lowest >= -1 and teleports >= 1, text
		end)
		if not ok then
			check(label, false, "hata: " .. tostring(good))
		else
			check(label, good == true, tostring(detail))
		end
	end
	if model then
		model:Destroy()
	end
end

------------------------------------------------------------------ 7) billboard pages (G12f)
-- The real client view (Client.BillboardView) draws on the built screen from a sample feed:
-- its SurfaceGui must hold readable (non-empty) texts, and after one page time it turns a page.
do
	local HttpService = game:GetService("HttpService")
	local DiscoveryFeed = require(ReplicatedStorage.Shared.DiscoveryFeed)
	local BillboardPages = require(ReplicatedStorage.Shared.BillboardPages)
	local ok, err = pcall(function()
		local screen = built.billboardScreen
		local feed = DiscoveryFeed.new()
		DiscoveryFeed.add(feed, "discovery", 1, "Ayşe", "PlushShark", "Rare")
		DiscoveryFeed.addMix(feed, "Ayşe", "Kitten", "Rocket", "PlushShark", true, "x")
		DiscoveryFeed.addMix(feed, "Ali", "Kitten", "Kitten", "Gloop", false, nil)
		screen:SetAttribute("Feed", HttpService:JSONEncode(DiscoveryFeed.snapshot(feed, 30)))
		local view = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.BillboardView)
		local gui = view.start(screen, screen)
		local function visibleTexts(): (number, string?)
			local n, page = 0, nil
			for _, f in gui:GetDescendants() do
				if f:IsA("Frame") and string.match(f.Name, "^Page_") and f.Visible and f.Position.X.Scale > -0.5 then
					page = f.Name
				end
			end
			for _, d in gui:GetDescendants() do
				if d:IsA("TextLabel") and d.Text ~= "" and d:FindFirstAncestor(page or "") then
					n += 1
				end
			end
			return n, page
		end
		task.wait(1)
		local n1, page1 = visibleTexts()
		task.wait(BillboardPages.secondsFor("discovery") + 1)
		local n2, page2 = visibleTexts()
		gui:Destroy()
		local good = n1 >= 2 and n2 >= 2 and page1 ~= page2
		check(
			"Billboard: sayfalar dönüyor, yazılar boş değil",
			good,
			string.format("%s: %d yazı → %s: %d yazı", tostring(page1), n1, tostring(page2), n2)
		)
	end)
	if not ok then
		check("Billboard: sayfalar dönüyor, yazılar boş değil", false, "hata: " .. tostring(err))
	end
end

------------------------------------------------------------------ 8) zone lock fences (G16)
-- The real client view (Client.ZoneGatesView) builds the fences of a brand-new player (only the
-- Toy Market open). Nobody may get into a locked zone: at 72 directions a bot walking or jumping
-- in hits a solid wall; no ground near the wall outside is high enough to jump over it; the gate
-- sign is readable and seen from the plaza; the fences go away once the zones are open.
do
	local ZoneGates = require(ReplicatedStorage.Shared.ZoneGates)
	local Progression = require(ReplicatedStorage.Shared.Progression)
	local ok, err = pcall(function()
		local view = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.ZoneGatesView)
		view.setState({ ToyMarket = true }, 1)
		local folder = workspace:FindFirstChild("ClientZoneGates")
		local holes, climbs, parts, signs = {}, {}, 0, {}
		local onlyFences = RaycastParams.new()
		onlyFences.FilterType = Enum.RaycastFilterType.Include
		onlyFences.FilterDescendantsInstances = { folder }
		local noFences = RaycastParams.new()
		noFences.FilterType = Enum.RaycastFilterType.Exclude
		noFences.FilterDescendantsInstances = { folder }
		for index, zone in MapLayout.Zones do
			if (Progression.ZONE_UNLOCKS[zone.id] or 0) > 0 then
				local zf = folder and folder:FindFirstChild(zone.id)
				if not zf then
					table.insert(holes, zone.id .. ": çit yok")
					continue
				end
				for _, d in zf:GetDescendants() do
					if d:IsA("BasePart") then
						parts += 1
					end
				end
				local cx, cz = MapLayout.getZoneCenter(index)
				local center = Vector3.new(cx, 0, cz)
				local highest = -math.huge
				for deg = 0, 359, 5 do
					local a = math.rad(deg)
					local dir = Vector3.new(math.cos(a), 0, math.sin(a))
					local outside = center + dir * (ZoneGates.RADIUS + 5)
					local groundHit =
						workspace:Raycast(outside + Vector3.new(0, 80, 0), Vector3.new(0, -160, 0), noFences)
					local ground = if groundHit then groundHit.Position.Y else 0
					-- Walking in (waist), at the top of a jump (head) and between.
					for _, h in { 1.5, JUMP_HEIGHT, JUMP_HEIGHT + 5 } do
						local from = outside + Vector3.new(0, ground + h, 0)
						local hit = workspace:Raycast(from, -dir * 10, onlyFences)
						if not hit or not hit.Instance.CanCollide then
							table.insert(holes, string.format("%s %d° h%.1f", zone.id, deg, h))
						end
					end
					-- Highest ground in the band just outside the wall (a step to jump from).
					for _, extra in { 1, 3, ZoneGates.CLIMB_CLEARANCE } do
						local p = center + dir * (ZoneGates.RADIUS + extra)
						local g = workspace:Raycast(p + Vector3.new(0, 80, 0), Vector3.new(0, -160, 0), noFences)
						if g then
							highest = math.max(highest, g.Position.Y)
						end
					end
				end
				-- Wall top versus the highest step outside: a jump (feet) plus a character (5).
				local wallTop = -math.huge
				for _, w in zf:GetChildren() do
					if w.Name == "Wall" then
						wallTop = math.max(wallTop, w.Position.Y + w.Size.Y / 2)
					end
				end
				if highest + JUMP_HEIGHT + 5 >= wallTop then
					table.insert(climbs, string.format("%s: zemin %.1f, duvar üstü %.1f", zone.id, highest, wallTop))
				end
				local sign = zf:FindFirstChild("Sign")
				local texts = 0
				if sign then
					-- Letter height: the label's room and its text size cap, in studs (TextScaled).
					local minLetter = ZoneGates.SIGN_MIN_LETTER * ZoneGates.SIGN_PIXELS_PER_STUD
					for _, d in sign:GetDescendants() do
						if d:IsA("TextLabel") and d.Text ~= "" then
							texts += 1
							local cap = d:FindFirstChildOfClass("UITextSizeConstraint")
							local room = d.Size.Y.Scale * ZoneGates.SIGN_SIZE[2] * ZoneGates.SIGN_PIXELS_PER_STUD
							if (cap and cap.MaxTextSize < minLetter) or room < minLetter then
								table.insert(
									signs,
									string.format(
										"%s: harf en fazla %.1f stud",
										zone.id,
										math.min(cap and cap.MaxTextSize or 999, room) / ZoneGates.SIGN_PIXELS_PER_STUD
									)
								)
							end
						end
					end
					-- Seen from the plaza edge on the path (nothing of the map in between).
					local gx, gz, fx, fz = ZoneGates.gate(index)
					local eye = Vector3.new(gx + fx * 25, floorY + 5, gz + fz * 25)
					local look = workspace:Raycast(eye, sign.Position - eye, noFences)
					if look and (look.Position - sign.Position).Magnitude > 3 then
						table.insert(signs, zone.id .. ": görüşü kapatan " .. look.Instance:GetFullName())
					end
				end
				if texts < 2 then
					table.insert(signs, zone.id .. ": tabela yazısı yok")
				end
			end
		end
		check(
			"Kilit çitleri: 72 yönde yürüyerek ve zıplayarak geçilemiyor",
			#holes == 0,
			if #holes > 0 then #holes .. " açık: " .. table.concat(holes, ", ", 1, math.min(#holes, 8)) else ""
		)
		check(
			"Kilit çitleri: dışarıdaki zeminden duvarın üstüne zıplanamıyor",
			#climbs == 0,
			table.concat(climbs, ", ")
		)
		check("Kilit çitleri: tabela okunuyor ve meydandan görünüyor", #signs == 0, table.concat(signs, ", "))
		check("Kilit çitleri: parça bütçesi (3 bölge ≤ 120)", parts <= 120, parts .. " parça")
		view.setState({ ToyMarket = true, SlimeLab = true, Ocean = true, Volcano = true }, 30)
		local left = folder and #folder:GetChildren() or 0
		check("Kilit çitleri: bölge açılınca çit kalkıyor", left == 0, left .. " bölge çiti kaldı")
		if folder then
			folder:Destroy()
		end
	end)
	if not ok then
		check("Kilit çitleri", false, "hata: " .. tostring(err))
	end
end

root:Destroy()
local failed = 0
for _, c in checks do
	if not c.ok then
		failed += 1
	end
end
return { checks = checks, failed = failed }
