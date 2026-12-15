-- Places everything that sits on the island: forests, beach palms,
-- undergrowth, pond plants, driftwood, the dock, the lighthouse and signposts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").IslandLayout)
local Assets = require(script.Parent.Assets)
local Builder = require(script.Parent.Builder)
local Flora = require(script.Parent.Flora)

local Props = {}

local M = Enum.Material
local WOOD = Color3.fromRGB(150, 110, 75)
local WOOD_DARK = Color3.fromRGB(100, 74, 52)
local WOOD_GREY = Color3.fromRGB(150, 140, 125)
local WARM = Color3.fromRGB(255, 196, 120)

local function slopeAt(x: number, z: number): number
	local dx = (Layout.height(x + 3, z) - Layout.height(x - 3, z)) / 6
	local dz = (Layout.height(x, z + 3) - Layout.height(x, z - 3)) / 6
	return math.sqrt(dx * dx + dz * dz)
end

local function ground(x: number, z: number): Vector3
	return Vector3.new(x, Layout.height(x, z), z)
end

local function clearOfStructures(x: number, z: number, margin: number): boolean
	if Layout.isOnPad(x, z, margin) then
		return false
	end
	if Layout.pathDistance(x, z) < 6 then
		return false
	end
	if Layout.isNearPond(x, z, 5) then
		return false
	end
	-- keep the dock walkway clear
	local d = Layout.Dock
	local rel = Vector3.new(x - d.start.X, 0, z - d.start.Z)
	local along = rel:Dot(d.direction)
	local across = (rel - d.direction * along).Magnitude
	if along > -20 and along < d.length + 10 and across < 14 then
		return false
	end
	return true
end

local function placeVegetation(folder: Folder, rng: Random, yieldEvery: () -> ())
	local E = Layout.Extent
	local step = 15
	for x = -E, E, step do
		for z = -E, E, step do
			local px = x + rng:NextNumber(-step * 0.45, step * 0.45)
			local pz = z + rng:NextNumber(-step * 0.45, step * 0.45)
			local inland = Layout.inland(px, pz)
			if inland > 0.02 then
				local h = Layout.height(px, pz)
				if h > 4 and h < 72 and Layout.waterLevel(px, pz, h) == nil and clearOfStructures(px, pz, 10) then
					local slope = slopeAt(px, pz)
					if slope < 0.85 then
						local forest = Layout.forest(px, pz)
						local g = Vector3.new(px, h, pz)
						local roll = rng:NextNumber()
						if inland < 0.13 and h < 14 then
							if roll < 0.35 then
								Flora.Palm(folder, g, rng)
							elseif roll < 0.5 then
								Flora.Bush(folder, g, rng, rng:NextNumber() > 0.6)
							end
						elseif forest > 0 then
							if roll < 0.06 and slope < 0.4 then
								Flora.Kapok(folder, g, rng)
							elseif roll < 0.62 then
								Flora.Broadleaf(folder, g, rng)
							elseif roll < 0.72 then
								Flora.Palm(folder, g, rng, rng:NextNumber(0.9, 1.3))
							elseif roll < 0.78 then
								Flora.Log(folder, g, rng)
							elseif roll < 0.86 and h < 40 then
								Flora.Banana(folder, g, rng)
							end
							-- undergrowth
							for _ = 1, 2 do
								local ux, uz = px + rng:NextNumber(-7, 7), pz + rng:NextNumber(-7, 7)
								if clearOfStructures(ux, uz, 6) then
									local ug = ground(ux, uz)
									local u = rng:NextNumber()
									if u < 0.4 then
										Flora.Fern(folder, ug, rng)
									elseif u < 0.65 then
										Flora.Monstera(folder, ug, rng)
									else
										Flora.Bush(folder, ug, rng, rng:NextNumber() > 0.8)
									end
								end
							end
						elseif h > 50 then
							if roll < 0.25 then
								Flora.Rocks(folder, g, rng)
							elseif roll < 0.4 then
								Flora.Bush(folder, g, rng)
							end
						else
							-- open meadow
							if roll < 0.05 then
								Flora.Broadleaf(folder, g, rng, rng:NextNumber(1.1, 1.5))
							elseif roll < 0.13 then
								Flora.Bush(folder, g, rng, rng:NextNumber() > 0.5)
							elseif roll < 0.38 then
								Flora.Flowers(folder, g, rng)
							elseif roll < 0.42 then
								Flora.Rocks(folder, g, rng)
							end
						end
					end
				end
			end
		end
		yieldEvery()
	end
end

local function placeBeaches(folder: Folder, rng: Random)
	-- A line of palms just behind the beach, except on the north cliffs.
	for deg = 0, 359, 1.6 do
		local theta = math.rad(deg)
		local r = Layout.coastRadius(theta)
		local f = rng:NextNumber(0.9, 0.97)
		local x, z = math.cos(theta) * r * f, math.sin(theta) * r * f
		if z > -160 and rng:NextNumber() < 0.55 and clearOfStructures(x, z, 6) then
			local h = Layout.height(x, z)
			if h > 1.5 then
				Flora.Palm(folder, Vector3.new(x, h, z), rng)
			end
		end
	end
	-- Dune grass along the top of the beach.
	for _ = 1, 260 do
		local theta = rng:NextNumber(0, math.pi * 2)
		local r = Layout.coastRadius(theta) * rng:NextNumber(0.9, 0.99)
		local x, z = math.cos(theta) * r, math.sin(theta) * r
		if z > -170 and clearOfStructures(x, z, 4) then
			local h = Layout.height(x, z)
			if h > 1.4 and h < 9 then
				Flora.BeachGrass(folder, Vector3.new(x, h, z), rng)
			end
		end
	end
	-- Driftwood and small rocks along the tide line.
	for _ = 1, 45 do
		local theta = rng:NextNumber(0, math.pi * 2)
		local r = Layout.coastRadius(theta) * rng:NextNumber(0.96, 1.0)
		local x, z = math.cos(theta) * r, math.sin(theta) * r
		if clearOfStructures(x, z, 4) then
			local h = Layout.height(x, z)
			if h > 0.3 then
				if rng:NextNumber() < 0.6 then
					Flora.Driftwood(folder, Vector3.new(x, h, z), rng)
				else
					Flora.Rocks(folder, Vector3.new(x, h, z), rng)
				end
			end
		end
	end
end

local function placePonds(folder: Folder, rng: Random)
	for _, pond in Layout.Ponds do
		-- reeds around the shore
		local count = math.floor(pond.radius * 0.7)
		for k = 1, count do
			local a = k / count * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
			local r = pond.radius * rng:NextNumber(0.72, 0.95)
			local x, z = pond.x + math.cos(a) * r, pond.z + math.sin(a) * r
			if rng:NextNumber() < 0.65 then
				Flora.Reeds(folder, Vector3.new(x, Layout.height(x, z), z), rng)
			end
		end
		-- lily pads on the water
		for _ = 1, math.floor(pond.radius * 0.6) do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = pond.radius * rng:NextNumber(0.1, 0.65)
			Flora.LilyPad(folder, Vector3.new(pond.x + math.cos(a) * r, pond.level, pond.z + math.sin(a) * r), rng)
		end
		-- a bench looking over the water
		local a = math.rad(200)
		local bx, bz = pond.x + math.cos(a) * (pond.radius + 8), pond.z + math.sin(a) * (pond.radius + 8)
		local by = Layout.height(bx, bz)
		local cf = CFrame.lookAt(Vector3.new(bx, by, bz), Vector3.new(pond.x, by, pond.z))
		local bench = Builder.model("Bench", folder)
		Builder.part(bench, cf * CFrame.new(0, 1.7, 0), Vector3.new(6, 0.3, 1.6), WOOD, M.WoodPlanks)
		Builder.part(bench, cf * CFrame.new(0, 2.8, 0.75) * CFrame.Angles(math.rad(-12), 0, 0), Vector3.new(6, 1.4, 0.25), WOOD, M.WoodPlanks)
		for _, sx in { -2.6, 2.6 } do
			Builder.part(bench, cf * CFrame.new(sx, 0.8, 0), Vector3.new(0.3, 2, 1.4), WOOD_DARK, M.Wood)
		end
	end
end

-- Coral heads, kelp forests, seagrass and open sand under the water.
local function placeUnderwater(parent: Instance, rng: Random, yieldEvery: () -> ())
	local folder = Instance.new("Folder")
	folder.Name = "Underwater"
	folder.Parent = parent
	local E = Layout.Extent * 0.92
	local step = 13
	for x = -E, E, step do
		for z = -E, E, step do
			local px = x + rng:NextNumber(-step * 0.45, step * 0.45)
			local pz = z + rng:NextNumber(-step * 0.45, step * 0.45)
			local h = Layout.height(px, pz)
			if h < -2 and h > -40 and Layout.waterLevel(px, pz, h) == 0 and not Layout.isClearSand(px, pz) and not Layout.nearDock(px, pz, 7) then
				local habitat = Layout.habitat(px, pz)
				local depth = -h
				local g = Vector3.new(px, h, pz)
				local roll = rng:NextNumber()
				local coolSide = pz < 60 or px < -100 -- kelp grows on the cooler, exposed north and west
				if habitat == "Flats" then
					if roll < 0.08 then
						Flora.Seagrass(folder, g, rng)
					elseif roll < 0.11 then
						Flora.Coral(folder, g, rng, 0.8)
					end
				elseif depth < 15 then
					if roll < 0.34 then
						Flora.Coral(folder, g, rng)
					elseif roll < 0.4 then
						Flora.Seagrass(folder, g, rng)
					elseif roll < 0.5 and coolSide and depth > 8 then
						Flora.Kelp(folder, g, rng, 0)
					end
				else
					if roll < 0.3 and coolSide then
						Flora.Kelp(folder, g, rng, 0)
					elseif roll < 0.4 then
						Flora.Coral(folder, g, rng, 1.3)
					end
				end
			end
		end
		yieldEvery()
	end
	-- Kelp and coral along the sides of the dock's deep channel.
	local ch = Layout.DeepChannel
	local right = Vector3.new(-ch.direction.Z, 0, ch.direction.X)
	for along = ch.from + 60, 320, 14 do
		for _, side in { -1, 1 } do
			local p = ch.start + ch.direction * along + right * side * rng:NextNumber(ch.coreWidth + 8, ch.coreWidth + 30)
			if not Layout.nearDock(p.X, p.Z, 9) and rng:NextNumber() < 0.6 then
				local g = Vector3.new(p.X, Layout.height(p.X, p.Z), p.Z)
				if g.Y < -6 then
					if rng:NextNumber() < 0.5 then
						Flora.Kelp(folder, g, rng, 0)
					else
						Flora.Coral(folder, g, rng, 1.1)
					end
				end
			end
		end
	end
end

local function lampPost(parent: Instance, base: Vector3, height: number)
	local pole = Builder.part(parent, CFrame.new(base + Vector3.new(0, height / 2, 0)), Vector3.new(0.45, height, 0.45), WOOD_DARK, M.Wood)
	Builder.part(parent, CFrame.new(base + Vector3.new(0, height + 0.15, 0)), Vector3.new(1.3, 0.3, 1.3), Color3.fromRGB(40, 40, 42), M.Metal)
	local glass = Builder.part(parent, CFrame.new(base + Vector3.new(0, height - 0.6, 0)), Vector3.new(0.9, 1.1, 0.9), Color3.fromRGB(255, 225, 160), M.Glass, { Transparency = 0.2 })
	Builder.nightLight(glass, WARM, 16, 1.1)
	glass.Material = M.Glass
	return pole
end

local function buildDock(folder: Folder, rng: Random)
	local d = Layout.Dock
	local dock = Builder.model("Dock", folder)
	local deckY = 3.4
	local width = 8
	local base = CFrame.lookAt(Vector3.new(d.start.X, deckY, d.start.Z), Vector3.new(d.start.X, deckY, d.start.Z) + d.direction)

	-- Planks run across the walkway.
	local along = 0
	local i = 0
	while along < d.length do
		i += 1
		local shade = WOOD:Lerp(WOOD_GREY, rng:NextNumber(0, 0.5))
		Builder.part(dock, base * CFrame.new(0, 0, -along - 0.85), Vector3.new(width, 0.35, 1.7), shade, M.WoodPlanks)
		along += 1.85
	end
	-- Stringers under the planks.
	for _, x in { -width / 2 + 0.6, 0, width / 2 - 0.6 } do
		Builder.part(dock, base * CFrame.new(x, -0.45, -d.length / 2), Vector3.new(0.5, 0.6, d.length), WOOD_DARK, M.Wood)
	end
	-- Posts down to the seabed, poking up as bollards on the edges.
	for a = 4, d.length, 9 do
		for _, x in { -width / 2 - 0.2, width / 2 + 0.2 } do
			local top = base * CFrame.new(x, 1.2, -a)
			local floorY = Layout.height(top.X, top.Z)
			local len = top.Y - floorY + 2
			Builder.cylinderY(dock, CFrame.new(top.Position - Vector3.new(0, len / 2, 0)), len, 0.9, WOOD_DARK, M.Wood)
		end
	end
	-- Rope between the bollards on one side.
	for a = 4, d.length - 9, 9 do
		local p1 = (base * CFrame.new(width / 2 + 0.2, 1.4, -a)).Position
		local p2 = (base * CFrame.new(width / 2 + 0.2, 1.4, -a - 9)).Position
		local mid = (p1 + p2) / 2 - Vector3.new(0, 0.5, 0)
		Builder.between(dock, p1, mid, 0.18, Color3.fromRGB(210, 190, 150), M.Fabric)
		Builder.between(dock, mid, p2, 0.18, Color3.fromRGB(210, 190, 150), M.Fabric)
	end
	-- Lamps.
	for a = 20, d.length, 30 do
		lampPost(dock, (base * CFrame.new(-width / 2 - 0.2, 0, -a)).Position + Vector3.new(0, 0.2, 0), 7)
	end

	-- T-shaped head at the end.
	local head = base * CFrame.new(0, 0, -d.length - 5)
	for k = -5, 5 do
		Builder.part(dock, head * CFrame.new(k * 1.85, 0, 0), Vector3.new(1.7, 0.35, 10), WOOD:Lerp(WOOD_GREY, rng:NextNumber(0, 0.5)), M.WoodPlanks)
	end
	for _, x in { -10, -3.5, 3.5, 10 } do
		for _, z in { -4.5, 4.5 } do
			local top = head * CFrame.new(x, 1, z)
			local floorY = Layout.height(top.X, top.Z)
			local len = top.Y - floorY + 2
			Builder.cylinderY(dock, CFrame.new(top.Position - Vector3.new(0, len / 2, 0)), len, 0.9, WOOD_DARK, M.Wood)
		end
	end
	-- Props on the head: bench, crates, barrel, rod holders, life ring.
	Builder.part(dock, head * CFrame.new(-6, 1.3, 3.6), Vector3.new(5, 0.3, 1.4), WOOD, M.WoodPlanks)
	Builder.part(dock, head * CFrame.new(-6, 0.65, 3.6), Vector3.new(4.4, 1, 1.2), WOOD_DARK, M.Wood)
	Builder.part(dock, head * CFrame.new(7, 1.3, 3), Vector3.new(2.4, 2.4, 2.4), WOOD, M.WoodPlanks)
	Builder.part(dock, head * CFrame.new(7.3, 3.2, 3) * CFrame.Angles(0, 0.4, 0), Vector3.new(1.6, 1.6, 1.6), WOOD_DARK, M.WoodPlanks)
	Builder.cylinderY(dock, head * CFrame.new(4, 1.3, 3.5), 2.4, 1.8, Color3.fromRGB(90, 60, 40), M.Wood)
	for _, x in { -2, 0, 2 } do
		Builder.cylinderY(dock, head * CFrame.new(x, 0.9, -4.6) * CFrame.Angles(math.rad(10), 0, 0), 1.6, 0.4, Color3.fromRGB(60, 60, 64), M.Metal)
	end
	local ringPost = Builder.part(dock, head * CFrame.new(-10.6, 2, 0), Vector3.new(0.4, 4, 0.4), WOOD_DARK, M.Wood)
	Builder.cylinderZ(dock, ringPost.CFrame * CFrame.new(0.4, 0.8, 0) * CFrame.Angles(0, math.rad(90), 0), 0.3, 2.2, Color3.fromRGB(235, 70, 60), M.SmoothPlastic)
	lampPost(dock, (head * CFrame.new(10.6, 0, -4.4)).Position + Vector3.new(0, 0.2, 0), 8)

	-- A rowboat tied up beside the head.
	local boatCf = head * CFrame.new(-14, -3.0, -1) * CFrame.Angles(0, math.rad(8), 0)
	local boat = Builder.model("Rowboat", dock)
	local hull = Color3.fromRGB(235, 235, 228)
	local stripe = Color3.fromRGB(40, 110, 160)
	Builder.part(boat, boatCf, Vector3.new(3.2, 0.3, 9), WOOD, M.WoodPlanks)
	for _, side in { -1, 1 } do
		Builder.part(boat, boatCf * CFrame.new(side * 1.85, 0.75, 0) * CFrame.Angles(0, 0, math.rad(side * -14)), Vector3.new(0.3, 1.7, 9), hull, M.Wood)
		Builder.part(boat, boatCf * CFrame.new(side * 2.05, 1.5, 0) * CFrame.Angles(0, 0, math.rad(side * -14)), Vector3.new(0.35, 0.3, 9.1), stripe, M.Wood)
	end
	Builder.wedge(boat, boatCf * CFrame.new(0, 0.75, -5.4) * CFrame.Angles(0, math.rad(180), 0), Vector3.new(3.9, 1.7, 1.8), hull, M.Wood)
	Builder.part(boat, boatCf * CFrame.new(0, 0.75, 4.6), Vector3.new(3.9, 1.7, 0.3), hull, M.Wood)
	Builder.part(boat, boatCf * CFrame.new(0, 1.1, 0.5), Vector3.new(3.4, 0.25, 1.2), WOOD, M.WoodPlanks)
	Builder.part(boat, boatCf * CFrame.new(0, 1.1, 3.2), Vector3.new(3.4, 0.25, 1.2), WOOD, M.WoodPlanks)
	for _, side in { -1, 1 } do
		Builder.part(boat, boatCf * CFrame.new(side * 1.2, 1.35, 0.5) * CFrame.Angles(0, math.rad(side * 10), 0), Vector3.new(0.2, 0.2, 6.5), WOOD_DARK, M.Wood)
	end
	Builder.between(dock, (boatCf * CFrame.new(0, 1.2, -5.5)).Position, (head * CFrame.new(-10.6, 1, -2)).Position, 0.15, Color3.fromRGB(210, 190, 150), M.Fabric)
end

local function buildLighthouse(folder: Folder)
	local pos = Layout.Lighthouse.position
	local y = Layout.LighthousePad.height
	local lh = Builder.model("Lighthouse", folder)
	local base = CFrame.new(pos.X, y, pos.Z)
	local white = Color3.fromRGB(240, 238, 232)
	local red = Color3.fromRGB(190, 45, 40)
	local stone = Color3.fromRGB(130, 128, 122)

	Builder.cylinderY(lh, base * CFrame.new(0, 1, 0), 5, 18, stone, M.Slate)
	local height = 44
	local bands = 6
	for b = 0, bands - 1 do
		local h = height / bands
		local d = 12 - b * 0.7
		Builder.cylinderY(lh, base * CFrame.new(0, 3.5 + h * b + h / 2, 0), h + 0.05, d, (b % 2 == 0) and white or red, M.SmoothPlastic)
	end
	-- door and windows
	Builder.part(lh, base * CFrame.new(0, 7.5, -5.95), Vector3.new(3.2, 6.5, 0.4), Color3.fromRGB(60, 50, 45), M.Wood)
	for k = 1, 3 do
		Builder.part(lh, base * CFrame.new(0, 3.5 + k * 11, -5.6 + k * 0.35), Vector3.new(1.4, 2.4, 0.4), Color3.fromRGB(40, 50, 60), M.Glass)
	end
	local top = 3.5 + height
	-- gallery and railing
	Builder.cylinderY(lh, base * CFrame.new(0, top + 0.4, 0), 0.8, 13.5, Color3.fromRGB(45, 45, 48), M.Metal)
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		Builder.part(lh, base * CFrame.new(math.cos(a) * 6.4, top + 2, math.sin(a) * 6.4), Vector3.new(0.18, 2.6, 0.18), Color3.fromRGB(45, 45, 48), M.Metal)
	end
	Builder.cylinderY(lh, base * CFrame.new(0, top + 3.3, 0), 0.2, 13, Color3.fromRGB(45, 45, 48), M.Metal, { Transparency = 0 })
	-- lantern room
	Builder.cylinderY(lh, base * CFrame.new(0, top + 4, 0), 6, 7, Color3.fromRGB(200, 230, 240), M.Glass, { Transparency = 0.5 })
	local lamp = Builder.part(lh, base * CFrame.new(0, top + 4, 0), Vector3.new(2.4, 2.4, 2.4), Color3.fromRGB(255, 240, 200), M.Neon, { Shape = Enum.PartType.Ball })
	Builder.nightLight(lamp, Color3.fromRGB(255, 235, 190), 40, 2)
	for k = 0, 3 do
		Builder.cylinderY(lh, base * CFrame.new(0, top + 7.4 + k * 0.8, 0), 0.8, 8 - k * 1.8, red, M.SmoothPlastic)
	end
	Builder.part(lh, base * CFrame.new(0, top + 11, 0), Vector3.new(0.8, 0.8, 0.8), Color3.fromRGB(45, 45, 48), M.Metal, { Shape = Enum.PartType.Ball })

	-- Rotating beam (spun on each client).
	local pivot = Builder.part(lh, base * CFrame.new(0, top + 4, 0), Vector3.new(0.5, 0.5, 0.5), Color3.new(1, 1, 1), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, Tag = "LighthouseBeam" })
	for _, dir in { -1, 1 } do
		local beam = Builder.part(lh, pivot.CFrame * CFrame.new(0, 0, dir * 45), Vector3.new(3, 3, 90), Color3.fromRGB(255, 240, 200), M.Neon, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
		beam.Name = "Beam"
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = pivot
		weld.Part1 = beam
		weld.Parent = beam
		beam.Anchored = false
		beam.Massless = true
	end

	-- Keeper's cottage.
	local cottage = Builder.model("Cottage", lh)
	local ccf = base * CFrame.new(16, 0, 4) * CFrame.Angles(0, math.rad(-15), 0)
	Builder.part(cottage, ccf * CFrame.new(0, 0.5, 0), Vector3.new(15, 1, 12), stone, M.Slate)
	Builder.wall(cottage, ccf * CFrame.new(0, 1, -5.7), 14, 8, 0.6, white, M.Plaster, { { -1.5, 1.5, 0, 7 }, { 3.5, 6, 3, 6 } })
	Builder.wall(cottage, ccf * CFrame.new(0, 1, 5.7), 14, 8, 0.6, white, M.Plaster, { { -2, 1, 3, 6 } })
	Builder.wall(cottage, ccf * CFrame.new(-6.7, 1, 0) * CFrame.Angles(0, math.rad(90), 0), 11, 8, 0.6, white, M.Plaster)
	Builder.wall(cottage, ccf * CFrame.new(6.7, 1, 0) * CFrame.Angles(0, math.rad(90), 0), 11, 8, 0.6, white, M.Plaster, { { -1.5, 1.5, 3, 6 } })
	Builder.window(cottage, ccf * CFrame.new(4.75, 4, -5.7), 2.5, 3, red)
	Builder.window(cottage, ccf * CFrame.new(-0.5, 4, 5.7), 3, 3, red)
	Builder.part(cottage, ccf * CFrame.new(0, 4.5, -5.75), Vector3.new(3, 7, 0.3), red, M.Wood)
	for _, side in { -1, 1 } do
		Builder.part(cottage, ccf * CFrame.new(0, 11.3, side * 3.4) * CFrame.Angles(math.rad(side * 33), 0, 0), Vector3.new(16, 0.5, 8.6), red, M.Slate)
	end
	for _, sx in { -7, 7 } do
		Builder.wedge(cottage, ccf * CFrame.new(sx, 11.3, -3) * CFrame.Angles(0, 0, 0), Vector3.new(0.6, 4.6, 6), white, M.Plaster)
		Builder.wedge(cottage, ccf * CFrame.new(sx, 11.3, 3) * CFrame.Angles(0, math.rad(180), 0), Vector3.new(0.6, 4.6, 6), white, M.Plaster)
	end
	Builder.part(cottage, ccf * CFrame.new(4, 13, 2), Vector3.new(1.6, 5, 1.6), stone, M.Brick)
end

local function signpost(folder: Folder, at: Vector3, labels: { { text: string, target: Vector3 } })
	local post = Builder.model("Signpost", folder)
	local h = Layout.height(at.X, at.Z)
	local base = Vector3.new(at.X, h, at.Z)
	Builder.part(post, CFrame.new(base + Vector3.new(0, 3.5, 0)), Vector3.new(0.5, 7, 0.5), WOOD_DARK, M.Wood)
	for k, label in labels do
		local dir = Vector3.new(label.target.X - at.X, 0, label.target.Z - at.Z).Unit
		local cf = CFrame.lookAt(base, base + dir) * CFrame.new(0, 6.6 - k * 1.3, -2) * CFrame.Angles(0, math.rad(90), 0)
		local board = Builder.part(post, cf, Vector3.new(4.2, 1, 0.25), WOOD, M.WoodPlanks)
		Builder.sign(board, label.text, Color3.fromRGB(60, 40, 25), Enum.NormalId.Front)
		Builder.sign(board, label.text, Color3.fromRGB(60, 40, 25), Enum.NormalId.Back)
	end
end

-- The Tackle Shop hut beside the dock. Built every start (not baked), and
-- returns the part that carries the shop prompt.
function Props.BuildTackleShop(parent: Instance): BasePart
	local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
	local d = Layout.Dock
	local right = Vector3.new(-d.direction.Z, 0, d.direction.X)
	local pos = Layout.DockPad.position + right * 15 - d.direction * 6
	local y = Layout.height(pos.X, pos.Z)
	local o = CFrame.lookAt(Vector3.new(pos.X, y, pos.Z), Vector3.new(pos.X, y, pos.Z) - right)
	local shop = Builder.model("TackleShop", parent)
	local walls = Color3.fromRGB(70, 110, 140)
	local trim = Color3.fromRGB(240, 238, 230)

	Builder.part(shop, o * CFrame.new(0, 0.4, 0), Vector3.new(15, 1.2, 11), WOOD_DARK, M.WoodPlanks)
	Builder.wall(shop, o * CFrame.new(0, 1, -5), 14, 9, 0.5, walls, M.WoodPlanks, { { -5.5, 5.5, 3.6, 7.5 } })
	Builder.wall(shop, o * CFrame.new(0, 1, 5), 14, 9, 0.5, walls, M.WoodPlanks)
	Builder.wall(shop, o * CFrame.new(-7, 1, 0) * CFrame.Angles(0, math.rad(90), 0), 10, 9, 0.5, walls, M.WoodPlanks, { { -1.5, 2.5, 0, 7.5 } })
	Builder.wall(shop, o * CFrame.new(7, 1, 0) * CFrame.Angles(0, math.rad(90), 0), 10, 9, 0.5, walls, M.WoodPlanks)
	for _, x in { -7, 7 } do
		for _, z in { -5, 5 } do
			Builder.part(shop, o * CFrame.new(x, 5.5, z), Vector3.new(0.7, 9, 0.7), trim, M.Wood)
		end
	end
	-- tin roof sloping back
	local roof = o * CFrame.new(0, 10.6, 0) * CFrame.Angles(math.rad(7), 0, 0)
	if not Assets.panel("RoofTin", shop, roof, Vector3.new(17, 0.35, 14), Color3.fromRGB(170, 175, 180), M.CorrodedMetal) then
		Builder.part(shop, roof, Vector3.new(17, 0.3, 14), Color3.fromRGB(170, 175, 180), M.CorrodedMetal)
		for x = -8, 8, 1.1 do
			Builder.part(shop, roof * CFrame.new(x, 0.2, 0), Vector3.new(0.25, 0.15, 14), Color3.fromRGB(150, 155, 160), M.CorrodedMetal)
		end
	end
	-- counter and striped awning over the window
	local counter = Builder.part(shop, o * CFrame.new(0, 4.6, -5.9), Vector3.new(11.5, 0.35, 2), trim, M.Wood)
	for k = 0, 5 do
		local stripe = Builder.part(shop, o * CFrame.new(-5 + k * 2, 9, -6.8) * CFrame.Angles(math.rad(-22), 0, 0), Vector3.new(2, 0.15, 3.6), (k % 2 == 0) and Color3.fromRGB(230, 80, 60) or trim, M.Fabric)
		stripe.CanCollide = false
	end
	-- sign
	local sign = Builder.part(shop, o * CFrame.new(0, 12.2, -5.6), Vector3.new(10, 2, 0.3), trim, M.WoodPlanks)
	Builder.sign(sign, "TACKLE & BAIT", Color3.fromRGB(40, 70, 100), Enum.NormalId.Front)
	-- rod rack on the back wall, one rod per tier in its colour
	local k = 0
	for _, rod in Config.Rods do
		local x = -5 + (rod.order - 1) * 2.5
		Builder.part(shop, o * CFrame.new(x, 5.5, 4.4) * CFrame.Angles(0, 0, math.rad(8)), Vector3.new(0.2, 8, 0.2), rod.color, M.SmoothPlastic)
		Builder.part(shop, o * CFrame.new(x - 0.1, 2.6, 4.2), Vector3.new(0.45, 0.45, 0.3), Color3.fromRGB(50, 52, 56), M.Metal)
		k += 1
	end
	Builder.part(shop, o * CFrame.new(0, 9, 4.5), Vector3.new(13, 0.3, 0.6), WOOD, M.Wood)
	-- bait buckets and a net
	for i, color in { Color3.fromRGB(230, 200, 60), Color3.fromRGB(60, 130, 200), Color3.fromRGB(230, 90, 60) } do
		Builder.cylinderY(shop, o * CFrame.new(-4 + i * 1.8, 2, -8.2), 1.8, 1.4, color, M.SmoothPlastic)
	end
	local lamp = Builder.part(shop, o * CFrame.new(0, 9.6, -1), Vector3.new(0.9, 0.6, 0.9), Color3.fromRGB(255, 225, 170), M.Glass)
	Builder.nightLight(lamp, WARM, 16, 1)
	lamp.Material = M.Glass
	return counter
end

function Props.Build(parent: Instance, onProgress: ((number) -> ())?)
	local folder = Instance.new("Folder")
	folder.Name = "Nature"
	folder.Parent = parent

	local rng = Random.new(2026)
	local rows = 0
	local totalRows = (2 * Layout.Extent) / 15 + 1
	placeVegetation(folder, rng, function()
		rows += 1
		if onProgress then
			onProgress(0.8 * rows / totalRows)
		end
		task.wait()
	end)
	placeBeaches(folder, rng)
	placePonds(folder, rng)
	placeUnderwater(parent, rng, function()
		task.wait()
	end)

	local structures = Instance.new("Folder")
	structures.Name = "Structures"
	structures.Parent = parent
	buildDock(structures, rng)
	buildLighthouse(structures)

	local rp = Layout.RestaurantPad.position
	local dp = Layout.DockPad.position
	local lh = Layout.Lighthouse.position
	local pond = Vector3.new(Layout.Ponds[1].x, 0, Layout.Ponds[1].z)
	signpost(structures, Vector3.new((rp.X + dp.X) / 2 - 14, 0, (rp.Z + dp.Z) / 2), {
		{ text = "Restaurant", target = rp },
		{ text = "Dock", target = dp },
	})
	signpost(structures, Vector3.new(14, 0, 64), {
		{ text = "Pond", target = pond },
		{ text = "Restaurant", target = rp },
		{ text = "Mountain", target = Vector3.new(Layout.Mountain.x, 0, Layout.Mountain.z) },
	})
	signpost(structures, dp + (lh - dp).Unit * 30, {
		{ text = "Lighthouse", target = lh },
		{ text = "Dock", target = dp },
	})
	if onProgress then
		onProgress(1)
	end
end

return Props
