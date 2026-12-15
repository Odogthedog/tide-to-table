-- Trees, plants and small natural details, built from parts.
-- Every function takes the ground point to stand on and a Random.

local CollectionService = game:GetService("CollectionService")

local Assets = require(script.Parent.Assets)
local Builder = require(script.Parent.Builder)

local Flora = {}

local M = Enum.Material
local rad = math.rad

local LEAF_GREENS = {
	Color3.fromRGB(62, 120, 52),
	Color3.fromRGB(74, 138, 58),
	Color3.fromRGB(88, 150, 64),
	Color3.fromRGB(56, 108, 50),
	Color3.fromRGB(98, 160, 70),
}

local function pick(rng: Random, list)
	return list[rng:NextInteger(1, #list)]
end

local function vary(c: Color3, rng: Random, amount: number): Color3
	local k = 1 + rng:NextNumber(-amount, amount)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

-- Marks a plant so clients sway it in the wind. Parts bend more the higher
-- they are above `base` (up to `height`), so trunks stay put and tips move.
--   amp    degrees at the top
--   speed  sway cycles per second, roughly
function Flora.sway(model: Model, base: Vector3, amp: number, speed: number, height: number)
	model.WorldPivot = CFrame.new(base)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("SwayAmp", amp)
	model:SetAttribute("SwaySpeed", speed)
	model:SetAttribute("SwayHeight", height)
	CollectionService:AddTag(model, "Sway")
	return model
end

-- Uses a mesh from the imported asset pack when there is one. `stiffness`
-- maps each piece kind to how much of the sway it takes (0 = none, 1 = full).
local function meshVariant(prefix: string, parent: Instance, ground: Vector3, rng: Random, scale: number, style, amp: number, speed: number, stiffness: { [string]: number }): Model?
	local names = Assets.list(prefix)
	if #names == 0 then
		return nil
	end
	local name = names[rng:NextInteger(1, #names)]
	local cf = CFrame.new(ground) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local model = Assets.place(name, parent, cf, scale, style)
	if not model then
		return nil
	end
	local height = 1
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			height = math.max(height, part.Position.Y + part.Size.Y / 2 - ground.Y)
			local kind = string.match(part.Name, "_(%w+)$")
			part:SetAttribute("SwayK", stiffness[kind or ""] or 1)
		end
	end
	return Flora.sway(model, ground, amp, speed, height)
end

-- Coconut palm with a curved, ringed trunk and drooping fronds.
function Flora.Palm(parent: Instance, ground: Vector3, rng: Random, scale: number?)
	local s = scale or rng:NextNumber(0.85, 1.25)
	local mesh = meshVariant("Palm", parent, ground - Vector3.new(0, 0.6, 0), rng, s, {
		Trunk = { color = vary(Color3.fromRGB(140, 112, 82), rng, 0.08), material = M.Wood, collide = true },
		Fronds = { color = vary(pick(rng, LEAF_GREENS), rng, 0.08), material = M.Grass },
		Coconuts = { color = Color3.fromRGB(110, 86, 52), material = M.Wood },
	}, 1.6, 0.55, { Trunk = 0.3, Coconuts = 0.9, Fronds = 1 })
	if mesh then
		return mesh
	end
	local model = Builder.model("Palm", parent)
	local segments = 9
	local height = 22 * s
	local segLen = height / segments
	local lean = rng:NextNumber(4, 11)
	local cf = CFrame.new(ground + Vector3.new(0, -1.2, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local barkA = Color3.fromRGB(150, 118, 84)
	local barkB = Color3.fromRGB(122, 94, 66)
	for i = 1, segments do
		cf = cf * CFrame.Angles(rad(lean * (0.4 + i / segments) / segments * 2), 0, 0)
		local mid = cf * CFrame.new(0, segLen / 2, 0)
		local d = (1.6 - i * 0.07) * s
		Builder.cylinderY(model, mid, segLen + 0.25, d, (i % 2 == 0) and barkA or barkB, M.Wood)
		-- trunk ring
		Builder.cylinderY(model, cf * CFrame.new(0, segLen, 0), 0.25, d + 0.18, barkB, M.Wood)
		cf = cf * CFrame.new(0, segLen, 0)
	end
	local top = cf.Position
	local fronds = rng:NextInteger(9, 12)
	local tipColor = Color3.fromRGB(150, 170, 80)
	for f = 1, fronds do
		local yaw = (f / fronds) * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local upper = f % 3 == 0 -- a few young fronds point up
		local leaf = CFrame.new(top) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(upper and rng:NextNumber(35, 55) or rng:NextNumber(5, 25)), 0, 0)
		local color = vary(pick(rng, LEAF_GREENS), rng, 0.08)
		local widths = { 1.6, 2.6, 2.2, 1.4, 0.6 }
		for k = 1, #widths do
			local len = 2.7 * s
			leaf = leaf * CFrame.Angles(rad(-9 - k * 5), 0, rad(rng:NextNumber(-3, 3)))
			local c = color:Lerp(tipColor, (k - 1) / 6)
			Builder.part(model, leaf * CFrame.new(0, 0, -len / 2), Vector3.new(widths[k] * s, 0.12, len), c, M.Grass, { CastShadow = true, CanCollide = false })
			leaf = leaf * CFrame.new(0, 0, -len + 0.15)
		end
	end
	-- old brown fronds hanging under the crown
	for _ = 1, rng:NextInteger(1, 3) do
		local yaw = rng:NextNumber(0, math.pi * 2)
		local dead = CFrame.new(top - Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(-70), 0, 0)
		Builder.part(model, dead * CFrame.new(0, 0, -3 * s), Vector3.new(1.2 * s, 0.1, 6 * s), Color3.fromRGB(150, 120, 75), M.Grass, { CanCollide = false })
	end
	for c = 1, rng:NextInteger(3, 6) do
		local a = c * 1.7
		Builder.part(model, CFrame.new(top + Vector3.new(math.cos(a) * 0.75, -0.8 - (c % 2) * 0.4, math.sin(a) * 0.75)), Vector3.new(0.95, 1.05, 0.95) * s, (c % 3 == 0) and Color3.fromRGB(120, 140, 60) or Color3.fromRGB(96, 74, 44), M.Wood, { Shape = Enum.PartType.Ball, CanCollide = false })
	end
	Flora.sway(model, ground, 2.2, 0.55, height + 4 * s)
	return model
end

-- Broad tropical tree: forked trunk with clustered leafy canopy.
function Flora.Broadleaf(parent: Instance, ground: Vector3, rng: Random, scale: number?)
	local s = scale or rng:NextNumber(0.8, 1.3)
	local mesh = meshVariant("Broadleaf", parent, ground - Vector3.new(0, 0.8, 0), rng, s, {
		Trunk = { color = vary(Color3.fromRGB(105, 82, 62), rng, 0.1), material = M.Wood, collide = true },
		Leaves = { color = vary(pick(rng, LEAF_GREENS), rng, 0.1), material = M.Grass },
	}, 1.1, 0.4, { Trunk = 0.2, Leaves = 1 })
	if mesh then
		return mesh
	end
	local model = Builder.model("Tree", parent)
	local bark = vary(Color3.fromRGB(105, 82, 62), rng, 0.1)
	local trunkH = 11 * s
	local base = CFrame.new(ground + Vector3.new(0, -1, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local tilt = CFrame.Angles(rad(rng:NextNumber(-6, 6)), 0, rad(rng:NextNumber(-6, 6)))
	local trunkTop = base * tilt * CFrame.new(0, trunkH, 0)
	Builder.cylinderY(model, base * tilt * CFrame.new(0, trunkH / 2, 0), trunkH, 1.9 * s, bark, M.Wood)
	-- root flare
	Builder.cylinderY(model, base * CFrame.new(0, 0.8, 0), 1.6, 2.8 * s, bark, M.Wood)

	local canopyCentres = { trunkTop.Position + Vector3.new(0, 4 * s, 0) }
	for b = 1, rng:NextInteger(3, 4) do
		local yaw = b * (math.pi * 2 / 3.5) + rng:NextNumber(-0.4, 0.4)
		local dir = CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(-rng:NextNumber(35, 55)), 0, 0)
		local len = rng:NextNumber(6, 9) * s
		local startCf = trunkTop * CFrame.new(0, -rng:NextNumber(0, 2.5), 0)
		local tip = (CFrame.new(startCf.Position) * dir * CFrame.new(0, 0, -len)).Position
		Builder.between(model, startCf.Position, tip, 0.9 * s, bark, M.Wood)
		table.insert(canopyCentres, tip + Vector3.new(0, 1.5 * s, 0))
	end
	local leafBase = vary(pick(rng, LEAF_GREENS), rng, 0.08)
	for _, c in canopyCentres do
		for _ = 1, rng:NextInteger(2, 3) do
			local size = rng:NextNumber(6.5, 10) * s
			local off = Vector3.new(rng:NextNumber(-2.5, 2.5), rng:NextNumber(-1, 2), rng:NextNumber(-2.5, 2.5)) * s
			-- sunlit tops are lighter and yellower, the underside darker
			local lift = math.clamp((off.Y + 1) / 3, 0, 1)
			local color = leafBase:Lerp(Color3.fromRGB(40, 70, 35), 0.25):Lerp(Color3.fromRGB(140, 175, 80), lift * 0.35)
			Builder.part(model, CFrame.new(c + off) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Vector3.new(size, size * 0.8, size), vary(color, rng, 0.05), M.Grass, { Shape = Enum.PartType.Ball, CanCollide = false })
		end
	end
	Flora.sway(model, ground, 1.3, 0.4, trunkH + 10 * s)
	return model
end

-- Giant kapok tree with buttress roots and a wide, high canopy.
function Flora.Kapok(parent: Instance, ground: Vector3, rng: Random, scale: number?)
	local s = scale or rng:NextNumber(0.9, 1.2)
	local mesh = meshVariant("Kapok", parent, ground - Vector3.new(0, 1, 0), rng, s, {
		Trunk = { color = Color3.fromRGB(150, 140, 125), material = M.Wood, collide = true },
		Leaves = { color = vary(pick(rng, LEAF_GREENS), rng, 0.08), material = M.Grass },
	}, 0.7, 0.3, { Trunk = 0.1, Leaves = 1 })
	if mesh then
		return mesh
	end
	local model = Builder.model("Kapok", parent)
	local bark = Color3.fromRGB(150, 140, 125)
	local h = 30 * s
	local base = CFrame.new(ground + Vector3.new(0, -1.5, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	Builder.cylinderY(model, base * CFrame.new(0, h / 2, 0), h, 3.6 * s, bark, M.Wood)
	for r = 1, 5 do
		local yaw = r * (math.pi * 2 / 5)
		Builder.wedge(model, base * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 3 * s, -2.8 * s), Vector3.new(0.9 * s, 6 * s, 4 * s), bark, M.Wood)
	end
	local top = base * CFrame.new(0, h, 0)
	for b = 1, 5 do
		local yaw = b * (math.pi * 2 / 5) + rng:NextNumber(-0.3, 0.3)
		local dir = CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(-70), 0, 0)
		local tip = (CFrame.new(top.Position) * dir * CFrame.new(0, 0, -12 * s)).Position
		Builder.between(model, top.Position, tip, 1.4 * s, bark, M.Wood)
		for _ = 1, 3 do
			local size = rng:NextNumber(9, 14) * s
			local off = Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(0, 3), rng:NextNumber(-3, 3)) * s
			Builder.part(model, CFrame.new(tip + off), Vector3.new(size, size, size), vary(pick(rng, LEAF_GREENS), rng, 0.08), M.Grass, { Shape = Enum.PartType.Ball })
		end
	end
	-- hanging vines
	for _ = 1, 4 do
		local off = Vector3.new(rng:NextNumber(-8, 8), 0, rng:NextNumber(-8, 8)) * s
		local len = rng:NextNumber(8, 14) * s
		Builder.part(model, CFrame.new(top.Position + off - Vector3.new(0, len / 2, 0)), Vector3.new(0.2, len, 0.2), Color3.fromRGB(70, 110, 50), M.Grass, { CanCollide = false })
	end
	Flora.sway(model, ground, 0.8, 0.3, h + 14 * s)
	return model
end

function Flora.Bush(parent: Instance, ground: Vector3, rng: Random, flowering: boolean?)
	local green = vary(pick(rng, LEAF_GREENS), rng, 0.15)
	local mesh = meshVariant("Bush", parent, ground - Vector3.new(0, 0.3, 0), rng, rng:NextNumber(0.7, 1.15), {
		Leaves = { color = green, material = M.Grass },
	}, 3, 0.7, { Leaves = 1 })
	if mesh then
		if flowering then
			local bloom = pick(rng, { Color3.fromRGB(240, 80, 110), Color3.fromRGB(250, 200, 70), Color3.fromRGB(245, 245, 245), Color3.fromRGB(230, 110, 200) })
			for _ = 1, rng:NextInteger(6, 10) do
				local off = Vector3.new(rng:NextNumber(-2.2, 2.2), rng:NextNumber(1.4, 3), rng:NextNumber(-2.2, 2.2))
				Builder.part(mesh, CFrame.new(ground + off), Vector3.new(0.5, 0.5, 0.5), bloom, M.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false, CastShadow = false })
			end
		end
		return mesh
	end
	local model = Builder.model("Bush", parent)
	for _ = 1, rng:NextInteger(3, 5) do
		local size = rng:NextNumber(2.4, 4.6)
		local off = Vector3.new(rng:NextNumber(-1.8, 1.8), size * 0.25, rng:NextNumber(-1.8, 1.8))
		Builder.part(model, CFrame.new(ground + off), Vector3.new(size, size, size), vary(green, rng, 0.06), M.Grass, { Shape = Enum.PartType.Ball, CanCollide = false })
	end
	if flowering then
		local bloom = pick(rng, { Color3.fromRGB(240, 80, 110), Color3.fromRGB(250, 200, 70), Color3.fromRGB(245, 245, 245), Color3.fromRGB(230, 110, 200) })
		for _ = 1, rng:NextInteger(5, 9) do
			local off = Vector3.new(rng:NextNumber(-2.2, 2.2), rng:NextNumber(1.4, 3), rng:NextNumber(-2.2, 2.2))
			Builder.part(model, CFrame.new(ground + off), Vector3.new(0.5, 0.5, 0.5), bloom, M.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false, CastShadow = false })
		end
	end
	Flora.sway(model, ground, 3, 0.7, 4)
	return model
end

function Flora.Fern(parent: Instance, ground: Vector3, rng: Random)
	local model = Builder.model("Fern", parent)
	local green = vary(Color3.fromRGB(70, 130, 60), rng, 0.12)
	local n = rng:NextInteger(6, 9)
	for i = 1, n do
		local yaw = i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local len = rng:NextNumber(2.5, 4)
		local cf = CFrame.new(ground + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(rng:NextNumber(25, 45)), 0, 0) * CFrame.new(0, 0, -len / 2)
		Builder.part(model, cf, Vector3.new(0.7, 0.1, len), green, M.Grass, { CanCollide = false, CastShadow = false })
	end
	Flora.sway(model, ground, 6, 0.8, 3)
	return model
end

function Flora.Flowers(parent: Instance, ground: Vector3, rng: Random)
	local model = Builder.model("Flowers", parent)
	local color = pick(rng, { Color3.fromRGB(250, 220, 80), Color3.fromRGB(245, 120, 150), Color3.fromRGB(250, 250, 250), Color3.fromRGB(170, 120, 230), Color3.fromRGB(250, 150, 60) })
	for _ = 1, rng:NextInteger(5, 9) do
		local p = ground + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2))
		local h = rng:NextNumber(0.8, 1.6)
		Builder.part(model, CFrame.new(p + Vector3.new(0, h / 2, 0)), Vector3.new(0.1, h, 0.1), Color3.fromRGB(80, 140, 60), M.Grass, { CanCollide = false, CastShadow = false })
		Builder.part(model, CFrame.new(p + Vector3.new(0, h, 0)), Vector3.new(0.45, 0.45, 0.45), color, M.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false, CastShadow = false })
	end
	Flora.sway(model, ground, 9, 1.1, 1.6)
	return model
end

function Flora.Reeds(parent: Instance, ground: Vector3, rng: Random)
	local model = Builder.model("Reeds", parent)
	for _ = 1, rng:NextInteger(6, 11) do
		local p = ground + Vector3.new(rng:NextNumber(-1.6, 1.6), 0, rng:NextNumber(-1.6, 1.6))
		local h = rng:NextNumber(3, 5.5)
		local tilt = CFrame.Angles(rad(rng:NextNumber(-8, 8)), 0, rad(rng:NextNumber(-8, 8)))
		local cf = CFrame.new(p) * tilt
		Builder.part(model, cf * CFrame.new(0, h / 2 - 0.5, 0), Vector3.new(0.14, h, 0.14), Color3.fromRGB(110, 140, 70), M.Grass, { CanCollide = false, CastShadow = false })
		if rng:NextNumber() > 0.4 then
			Builder.cylinderY(model, cf * CFrame.new(0, h - 0.4, 0), 0.9, 0.32, Color3.fromRGB(105, 70, 45), M.Fabric, { CanCollide = false })
		end
	end
	Flora.sway(model, ground, 8, 0.9, 5)
	return model
end

function Flora.LilyPad(parent: Instance, surface: Vector3, rng: Random)
	local model = Builder.model("LilyPad", parent)
	local d = rng:NextNumber(1.6, 3)
	Builder.cylinderY(model, CFrame.new(surface + Vector3.new(0, 0.05, 0)), 0.1, d, Color3.fromRGB(70, 140, 60), M.Grass, { CanCollide = false, CastShadow = false })
	if rng:NextNumber() > 0.6 then
		Builder.part(model, CFrame.new(surface + Vector3.new(0, 0.35, 0)), Vector3.new(0.6, 0.6, 0.6), Color3.fromRGB(245, 170, 200), M.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false })
	end
	return model
end

function Flora.Driftwood(parent: Instance, ground: Vector3, rng: Random)
	local model = Builder.model("Driftwood", parent)
	local color = Color3.fromRGB(176, 165, 150)
	local len = rng:NextNumber(5, 10)
	local cf = CFrame.new(ground + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), rad(rng:NextNumber(-6, 6)))
	Builder.cylinderZ(model, cf, len, rng:NextNumber(0.6, 1.1), color, M.Wood)
	Builder.between(model, (cf * CFrame.new(0, 0, -len * 0.25)).Position, (cf * CFrame.new(1.6, 0.6, -len * 0.45)).Position, 0.35, color, M.Wood)
	return model
end

function Flora.Log(parent: Instance, ground: Vector3, rng: Random)
	local model = Builder.model("Log", parent)
	local len = rng:NextNumber(8, 14)
	local d = rng:NextNumber(1.4, 2.2)
	local cf = CFrame.new(ground + Vector3.new(0, d * 0.35, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	Builder.cylinderZ(model, cf, len, d, Color3.fromRGB(95, 74, 55), M.Wood)
	Builder.part(model, cf * CFrame.new(0, d * 0.42, 0), Vector3.new(d * 0.7, 0.15, len * 0.6), Color3.fromRGB(80, 125, 60), M.Grass, { CanCollide = false })
	return model
end

function Flora.Rocks(parent: Instance, ground: Vector3, rng: Random)
	local names = Assets.list("Rock")
	if #names > 0 then
		local model = Builder.model("Rocks", parent)
		for _ = 1, rng:NextInteger(1, 3) do
			local at = ground + Vector3.new(rng:NextNumber(-2, 2), -0.4, rng:NextNumber(-2, 2))
			local cf = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
			local rock = Assets.place(names[rng:NextInteger(1, #names)], model, cf, rng:NextNumber(0.35, 0.9), {
				Rock = { color = vary(Color3.fromRGB(125, 120, 112), rng, 0.12), material = M.Slate, collide = true },
			})
			if rock then
				rock.Parent = model
			end
		end
		return model
	end
	local model = Builder.model("Rocks", parent)
	for _ = 1, rng:NextInteger(2, 4) do
		local size = Vector3.new(rng:NextNumber(1, 3), rng:NextNumber(0.8, 2), rng:NextNumber(1, 3))
		local cf = CFrame.new(ground + Vector3.new(rng:NextNumber(-2, 2), size.Y * 0.25, rng:NextNumber(-2, 2)))
			* CFrame.Angles(rng:NextNumber(0, 0.6), rng:NextNumber(0, math.pi), rng:NextNumber(0, 0.6))
		Builder.part(model, cf, size, vary(Color3.fromRGB(125, 120, 112), rng, 0.12), M.Rock)
	end
	return model
end

---------------------------------------------------------------------------
-- More plants
---------------------------------------------------------------------------

-- Sea oats and dune grass on the beach.
function Flora.BeachGrass(parent: Instance, ground: Vector3, rng: Random)
	local model = Builder.model("BeachGrass", parent)
	local base = Color3.fromRGB(170, 170, 100)
	for i = 1, rng:NextInteger(7, 11) do
		local yaw = rng:NextNumber(0, math.pi * 2)
		local h = rng:NextNumber(1.6, 3.2)
		local p = ground + Vector3.new(rng:NextNumber(-0.8, 0.8), 0, rng:NextNumber(-0.8, 0.8))
		local cf = CFrame.new(p) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(rng:NextNumber(8, 30)), 0, 0)
		Builder.part(model, cf * CFrame.new(0, h / 2, 0), Vector3.new(0.3, h, 0.06), vary(base, rng, 0.15), M.Grass, { CanCollide = false, CastShadow = false })
		if i % 3 == 0 then
			Builder.part(model, cf * CFrame.new(0, h + 0.3, 0), Vector3.new(0.22, 0.8, 0.12), Color3.fromRGB(200, 180, 120), M.Fabric, { CanCollide = false, CastShadow = false })
		end
	end
	return Flora.sway(model, ground, 10, 1.2, 3)
end

-- Banana plant: a soft trunk with huge, drooping, torn paddle leaves.
function Flora.Banana(parent: Instance, ground: Vector3, rng: Random)
	local mesh = meshVariant("Banana", parent, ground - Vector3.new(0, 0.3, 0), rng, rng:NextNumber(0.85, 1.2), {
		Trunk = { color = Color3.fromRGB(110, 125, 70), material = M.Wood, collide = true },
		Leaves = { color = vary(Color3.fromRGB(95, 160, 70), rng, 0.08), material = M.Grass },
	}, 4, 0.6, { Trunk = 0.3, Leaves = 1 })
	if mesh then
		return mesh
	end
	local model = Builder.model("Banana", parent)
	local s = rng:NextNumber(0.85, 1.2)
	local h = 7 * s
	local stem = Color3.fromRGB(110, 125, 70)
	Builder.cylinderY(model, CFrame.new(ground + Vector3.new(0, h / 2 - 0.4, 0)), h, 1.1 * s, stem, M.Wood)
	local top = ground + Vector3.new(0, h - 0.4, 0)
	local leafColor = vary(Color3.fromRGB(95, 160, 70), rng, 0.08)
	for k = 1, rng:NextInteger(6, 8) do
		local yaw = k * 1.05 + rng:NextNumber(-0.2, 0.2)
		local cf = CFrame.new(top) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(rng:NextNumber(20, 45)), 0, 0)
		local len = rng:NextNumber(5, 7.5) * s
		-- midrib, then two halves of the blade angled into a shallow V
		Builder.part(model, cf * CFrame.new(0, 0, -len / 2), Vector3.new(0.15, 0.15, len), Color3.fromRGB(150, 170, 90), M.Grass, { CanCollide = false })
		local droop = cf * CFrame.new(0, 0, -len * 0.55) * CFrame.Angles(rad(-18), 0, 0)
		for _, side in { -1, 1 } do
			local torn = rng:NextNumber() > 0.6
			local w = (torn and 0.9 or 1.2) * s
			Builder.part(model, droop * CFrame.new(side * w / 2, -0.1, 0) * CFrame.Angles(0, 0, rad(side * -12)), Vector3.new(w, 0.08, len * 0.95), (side < 0) and leafColor or leafColor:Lerp(Color3.new(0, 0, 0), 0.12), M.Grass, { CanCollide = false })
		end
	end
	if rng:NextNumber() > 0.6 then
		Builder.part(model, CFrame.new(top + Vector3.new(0.6, -1.4, 0)), Vector3.new(1, 1.6, 1), Color3.fromRGB(120, 160, 60), M.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false })
	end
	return Flora.sway(model, ground, 4, 0.6, h + 3)
end

-- Monstera / elephant ear: big glossy leaves on long stems, for the forest floor.
function Flora.Monstera(parent: Instance, ground: Vector3, rng: Random)
	local model = Builder.model("Monstera", parent)
	local green = vary(Color3.fromRGB(45, 105, 50), rng, 0.1)
	for _ = 1, rng:NextInteger(5, 7) do
		local yaw = rng:NextNumber(0, math.pi * 2)
		local stemLen = rng:NextNumber(2, 3.6)
		local tip = ground + (CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(rng:NextNumber(30, 55)), 0, 0)).UpVector * stemLen
		Builder.between(model, ground, tip, 0.14, Color3.fromRGB(80, 130, 60), M.Grass, { CanCollide = false, CastShadow = false })
		local size = rng:NextNumber(1.8, 2.8)
		local leafCf = CFrame.lookAt(tip, tip + Vector3.new(math.cos(yaw), 0, math.sin(yaw))) * CFrame.Angles(rad(-25), 0, 0) * CFrame.new(0, 0, -size * 0.4)
		Builder.part(model, leafCf, Vector3.new(size, 0.1, size * 1.2), green, M.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false, Reflectance = 0.05 })
	end
	return Flora.sway(model, ground, 5, 0.7, 3.5)
end

---------------------------------------------------------------------------
-- Underwater
---------------------------------------------------------------------------

local CORAL_COLORS = {
	Color3.fromRGB(225, 120, 140), -- pink
	Color3.fromRGB(240, 145, 80), -- orange
	Color3.fromRGB(150, 95, 175), -- purple
	Color3.fromRGB(225, 200, 95), -- yellow
	Color3.fromRGB(200, 170, 125), -- tan
	Color3.fromRGB(110, 170, 150), -- green
}

-- Giant kelp: tall swaying strands with little floats, reaching for the light.
function Flora.Kelp(parent: Instance, ground: Vector3, rng: Random, surfaceY: number)
	local model = Builder.model("Kelp", parent)
	local maxH = math.max(4, surfaceY - ground.Y - 1.5)
	local tallest = 0
	for _ = 1, rng:NextInteger(3, 5) do
		local h = math.min(maxH, rng:NextNumber(8, 26))
		tallest = math.max(tallest, h)
		local p = ground + Vector3.new(rng:NextNumber(-2, 2), -0.3, rng:NextNumber(-2, 2))
		local cf = CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		local segs = 3
		local seg = h / segs
		local color = vary(Color3.fromRGB(105, 100, 40), rng, 0.15)
		for k = 1, segs do
			cf = cf * CFrame.Angles(rad(rng:NextNumber(-8, 8)), rad(rng:NextNumber(-30, 30)), rad(rng:NextNumber(-8, 8)))
			Builder.part(model, cf * CFrame.new(0, seg / 2, 0), Vector3.new(1.1, seg + 0.2, 0.08), color:Lerp(Color3.fromRGB(150, 140, 60), k / 4), M.Grass, { CanCollide = false, CastShadow = false })
			cf = cf * CFrame.new(0, seg, 0)
		end
		Builder.part(model, cf, Vector3.new(0.5, 0.7, 0.5), Color3.fromRGB(130, 120, 50), M.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false, CastShadow = false })
	end
	return Flora.sway(model, ground, 9, 0.35, tallest)
end

-- Seagrass tufts for the lagoon floor.
function Flora.Seagrass(parent: Instance, ground: Vector3, rng: Random)
	local model = Builder.model("Seagrass", parent)
	local color = vary(Color3.fromRGB(80, 130, 60), rng, 0.12)
	for _ = 1, rng:NextInteger(6, 10) do
		local h = rng:NextNumber(1.2, 2.6)
		local p = ground + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))
		local cf = CFrame.new(p) * CFrame.Angles(rad(rng:NextNumber(-15, 15)), rng:NextNumber(0, 3), rad(rng:NextNumber(-15, 15)))
		Builder.part(model, cf * CFrame.new(0, h / 2, 0), Vector3.new(0.25, h, 0.05), color, M.Grass, { CanCollide = false, CastShadow = false })
	end
	return Flora.sway(model, ground, 12, 0.5, 2.6)
end

-- A coral head: a few pieces of brain, branching, table, tube and fan coral.
function Flora.Coral(parent: Instance, ground: Vector3, rng: Random, scale: number?)
	local model = Builder.model("Coral", parent)
	local s = scale or rng:NextNumber(0.8, 1.4)
	local hasFan = false
	for _ = 1, rng:NextInteger(3, 5) do
		local p = ground + Vector3.new(rng:NextNumber(-3, 3), -0.2, rng:NextNumber(-3, 3)) * s
		local color = vary(pick(rng, CORAL_COLORS), rng, 0.1)
		local kind = rng:NextInteger(1, 6)
		if kind == 1 then
			-- brain coral
			local d = rng:NextNumber(1.8, 3.4) * s
			Builder.part(model, CFrame.new(p), Vector3.new(d, d * 0.65, d), color:Lerp(Color3.fromRGB(200, 180, 120), 0.5), M.Slate, { Shape = Enum.PartType.Ball })
		elseif kind == 2 then
			-- branching (staghorn)
			for _ = 1, rng:NextInteger(4, 6) do
				local tip = p + Vector3.new(rng:NextNumber(-1.4, 1.4), rng:NextNumber(1.2, 2.6), rng:NextNumber(-1.4, 1.4)) * s
				Builder.between(model, p, tip, 0.32 * s, color, M.Pebble, { CanCollide = false })
				Builder.part(model, CFrame.new(tip), Vector3.new(0.36, 0.36, 0.36) * s, color:Lerp(Color3.new(1, 1, 1), 0.3), M.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false, CastShadow = false })
			end
		elseif kind == 3 then
			-- table coral
			Builder.cylinderY(model, CFrame.new(p + Vector3.new(0, 0.6 * s, 0)), 1.2 * s, 0.6 * s, color, M.Pebble)
			Builder.cylinderY(model, CFrame.new(p + Vector3.new(0, 1.3 * s, 0)), 0.3 * s, rng:NextNumber(3, 4.5) * s, color, M.Pebble)
		elseif kind == 4 then
			-- tube sponges
			for _ = 1, rng:NextInteger(2, 4) do
				local h = rng:NextNumber(1.2, 2.8) * s
				local q = p + Vector3.new(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-0.6, 0.6))
				Builder.cylinderY(model, CFrame.new(q + Vector3.new(0, h / 2, 0)), h, 0.6 * s, color, M.Fabric)
				Builder.cylinderY(model, CFrame.new(q + Vector3.new(0, h + 0.02, 0)), 0.05, 0.4 * s, Color3.fromRGB(30, 20, 25), M.SmoothPlastic, { CanCollide = false })
			end
		elseif kind == 5 and not hasFan then
			-- sea fan (sways)
			hasFan = true
			local w = rng:NextNumber(2.2, 3.4) * s
			local fan = Builder.model("SeaFan", model)
			Builder.part(fan, CFrame.new(p + Vector3.new(0, w / 2, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), Vector3.new(w, w * 0.9, 0.08), Color3.fromRGB(150, 70, 160), M.Fabric, { Shape = Enum.PartType.Ball, CanCollide = false, CastShadow = false })
			Flora.sway(fan, p, 7, 0.5, w)
		else
			-- sea anemone
			Builder.cylinderY(model, CFrame.new(p + Vector3.new(0, 0.3, 0)), 0.6, 0.9 * s, Color3.fromRGB(200, 90, 80), M.SmoothPlastic)
			for k = 1, 6 do
				local a = k / 6 * math.pi * 2
				local tip = p + Vector3.new(math.cos(a) * 0.7, 1.2, math.sin(a) * 0.7) * s
				Builder.between(model, p + Vector3.new(0, 0.5, 0), tip, 0.14, Color3.fromRGB(240, 170, 120), M.SmoothPlastic, { CanCollide = false, CastShadow = false })
			end
		end
	end
	return model
end

return Flora
