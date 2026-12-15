-- The island's shape, written as math so the terrain generator, the prop
-- placer and the game all agree on where the coast, ponds, restaurant and
-- dock are. Change numbers here to reshape the island.
--
-- Axes: -Z is north, +X is east. Sea level is Y = 0. Units are studs.

local IslandLayout = {}

IslandLayout.Version = 5 -- bump to force the terrain to regenerate
IslandLayout.SeaLevel = 0
IslandLayout.Extent = 960 -- the detailed seabed runs from -Extent to +Extent; open ocean continues past it
IslandLayout.Rx = 430 -- east-west radius of the island
IslandLayout.Rz = 330 -- north-south radius

local SEED = 7.31

local MOUNTAIN = { x = -190, z = -150, radius = 210, height = 95 }
IslandLayout.Mountain = MOUNTAIN

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

IslandLayout.smooth = smooth
IslandLayout.lerp = lerp

-- Distance from the island centre to the coast in a direction.
function IslandLayout.coastRadius(theta: number): number
	local c, s = math.cos(theta), math.sin(theta)
	local base = 1 / math.sqrt((c / IslandLayout.Rx) ^ 2 + (s / IslandLayout.Rz) ^ 2)
	local wobble = math.noise(c * 1.3 + 10.5, s * 1.3 + 3.2, SEED) * 0.3
		+ math.noise(c * 4 + 2.1, s * 4 + 7.7, SEED + 1) * 0.08
	return base * (1 + wobble)
end

local function coastPoint(theta: number, offset: number): Vector3
	local r = IslandLayout.coastRadius(theta) + offset
	return Vector3.new(math.cos(theta) * r, 0, math.sin(theta) * r)
end
IslandLayout.coastPoint = coastPoint

local function outward(theta: number): Vector3
	return Vector3.new(math.cos(theta), 0, math.sin(theta))
end

-- 1 on the north side of the island, 0 on the south.
local function northness(z: number): number
	return smooth(-60, -260, z)
end

-- Height of the land and seabed before ponds and building pads.
local function baseHeight(x: number, z: number): number
	local d = math.sqrt(x * x + z * z)
	local theta = math.atan2(z, x)
	local rc = IslandLayout.coastRadius(theta)
	local north = northness(z)
	local shoreH = lerp(1.2, 7, north) -- the north coast ends in low cliffs

	if d < rc then
		local inland = 1 - d / rc
		local hills = 9 + 8 * math.noise(x / 140, z / 140, SEED + 2) + 3.5 * math.noise(x / 45, z / 45, SEED + 3)
		local mdx, mdz = x - MOUNTAIN.x, z - MOUNTAIN.z
		local m = math.max(0, 1 - math.sqrt(mdx * mdx + mdz * mdz) / MOUNTAIN.radius)
		local mountain = MOUNTAIN.height * (m ^ 1.7) * (0.85 + 0.35 * math.noise(x / 55, z / 55, SEED + 4))
		local land = 3 + hills * smooth(0.04, 0.4, inland) + mountain
		local beachWidth = lerp(0.12, 0.025, north)
		return lerp(shoreH, land, smooth(0, beachWidth, inland))
	end

	-- Sea: a short slope into the water, a shallow shelf (wide lagoon in the
	-- east), then a drop-off into deep water.
	local s = d - rc
	local east = smooth(0.15, 0.9, math.cos(theta))
	local shelf = lerp(45, 210, east) * lerp(1, 0.35, north)
	local entry = lerp(-1.5, -12, north)
	local shelfEnd = math.min(entry, -9)
	local h
	if s < 12 then
		h = lerp(shoreH, entry, smooth(0, 12, s))
	elseif s < 12 + shelf then
		local t = (s - 12) / shelf
		h = lerp(entry, shelfEnd, t * t * 0.5 + t * 0.5)
	else
		h = lerp(shelfEnd, -56, smooth(0, 150, s - 12 - shelf))
	end
	return h + 1.2 * math.noise(x / 38, z / 38, SEED + 5)
end
IslandLayout.baseHeight = baseHeight

---------------------------------------------------------------------------
-- Landmarks
---------------------------------------------------------------------------

-- Restaurant: southeast coast, facing the sea.
local RESTAURANT_THETA = math.rad(38)
do
	local dir = outward(RESTAURANT_THETA)
	local pos = coastPoint(RESTAURANT_THETA, -42)
	IslandLayout.RestaurantPad = { position = pos, radius = 50, height = 4 }
	IslandLayout.RestaurantCFrame = CFrame.lookAt(
		Vector3.new(pos.X, 4, pos.Z),
		Vector3.new(pos.X, 4, pos.Z) + dir
	)
end

-- Dock: east coast, out into the lagoon.
local DOCK_THETA = math.rad(-6)
do
	local dir = outward(DOCK_THETA)
	local start = coastPoint(DOCK_THETA, -14)
	IslandLayout.Dock = {
		start = start,
		direction = dir,
		length = 150,
		cframe = CFrame.lookAt(Vector3.new(start.X, 0, start.Z), Vector3.new(start.X, 0, start.Z) + dir),
	}
	IslandLayout.DockPad = { position = coastPoint(DOCK_THETA, -24), radius = 18, height = 3 }
	-- A natural deep channel that winds out from the end of the dock to the
	-- drop-off, with gently sloping sides, so deep-sea fish can be caught
	-- from the dock without the dock sitting in a crater.
	IslandLayout.DeepChannel = { start = start, direction = dir, from = 70, depthAtDock = -22, coreWidth = 16, edgeWidth = 55 }
end

-- Lighthouse: rocky north point.
do
	local theta = math.rad(-100)
	IslandLayout.Lighthouse = { position = coastPoint(theta, -18) }
	IslandLayout.LighthousePad = { position = coastPoint(theta, -18), radius = 16, height = nil }
end

-- Ponds: one in the middle meadow, one in the western forest.
IslandLayout.Ponds = {
	{ x = -30, z = 70, radius = 46 },
	{ x = -240, z = 60, radius = 30 },
}
for _, pond in IslandLayout.Ponds do
	local h = baseHeight(pond.x, pond.z)
	pond.level = math.max(8, math.floor(h / 4) * 4) -- water surfaces must sit on the 4-stud voxel grid
end

-- Sandbars in the eastern lagoon: { centre, half-length, half-width, angle }.
IslandLayout.Sandbars = {}
for _, spec in { { -22, 75, 70, 15 }, { 6, 110, 60, 13 }, { -40, 95, 45, 11 }, { 18, 60, 40, 10 } } do
	local theta = math.rad(spec[1])
	local c = coastPoint(theta, spec[2])
	table.insert(IslandLayout.Sandbars, { x = c.X, z = c.Z, a = spec[3], b = spec[4], angle = theta + math.pi / 2 })
end

-- Dirt paths, as polylines of XZ points.
local rp = IslandLayout.RestaurantPad.position
local dp = IslandLayout.DockPad.position
local lh = IslandLayout.Lighthouse.position
IslandLayout.Paths = {
	{ rp, Vector3.new((rp.X + dp.X) / 2 - 20, 0, (rp.Z + dp.Z) / 2), dp },
	{ rp, Vector3.new(120, 0, 120), Vector3.new(30, 0, 100), Vector3.new(-30 + 40, 0, 70) },
	{ Vector3.new(10, 0, 70), Vector3.new(-80, 0, 0), Vector3.new(-120, 0, -60), Vector3.new(-90, 0, -170) },
	{ dp, Vector3.new(220, 0, -60), Vector3.new(100, 0, -180), lh },
}

-- Spawn: beside the restaurant.
do
	local cf = IslandLayout.RestaurantCFrame
	local p = (cf * CFrame.new(-40, 0, 8)).Position
	IslandLayout.Spawn = Vector3.new(p.X, 0, p.Z)
end

---------------------------------------------------------------------------
-- Final height
---------------------------------------------------------------------------

-- Carves the dock's deep channel into a height. Gentle sides, a winding
-- centreline, and a slow deepening toward the open sea.
function IslandLayout.channel(x: number, z: number, h: number): number
	local ch = IslandLayout.DeepChannel
	local rel = Vector3.new(x - ch.start.X, 0, z - ch.start.Z)
	local along = rel.X * ch.direction.X + rel.Z * ch.direction.Z
	if along < ch.from - 40 then
		return h
	end
	local across = rel.X * -ch.direction.Z + rel.Z * ch.direction.X
	across += math.noise(along / 90, SEED + 11) * 14 * smooth(120, 260, along) -- wanders once clear of the dock
	local reach = ch.coreWidth + ch.edgeWidth
	if math.abs(across) > reach then
		return h
	end
	local start = smooth(ch.from - 40, ch.from + 50, along) -- rises gently to meet the shallows near shore
	local target = lerp(ch.depthAtDock, -40, smooth(170, 380, along)) + 1.5 * math.noise(x / 25, z / 25, SEED + 12)
	local w = 1 - smooth(ch.coreWidth, reach, math.abs(across))
	w = w * start
	if target < h then
		return lerp(h, target, w)
	end
	return h
end

local function flatten(h: number, x: number, z: number, pad, target: number?): number
	local dx, dz = x - pad.position.X, z - pad.position.Z
	local d = math.sqrt(dx * dx + dz * dz)
	local falloff = 45
	if d > pad.radius + falloff then
		return h
	end
	local t = 1 - smooth(pad.radius, pad.radius + falloff, d)
	return lerp(h, target or h, t)
end

function IslandLayout.height(x: number, z: number): number
	local h = baseHeight(x, z)

	-- Sandbars rise to just above the water.
	if h < 0.5 then
		for _, bar in IslandLayout.Sandbars do
			local dx, dz = x - bar.x, z - bar.z
			local c, s = math.cos(bar.angle), math.sin(bar.angle)
			local u, v = (dx * c + dz * s) / bar.a, (-dx * s + dz * c) / bar.b
			local k = 1 - (u * u + v * v)
			if k > 0 then
				h = math.max(h, lerp(h, 1.1, smooth(0, 0.45, k)))
			end
		end
	end

	-- Ponds: a flat rim around a bowl.
	for _, pond in IslandLayout.Ponds do
		local dx, dz = x - pond.x, z - pond.z
		local d = math.sqrt(dx * dx + dz * dz)
		local rim = pond.level + 1.5
		if d < pond.radius + 30 then
			h = lerp(h, rim, 1 - smooth(pond.radius, pond.radius + 30, d))
			if d < pond.radius then
				h = lerp(pond.level - 7, rim, smooth(pond.radius * 0.15, pond.radius, d))
			end
		end
	end

	-- The deep channel out from the dock.
	h = IslandLayout.channel(x, z, h)

	-- Flat ground for buildings.
	h = flatten(h, x, z, IslandLayout.RestaurantPad, IslandLayout.RestaurantPad.height)
	h = flatten(h, x, z, IslandLayout.DockPad, IslandLayout.DockPad.height)
	local lhp = IslandLayout.LighthousePad
	if not lhp.height then
		lhp.height = math.max(8, baseHeight(lhp.position.X, lhp.position.Z))
	end
	h = flatten(h, x, z, lhp, lhp.height)

	return h
end

-- Water surface over a column, or nil if it is dry land.
function IslandLayout.waterLevel(x: number, z: number, h: number): number?
	for _, pond in IslandLayout.Ponds do
		local dx, dz = x - pond.x, z - pond.z
		if dx * dx + dz * dz < pond.radius * pond.radius and h < pond.level then
			return pond.level
		end
	end
	if h < IslandLayout.SeaLevel then
		return IslandLayout.SeaLevel
	end
	return nil
end

function IslandLayout.isNearPond(x: number, z: number, extra: number): boolean
	for _, pond in IslandLayout.Ponds do
		local dx, dz = x - pond.x, z - pond.z
		local r = pond.radius + extra
		if dx * dx + dz * dz < r * r then
			return true
		end
	end
	return false
end

-- Distance from a point to the nearest path.
function IslandLayout.pathDistance(x: number, z: number): number
	local best = math.huge
	for _, path in IslandLayout.Paths do
		for i = 1, #path - 1 do
			local a, b = path[i], path[i + 1]
			local abx, abz = b.X - a.X, b.Z - a.Z
			local len2 = abx * abx + abz * abz
			local t = math.clamp(((x - a.X) * abx + (z - a.Z) * abz) / len2, 0, 1)
			local px, pz = a.X + abx * t - x, a.Z + abz * t - z
			best = math.min(best, px * px + pz * pz)
		end
	end
	return math.sqrt(best)
end

-- How "foresty" a spot is: above 0 means forest.
function IslandLayout.forest(x: number, z: number): number
	local west = smooth(150, -250, x) * 0.35
	local north = northness(z) * 0.2
	return math.noise(x / 170, z / 170, SEED + 6) + west + north - 0.12
end

-- 0 at the coast, 1 at the centre. Negative at sea.
function IslandLayout.inland(x: number, z: number): number
	local d = math.sqrt(x * x + z * z)
	return 1 - d / IslandLayout.coastRadius(math.atan2(z, x))
end

function IslandLayout.isOnPad(x: number, z: number, extra: number): boolean
	for _, pad in { IslandLayout.RestaurantPad, IslandLayout.DockPad, IslandLayout.LighthousePad } do
		local dx, dz = x - pad.position.X, z - pad.position.Z
		local r = pad.radius + extra
		if dx * dx + dz * dz < r * r then
			return true
		end
	end
	return false
end

-- Open patches of clean white sand on the seabed, kept free of coral,
-- rocks and kelp so the water looks clear there.
function IslandLayout.isClearSand(x: number, z: number): boolean
	return math.noise(x / 95, z / 95, SEED + 9) > 0.18
end

-- True near the dock's walkway (keeps rocks and kelp out of the way).
function IslandLayout.nearDock(x: number, z: number, margin: number): boolean
	local d = IslandLayout.Dock
	local rel = Vector3.new(x - d.start.X, 0, z - d.start.Z)
	local along = rel:Dot(d.direction)
	local across = (rel - d.direction * along).Magnitude
	return along > -20 and along < d.length + 14 and across < margin
end

-- Which kind of water a point is in, for choosing fish.
function IslandLayout.habitat(x: number, z: number): string
	for _, pond in IslandLayout.Ponds do
		local dx, dz = x - pond.x, z - pond.z
		if dx * dx + dz * dz < (pond.radius + 2) ^ 2 then
			return "Pond"
		end
	end
	local depth = IslandLayout.SeaLevel - IslandLayout.height(x, z)
	if depth > 16 then
		return "Deep"
	end
	local theta = math.atan2(z, x)
	if math.cos(theta) > 0.45 and depth < 12 and IslandLayout.inland(x, z) < 0 then
		return "Flats"
	end
	return "Reef"
end

return IslandLayout
