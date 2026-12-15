-- Trees, plants and small natural details, built from parts.
-- Every function takes the ground point to stand on and a Random.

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

-- Coconut palm with a curved, ringed trunk and drooping fronds.
function Flora.Palm(parent: Instance, ground: Vector3, rng: Random, scale: number?)
	local s = scale or rng:NextNumber(0.85, 1.25)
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
	local fronds = rng:NextInteger(8, 10)
	for f = 1, fronds do
		local yaw = (f / fronds) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local leaf = CFrame.new(top) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(rng:NextNumber(10, 30)), 0, 0)
		local color = vary(pick(rng, LEAF_GREENS), rng, 0.08)
		local widths = { 2.4, 1.9, 1.1 }
		for k = 1, 3 do
			local len = 3.6 * s
			leaf = leaf * CFrame.Angles(rad(-14 - k * 6), 0, 0)
			Builder.part(model, leaf * CFrame.new(0, 0, -len / 2), Vector3.new(widths[k] * s, 0.16, len), color, M.Grass, { CastShadow = true })
			leaf = leaf * CFrame.new(0, 0, -len + 0.2)
		end
	end
	for c = 1, rng:NextInteger(2, 4) do
		local a = c * 2.1
		Builder.part(model, CFrame.new(top + Vector3.new(math.cos(a) * 0.7, -0.7, math.sin(a) * 0.7)), Vector3.new(0.9, 0.9, 0.9) * s, Color3.fromRGB(96, 74, 44), M.Wood, { Shape = Enum.PartType.Ball })
	end
	return model
end

-- Broad tropical tree: forked trunk with clustered leafy canopy.
function Flora.Broadleaf(parent: Instance, ground: Vector3, rng: Random, scale: number?)
	local s = scale or rng:NextNumber(0.8, 1.3)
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
	for _, c in canopyCentres do
		for _ = 1, rng:NextInteger(2, 3) do
			local size = rng:NextNumber(6.5, 10) * s
			local off = Vector3.new(rng:NextNumber(-2.5, 2.5), rng:NextNumber(-1, 2), rng:NextNumber(-2.5, 2.5)) * s
			Builder.part(model, CFrame.new(c + off), Vector3.new(size, size, size), vary(pick(rng, LEAF_GREENS), rng, 0.08), M.Grass, { Shape = Enum.PartType.Ball })
		end
	end
	return model
end

-- Giant kapok tree with buttress roots and a wide, high canopy.
function Flora.Kapok(parent: Instance, ground: Vector3, rng: Random, scale: number?)
	local s = scale or rng:NextNumber(0.9, 1.2)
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
	return model
end

function Flora.Bush(parent: Instance, ground: Vector3, rng: Random, flowering: boolean?)
	local model = Builder.model("Bush", parent)
	local green = vary(pick(rng, LEAF_GREENS), rng, 0.15)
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
	local model = Builder.model("Rocks", parent)
	for _ = 1, rng:NextInteger(2, 4) do
		local size = Vector3.new(rng:NextNumber(1, 3), rng:NextNumber(0.8, 2), rng:NextNumber(1, 3))
		local cf = CFrame.new(ground + Vector3.new(rng:NextNumber(-2, 2), size.Y * 0.25, rng:NextNumber(-2, 2)))
			* CFrame.Angles(rng:NextNumber(0, 0.6), rng:NextNumber(0, math.pi), rng:NextNumber(0, 0.6))
		Builder.part(model, cf, size, vary(Color3.fromRGB(125, 120, 112), rng, 0.12), M.Rock)
	end
	return model
end

return Flora
