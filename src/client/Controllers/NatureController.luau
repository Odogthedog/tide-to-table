-- Makes the world feel alive on each player's screen:
--   * plants, palms and kelp sway in the wind (only near the camera)
--   * footprints in the sand behind every player
--   * schools of small fish swimming in the shallows, and fish jumping

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.IslandLayout)
local Sounds = require(Shared.Sounds)

local NatureController = {}

local player = Players.LocalPlayer

---------------------------------------------------------------------------
-- Swaying plants
---------------------------------------------------------------------------

local SWAY_RANGE = 110
local CELL = 64

type Swayer = {
	model: Model,
	pivot: Vector3,
	amp: number,
	speed: number,
	phase: number,
	parts: { BasePart }?,
	origin: { CFrame }?,
	bend: { number }?,
	isKelp: boolean,
}

local swayers: { [Model]: Swayer } = {}
local grid: { [Vector2]: { Swayer } } = {}

local function cellOf(p: Vector3): Vector2
	return Vector2.new(math.floor(p.X / CELL), math.floor(p.Z / CELL))
end

local function addSwayer(model: Instance)
	if not model:IsA("Model") or swayers[model] then
		return
	end
	local pivot = model.WorldPivot.Position
	local s: Swayer = {
		model = model,
		pivot = pivot,
		amp = math.rad((model:GetAttribute("SwayAmp") :: number?) or 3),
		speed = (model:GetAttribute("SwaySpeed") :: number?) or 0.6,
		phase = (pivot.X * 0.13 + pivot.Z * 0.071) % (math.pi * 2),
		parts = nil,
		origin = nil,
		bend = nil,
		isKelp = pivot.Y < -1,
	}
	swayers[model] = s
	local key = cellOf(pivot)
	grid[key] = grid[key] or {}
	table.insert(grid[key], s)
end

local function removeSwayer(model: Instance)
	local s = swayers[model :: Model]
	if not s then
		return
	end
	swayers[model :: Model] = nil
	local list = grid[cellOf(s.pivot)]
	if list then
		local i = table.find(list, s)
		if i then
			table.remove(list, i)
		end
	end
end

-- Remembers each part's rest pose and how much it bends (0 at the base, 1 at the top).
local function cache(s: Swayer)
	local height = s.model:GetAttribute("SwayHeight") or 4
	local parts, origin, bend = {}, {}, {}
	for _, d in s.model:GetDescendants() do
		if d:IsA("BasePart") then
			-- nested swaying models (sea fans) move on their own
			local owner = d:FindFirstAncestorWhichIsA("Model")
			if owner == s.model then
				table.insert(parts, d)
				table.insert(origin, d.CFrame)
				local fixed = d:GetAttribute("SwayK") :: number?
				local k = math.clamp((d.Position.Y - s.pivot.Y) / height, 0, 1)
				-- mesh trees: each piece moves as one, by its own stiffness
				table.insert(bend, fixed or (k * k * 0.6 + k * 0.4))
			end
		end
	end
	s.parts, s.origin, s.bend = parts, origin, bend
end

local moveParts: { BasePart } = {}
local moveCFrames: { CFrame } = {}

local function updateSway(now: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local focus = camera.CFrame.Position
	local wind = workspace.GlobalWind
	local windDir = Vector3.new(wind.X, 0, wind.Z)
	windDir = windDir.Magnitude > 0.01 and windDir.Unit or Vector3.new(1, 0, 0)
	local axisWind = Vector3.new(-windDir.Z, 0, windDir.X) -- tips lean downwind
	local axisSide = windDir
	local gust = 0.75 + 0.35 * math.noise(now * 0.15, 3.3)

	table.clear(moveParts)
	table.clear(moveCFrames)
	local c = cellOf(focus)
	local reach = math.ceil(SWAY_RANGE / CELL)
	for gx = c.X - reach, c.X + reach do
		for gz = c.Y - reach, c.Y + reach do
			local list = grid[Vector2.new(gx, gz)]
			if list then
				for _, s in list do
					local offset = s.pivot - focus
					if offset.Magnitude < SWAY_RANGE and s.model.Parent then
						if not s.parts or (s.parts[1] and not s.parts[1].Parent) then
							cache(s)
						end
						local t = now * s.speed * math.pi * 2
						local a1, a2
						if s.isKelp then
							-- slow back-and-forth surge of the swell
							a1 = s.amp * math.sin(t * 0.5 + s.phase)
							a2 = s.amp * 0.4 * math.sin(t * 0.37 + s.phase * 1.7)
						else
							a1 = s.amp * gust * (0.3 + 0.5 * math.sin(t + s.phase) + 0.2 * math.sin(t * 2.3 + s.phase))
							a2 = s.amp * 0.35 * math.sin(t * 1.3 + s.phase * 2.1)
						end
						local p = s.pivot
						local toPivot = CFrame.new(p)
						local fromPivot = CFrame.new(-p)
						local parts, origin, bend = s.parts :: { BasePart }, s.origin :: { CFrame }, s.bend :: { number }
						for i, part in parts do
							local k = bend[i]
							if k > 0.001 then
								local rot = CFrame.fromAxisAngle(axisWind, a1 * k) * CFrame.fromAxisAngle(axisSide, a2 * k)
								table.insert(moveParts, part)
								table.insert(moveCFrames, toPivot * rot * fromPivot * origin[i])
							end
						end
					end
				end
			end
		end
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------------------
-- Footprints
---------------------------------------------------------------------------

local MAX_PRINTS = 90
local prints: { BasePart } = {}
local printFolder: Folder
local walkers: { [Model]: { last: Vector3?, side: number } } = {}

local function placePrint(position: Vector3, normal: Vector3, forward: Vector3)
	local part = Instance.new("Part")
	part.Name = "Footprint"
	part.Shape = Enum.PartType.Ball
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Sand
	part.Color = Color3.fromRGB(176, 156, 118)
	part.Transparency = 0.3
	part.Size = Vector3.new(0.75, 0.08, 1.3)
	local right = forward:Cross(normal)
	if right.Magnitude < 0.01 then
		return
	end
	local look = normal:Cross(right.Unit).Unit
	part.CFrame = CFrame.fromMatrix(position + normal * 0.01, right.Unit, normal, -look)
	part.Parent = printFolder
	table.insert(prints, part)
	if #prints > MAX_PRINTS then
		local old = table.remove(prints, 1)
		if old then
			old:Destroy()
		end
	end
	task.delay(14, function()
		if part.Parent then
			local tween = TweenService:Create(part, TweenInfo.new(5), { Transparency = 1 })
			tween:Play()
			tween.Completed:Wait()
			local i = table.find(prints, part)
			if i then
				table.remove(prints, i)
			end
			part:Destroy()
		end
	end)
end

local footParams = RaycastParams.new()
footParams.FilterType = Enum.RaycastFilterType.Include

local function updateFootprints()
	footParams.FilterDescendantsInstances = { workspace.Terrain }
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character and humanoid and root then
			local state = walkers[character]
			if not state then
				state = { last = nil, side = 1 }
				walkers[character] = state
				character.Destroying:Once(function()
					walkers[character] = nil
				end)
			end
			local flat = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
			if humanoid.FloorMaterial == Enum.Material.Sand and flat.Magnitude > 2 then
				local pos = root.Position
				local stride = flat.Magnitude > 20 and 3.4 or 2.3
				if not state.last or (pos - state.last).Magnitude > stride then
					state.last = pos
					state.side = -state.side
					local forward = flat.Unit
					local sideways = Vector3.new(-forward.Z, 0, forward.X)
					local from = pos + sideways * (0.5 * state.side)
					local hit = workspace:Raycast(from, Vector3.new(0, -8, 0), footParams)
					if hit and hit.Material == Enum.Material.Sand then
						placePrint(hit.Position, hit.Normal, forward)
					end
				end
			else
				state.last = nil
			end
		end
	end
end

---------------------------------------------------------------------------
-- Fish in the water
---------------------------------------------------------------------------

local MAX_SCHOOLS = 6
local SCHOOL_COLORS = {
	{ Color3.fromRGB(200, 210, 220), Color3.fromRGB(150, 165, 180) }, -- silversides
	{ Color3.fromRGB(240, 210, 70), Color3.fromRGB(60, 60, 70) }, -- sergeant majors
	{ Color3.fromRGB(60, 120, 220), Color3.fromRGB(240, 220, 80) }, -- blue tangs
	{ Color3.fromRGB(230, 120, 70), Color3.fromRGB(250, 250, 250) }, -- small snappers
}

type School = {
	centre: Vector3,
	heading: number,
	turn: number,
	speed: number,
	depth: number,
	fish: { BasePart },
	offsets: { Vector3 },
	seeds: { number },
}

local schools: { School } = {}
local rng = Random.new()

local function seaDepth(x: number, z: number): number
	local h = Layout.height(x, z)
	if Layout.waterLevel(x, z, h) ~= 0 then
		return 0
	end
	return -h
end

local function spawnSchool(near: Vector3)
	for _ = 1, 8 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(25, 80)
		local x, z = near.X + math.cos(a) * r, near.Z + math.sin(a) * r
		local depth = seaDepth(x, z)
		if depth > 3 then
			local colors = SCHOOL_COLORS[rng:NextInteger(1, #SCHOOL_COLORS)]
			local size = rng:NextNumber(0.6, 1.1)
			local school: School = {
				centre = Vector3.new(x, 0, z),
				heading = rng:NextNumber(0, math.pi * 2),
				turn = 0,
				speed = rng:NextNumber(3, 6),
				depth = math.min(depth - 1, rng:NextNumber(1.5, 5)),
				fish = {},
				offsets = {},
				seeds = {},
			}
			for i = 1, rng:NextInteger(6, 12) do
				local f = Instance.new("Part")
				f.Name = "SchoolFish"
				f.Shape = Enum.PartType.Ball
				f.Anchored = true
				f.CanCollide = false
				f.CanQuery = false
				f.CanTouch = false
				f.CastShadow = false
				f.Material = Enum.Material.SmoothPlastic
				f.Reflectance = 0.2
				f.Color = (i % 3 == 0) and colors[2] or colors[1]
				f.Size = Vector3.new(0.22, 0.35, 0.9) * size
				f.Parent = printFolder
				table.insert(school.fish, f)
				table.insert(school.offsets, Vector3.new(rng:NextNumber(-2.5, 2.5), rng:NextNumber(-0.8, 0.8), rng:NextNumber(-2.5, 2.5)))
				table.insert(school.seeds, rng:NextNumber(0, 100))
			end
			table.insert(schools, school)
			return
		end
	end
end

local function removeSchool(index: number)
	local school = table.remove(schools, index)
	if school then
		for _, f in school.fish do
			f:Destroy()
		end
	end
end

local fishParts: { BasePart } = {}
local fishCFrames: { CFrame } = {}

local function updateSchools(dt: number, now: number, focus: Vector3)
	table.clear(fishParts)
	table.clear(fishCFrames)
	for i = #schools, 1, -1 do
		local school = schools[i]
		if (school.centre - Vector3.new(focus.X, 0, focus.Z)).Magnitude > 140 then
			removeSchool(i)
		else
			-- wander, and turn away from shallow water
			school.turn = math.clamp(school.turn + rng:NextNumber(-1, 1) * dt * 2, -0.8, 0.8)
			local dir = Vector3.new(math.cos(school.heading), 0, math.sin(school.heading))
			local ahead = school.centre + dir * 8
			if seaDepth(ahead.X, ahead.Z) < school.depth + 1 then
				school.heading += dt * 2.5
			else
				school.heading += school.turn * dt
			end
			school.centre += dir * school.speed * dt
			local look = CFrame.lookAt(Vector3.zero, dir)
			for k, f in school.fish do
				local seed = school.seeds[k]
				local wobble = Vector3.new(math.noise(now * 0.6, seed), math.noise(now * 0.5, seed + 7) * 0.4, math.noise(now * 0.6, seed + 13)) * 1.5
				local p = school.centre + look:VectorToWorldSpace(school.offsets[k]) + wobble - Vector3.new(0, school.depth, 0)
				table.insert(fishParts, f)
				table.insert(fishCFrames, CFrame.lookAt(p, p + dir) * CFrame.Angles(0, math.sin(now * 12 + seed) * 0.25, 0))
			end
		end
	end
	if #fishParts > 0 then
		workspace:BulkMoveTo(fishParts, fishCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function splashAt(position: Vector3, amount: number)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = position
	part.Parent = printFolder
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(230, 250, 255))
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	emitter.Speed = NumberRange.new(5, 10)
	emitter.SpreadAngle = Vector2.new(30, 30)
	emitter.Acceleration = Vector3.new(0, -40, 0)
	emitter.Lifetime = NumberRange.new(0.4, 0.7)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Rate = 0
	emitter.Parent = part
	emitter:Emit(amount)
	task.delay(2, function()
		part:Destroy()
	end)
	return part
end

-- Now and then a small fish jumps out of the water near the player.
local function jumpFish(near: Vector3)
	for _ = 1, 6 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(18, 60)
		local x, z = near.X + math.cos(a) * r, near.Z + math.sin(a) * r
		if seaDepth(x, z) > 3 then
			local from = Vector3.new(x, 0, z)
			local dir = Vector3.new(math.cos(a + 1.3), 0, math.sin(a + 1.3))
			local to = from + dir * rng:NextNumber(3, 6)
			local f = Instance.new("Part")
			f.Shape = Enum.PartType.Ball
			f.Anchored = true
			f.CanCollide = false
			f.CanQuery = false
			f.CastShadow = false
			f.Reflectance = 0.3
			f.Color = Color3.fromRGB(190, 200, 210)
			f.Size = Vector3.new(0.35, 0.5, 1.3)
			f.Parent = printFolder
			local holder = splashAt(from, 10)
			Sounds.play("Splash", holder, 0.25, 1.4)
			local start = os.clock()
			local height = rng:NextNumber(1.5, 3)
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local t = math.clamp((os.clock() - start) / 0.6, 0, 1)
				local p = from:Lerp(to, t) + Vector3.new(0, math.sin(t * math.pi) * height, 0)
				f.CFrame = CFrame.lookAt(p, p + dir + Vector3.new(0, math.cos(t * math.pi) * 1.2, 0))
				if t >= 1 then
					conn:Disconnect()
					f:Destroy()
					splashAt(to, 6)
				end
			end)
			return
		end
	end
end

---------------------------------------------------------------------------

function NatureController.Start()
	printFolder = Instance.new("Folder")
	printFolder.Name = "LocalNature"
	printFolder.Parent = workspace

	for _, model in CollectionService:GetTagged("Sway") do
		addSwayer(model)
	end
	CollectionService:GetInstanceAddedSignal("Sway"):Connect(addSwayer)
	CollectionService:GetInstanceRemovedSignal("Sway"):Connect(removeSwayer)

	local nextSchoolCheck = 0
	local nextJump = os.clock() + 8
	local footTimer = 0
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		updateSway(now)

		footTimer += dt
		if footTimer > 0.05 then
			footTimer = 0
			updateFootprints()
		end

		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			if now > nextSchoolCheck then
				nextSchoolCheck = now + 1.5
				if #schools < MAX_SCHOOLS then
					spawnSchool(root.Position)
				end
			end
			if now > nextJump then
				nextJump = now + rng:NextNumber(6, 14)
				jumpFish(root.Position)
			end
			updateSchools(math.min(dt, 0.1), now, root.Position)
		end
	end)
end

return NatureController
