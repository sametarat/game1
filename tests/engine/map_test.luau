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

------------------------------------------------------------------ 6) equipped pet (G12a)
-- A test character (R15 and R6) stands on the spawn; EquipVisuals builds the pet beside it.
-- Physics does not step here, so this proves the model is made, parented, placed, visible and
-- set up to follow (unanchored, no collisions, AlignPosition to the root); the follow itself is
-- proven in Studio by the [PetEquip] follow check log.
do
	local Players = game:GetService("Players")
	local EquipVisuals = require(ServerScriptService.Server.EquipVisuals)
	local Catalog = require(ReplicatedStorage.Shared.Catalog)
	local petId = "PlushShark"
	for _, rig in { Enum.HumanoidRigType.R15, Enum.HumanoidRigType.R6 } do
		local label = "Pet: "
			.. petId
			.. " "
			.. rig.Name
			.. " test karakterinin yanında görünür, ≥3 stud, ≤5 stud uzakta ve takibe hazır"
		local ok, good, detail = pcall(function()
			local dummy = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), rig)
			dummy.Name = "PetDummy"
			dummy:PivotTo(CFrame.new(spawnPoint))
			dummy.Parent = workspace
			local fakePlayer = { Character = dummy, UserId = 0, Name = "PetDummy" }
			EquipVisuals.apply(fakePlayer :: any, petId)
			local model = dummy:FindFirstChild("EquippedVisual")
			local rootPart = dummy:FindFirstChild("HumanoidRootPart")
			local problems = {}
			if not model then
				dummy:Destroy()
				return false, "model yok"
			else
				local parts, visible, anchored, colliding = 0, 0, 0, 0
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") then
						parts += 1
						if d.Transparency < 1 then
							visible += 1
						end
						if d.Anchored then
							anchored += 1
						end
						if d.CanCollide then
							colliding += 1
						end
					end
				end
				local main = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
				local distance = if main and rootPart then (main.Position - rootPart.Position).Magnitude else math.huge
				local align = main and main:FindFirstChildOfClass("AlignPosition")
				if parts == 0 then
					table.insert(problems, "parça yok")
				end
				if visible == 0 then
					table.insert(problems, "görünür parça yok")
				end
				-- G12d: big enough to notice and close to the character.
				local _, box = model:GetBoundingBox()
				local largest = math.max(box.X, box.Y, box.Z)
				if largest < 3 then
					table.insert(problems, string.format("en büyük kenar %.1f stud (< 3)", largest))
				end
				if distance > 5 then
					table.insert(problems, string.format("karaktere %.1f stud uzak (> 5)", distance))
				end
				if anchored > 0 then
					table.insert(problems, anchored .. " parça sabit (takip edemez)")
				end
				if colliding > 0 then
					table.insert(problems, colliding .. " parça çarpışıyor (iter)")
				end
				if not align or not align.Attachment1 or align.Attachment1.Parent ~= rootPart then
					table.insert(problems, "AlignPosition köke bağlı değil")
				end
				if #problems == 0 then
					table.insert(
						problems,
						string.format(
							"%d parça, %d görünür, boyut %.1f, %.1f stud, %s",
							parts,
							visible,
							largest,
							distance,
							Catalog.Results[petId].kind
						)
					)
					dummy:Destroy()
					return true, problems[1]
				end
			end
			dummy:Destroy()
			return false, table.concat(problems, "; ")
		end)
		if not ok then
			check(label, false, "hata: " .. tostring(good))
		else
			check(label, good == true, tostring(detail))
		end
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

root:Destroy()
local failed = 0
for _, c in checks do
	if not c.ok then
		failed += 1
	end
end
return { checks = checks, failed = failed }
