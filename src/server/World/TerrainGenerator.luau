-- Writes the island into Roblox terrain, voxel by voxel, from IslandLayout.
-- Takes a few seconds. Run it once in Studio and save the place to keep it
-- (see README: "Bake the island"); the game then skips this step.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").IslandLayout)

local TerrainGenerator = {}

local RES = 4
local Y_MIN, Y_MAX = -64, 128
local CHUNK = 48

local M = Enum.Material

-- Thresholds are jittered with noise so materials blend into each other in
-- ragged, natural edges instead of straight lines.
local function jitter(x: number, z: number, seed: number, amount: number): number
	return (math.noise(x / 14, z / 14, seed) + 0.5 * math.noise(x / 5, z / 5, seed + 0.5)) * amount
end

local function surfaceMaterial(x: number, z: number, h: number, slope: number, wet: boolean): Enum.Material
	if h < 3.2 + jitter(x, z, 1.1, 0.8) then
		-- Seabed gets darker with depth, so deep water reads as deep blue.
		local depthNoise = jitter(x, z, 2.2, 4)
		if h < -20 + depthNoise then
			if math.noise(x / 70, z / 70, 5.5) > 0.1 then
				return M.Asphalt
			end
			return M.Mud
		end
		if h < -10 + depthNoise then
			if math.noise(x / 40, z / 40, 6.2) + jitter(x, z, 6.3, 0.2) > 0.25 then
				return M.Rock
			end
			return M.Sandstone
		end
		if Layout.isClearSand(x, z) then
			return M.Sand -- open white-sand patches
		end
		if h < -3 and math.noise(x / 30, z / 30, 8.1) + jitter(x, z, 8.2, 0.15) > 0.35 then
			return M.Ground -- seagrass beds
		end
		if h < -4 and math.noise(x / 22, z / 22, 9.4) + jitter(x, z, 9.5, 0.15) > 0.3 then
			return M.Pavement -- rubble and old coral
		end
		return M.Sand
	end
	local sj = jitter(x, z, 3.1, 0.12)
	if slope > 1.15 + sj then
		return M.Rock
	end
	if h > 64 + jitter(x, z, 3.2, 6) then
		return (math.noise(x / 25, z / 25, 3.3) > 0) and M.Rock or M.Basalt
	end
	if slope > 0.75 + sj then
		return M.Slate
	end
	if Layout.isNearPond(x, z, 4 + jitter(x, z, 3.4, 2)) then
		return M.Mud
	end
	if Layout.pathDistance(x, z) < 4.5 + jitter(x, z, 3.5, 1.2) then
		return M.Ground
	end
	local beachTop = 5 + jitter(x, z, 3.6, 1.6)
	if h < beachTop or (wet and h < beachTop + 1) then
		return M.Sand
	end
	if h < beachTop + 1.5 and math.noise(x / 6, z / 6, 3.7) > 0 then
		return M.Sand -- sand creeping into the grass at the top of the beach
	end
	if h > 48 and slope > 0.45 + sj then
		return M.Rock
	end
	if Layout.forest(x, z) + jitter(x, z, 3.8, 0.12) > 0 then
		return M.LeafyGrass
	end
	return M.Grass
end

local function deepMaterial(surface: Enum.Material): Enum.Material
	if surface == M.Sand or surface == M.Sandstone or surface == M.Mud or surface == M.Asphalt then
		return surface
	end
	if surface == M.Grass or surface == M.LeafyGrass or surface == M.Mud or surface == M.Ground then
		return M.Ground
	end
	return M.Rock
end

function TerrainGenerator.Generate(onProgress: ((number) -> ())?)
	local terrain = workspace.Terrain
	terrain:Clear()

	local E = Layout.Extent
	local n = (2 * E) // RES
	local ny = (Y_MAX - Y_MIN) // RES

	-- Open ocean beyond the generated square, out to the horizon: a wide,
	-- shallower outer ring (cheap) and a deep inner ring around the island.
	terrain:FillBlock(CFrame.new(0, -12, 0), Vector3.new(7168, 24, 7168), M.Water)
	terrain:FillBlock(CFrame.new(0, -26, 0), Vector3.new(7168, 4, 7168), M.Asphalt)
	terrain:FillBlock(CFrame.new(0, -32, 0), Vector3.new(4096, 64, 4096), M.Water)
	terrain:FillBlock(CFrame.new(0, -62, 0), Vector3.new(4096, 4, 4096), M.Asphalt)

	-- Heightmap.
	local heights = table.create(n)
	for i = 1, n do
		local row = table.create(n)
		local x = -E + (i - 0.5) * RES
		for j = 1, n do
			local z = -E + (j - 0.5) * RES
			row[j] = Layout.height(x, z)
		end
		heights[i] = row
		if i % 40 == 0 then
			if onProgress then
				onProgress(0.25 * i / n)
			end
			task.wait()
		end
	end

	local function heightAt(i: number, j: number): number
		i = math.clamp(i, 1, n)
		j = math.clamp(j, 1, n)
		return heights[i][j]
	end

	-- Voxels, chunk by chunk.
	local chunksPerSide = math.ceil(n / CHUNK)
	local done = 0
	for ci = 0, chunksPerSide - 1 do
		for cj = 0, chunksPerSide - 1 do
			local i0, j0 = ci * CHUNK + 1, cj * CHUNK + 1
			local sx = math.min(CHUNK, n - i0 + 1)
			local sz = math.min(CHUNK, n - j0 + 1)

			local materials = table.create(sx)
			local occupancy = table.create(sx)
			for a = 1, sx do
				local mA = table.create(ny)
				local oA = table.create(ny)
				for b = 1, ny do
					mA[b] = table.create(sz, M.Air)
					oA[b] = table.create(sz, 0)
				end
				materials[a] = mA
				occupancy[a] = oA
			end

			for a = 1, sx do
				local i = i0 + a - 1
				local x = -E + (i - 0.5) * RES
				for c = 1, sz do
					local j = j0 + c - 1
					local z = -E + (j - 0.5) * RES
					local h = heights[i][j]
					local dx = (heightAt(i + 1, j) - heightAt(i - 1, j)) / (2 * RES)
					local dz = (heightAt(i, j + 1) - heightAt(i, j - 1)) / (2 * RES)
					local slope = math.sqrt(dx * dx + dz * dz)
					local water = Layout.waterLevel(x, z, h)
					local surface = surfaceMaterial(x, z, h, slope, water ~= nil)
					local deep = deepMaterial(surface)

					for b = 1, ny do
						local y0 = Y_MIN + (b - 1) * RES
						local y1 = y0 + RES
						local solid = math.clamp((h - y0) / RES, 0, 1)
						if solid > 0 then
							materials[a][b][c] = (y1 > h - 6) and surface or deep
							occupancy[a][b][c] = solid
						elseif water and y1 <= water then
							materials[a][b][c] = M.Water
							occupancy[a][b][c] = 1
						end
					end
				end
			end

			local x0 = -E + (i0 - 1) * RES
			local z0 = -E + (j0 - 1) * RES
			local region = Region3.new(
				Vector3.new(x0, Y_MIN, z0),
				Vector3.new(x0 + sx * RES, Y_MAX, z0 + sz * RES)
			)
			terrain:WriteVoxels(region, RES, materials, occupancy)

			done += 1
			if onProgress then
				onProgress(0.25 + 0.65 * done / (chunksPerSide * chunksPerSide))
			end
			task.wait()
		end
	end

	-- Boulders on beaches, the mountain and the north cliffs.
	local rng = Random.new(42)
	for _ = 1, 140 do
		local theta = rng:NextNumber(0, math.pi * 2)
		local r = Layout.coastRadius(theta) * rng:NextNumber(0.86, 1.04)
		local x, z = math.cos(theta) * r, math.sin(theta) * r
		if not Layout.isOnPad(x, z, 12) and Layout.pathDistance(x, z) > 8 then
			local h = Layout.height(x, z)
			local size = rng:NextNumber(2, 6) * ((z < -150) and 1.6 or 1)
			terrain:FillBall(Vector3.new(x, h + size * 0.3, z), size, (rng:NextNumber() > 0.3) and M.Rock or M.Basalt)
		end
	end
	local mt = Layout.Mountain
	for _ = 1, 50 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(10, mt.radius * 0.8)
		local x, z = mt.x + math.cos(a) * r, mt.z + math.sin(a) * r
		local h = Layout.height(x, z)
		terrain:FillBall(Vector3.new(x, h, z), rng:NextNumber(3, 9), M.Rock)
	end
	-- Underwater boulders and reef rock, kept off the clear sand patches.
	local placed = 0
	for _ = 1, 2000 do
		if placed >= 320 then
			break
		end
		local x = rng:NextNumber(-E * 0.85, E * 0.85)
		local z = rng:NextNumber(-E * 0.85, E * 0.85)
		local h = Layout.height(x, z)
		if h < -3 and h > -40 and Layout.waterLevel(x, z, h) == 0 and not Layout.isClearSand(x, z) and not Layout.nearDock(x, z, 16) then
			local size = rng:NextNumber(2.5, 7) * (h < -14 and 1.5 or 1)
			local material = (rng:NextNumber() > 0.4) and M.Rock or M.Slate
			terrain:FillBall(Vector3.new(x, h + size * 0.15, z), size, material)
			if rng:NextNumber() > 0.6 then
				local off = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * size
				terrain:FillBall(Vector3.new(x, h, z) + off, size * 0.6, M.Rock)
			end
			placed += 1
		end
	end

	-- A rocky outcrop under the lighthouse.
	local lh = Layout.Lighthouse.position
	for _ = 1, 10 do
		local off = Vector3.new(rng:NextNumber(-22, 22), 0, rng:NextNumber(-22, 22))
		local p = lh + off
		if off.Magnitude > 12 then
			terrain:FillBall(Vector3.new(p.X, Layout.height(p.X, p.Z), p.Z), rng:NextNumber(4, 8), M.Rock)
		end
	end

	TerrainGenerator.ApplyLook()
	terrain:SetAttribute("IslandVersion", Layout.Version)
	if onProgress then
		onProgress(1)
	end
end

-- Colours and water settings. Cheap, so it runs every time.
function TerrainGenerator.ApplyLook()
	local terrain = workspace.Terrain
	-- High transparency keeps the shallows clear; the deep-blue colour and
	-- dark seabed take over as the water gets deeper.
	terrain.WaterColor = Color3.fromRGB(12, 84, 118)
	terrain.WaterTransparency = 0.92
	terrain.WaterReflectance = 0.12
	terrain.WaterWaveSize = 0.15
	terrain.WaterWaveSpeed = 9

	terrain:SetMaterialColor(M.Sand, Color3.fromRGB(226, 208, 165))
	terrain:SetMaterialColor(M.Grass, Color3.fromRGB(106, 150, 72))
	terrain:SetMaterialColor(M.LeafyGrass, Color3.fromRGB(76, 120, 56))
	terrain:SetMaterialColor(M.Ground, Color3.fromRGB(110, 90, 66))
	terrain:SetMaterialColor(M.Mud, Color3.fromRGB(56, 52, 46))
	terrain:SetMaterialColor(M.Rock, Color3.fromRGB(118, 114, 108))
	terrain:SetMaterialColor(M.Slate, Color3.fromRGB(100, 104, 98))
	terrain:SetMaterialColor(M.Sandstone, Color3.fromRGB(170, 160, 128))
	terrain:SetMaterialColor(M.Basalt, Color3.fromRGB(70, 68, 66))
	terrain:SetMaterialColor(M.Asphalt, Color3.fromRGB(36, 44, 52))
	terrain:SetMaterialColor(M.Pavement, Color3.fromRGB(176, 168, 150))

	local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.5
	clouds.Density = 0.55
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Parent = terrain
end

function TerrainGenerator.IsBaked(): boolean
	return workspace.Terrain:GetAttribute("IslandVersion") == Layout.Version
end

return TerrainGenerator
