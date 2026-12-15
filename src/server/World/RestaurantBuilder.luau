-- The player's restaurant, life size, in three tiers:
--   1 The Salty Shack       a stilted beach shack with a serving window
--   2 Salty's Beach Grill   a sided building with a porch deck, bar and kitchen
--   3 Salty's Seafood House glass-front dining room and a pier over the water
-- Colours come from the player's customization (walls, trim, roof, accent).
--
-- Local space: origin on the ground at the middle of the site, -Z faces the sea.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.IslandLayout)
local Builder = require(script.Parent.Builder)
local Flora = require(script.Parent.Flora)

local RestaurantBuilder = {}

local M = Enum.Material
local rad = math.rad
local P = Builder.part
local Assets = require(script.Parent.Assets)

local WOOD = Color3.fromRGB(160, 118, 80)
local WOOD_DARK = Color3.fromRGB(102, 76, 54)
local STEEL = Color3.fromRGB(190, 192, 196)
local DARK_METAL = Color3.fromRGB(45, 46, 50)
local WARM = Color3.fromRGB(255, 196, 120)
local STONE = Color3.fromRGB(150, 145, 136)
local SIGN_FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")

type Colors = { Walls: Color3, Trim: Color3, Roof: Color3, Accent: Color3 }

---------------------------------------------------------------------------
-- Furniture and details
---------------------------------------------------------------------------

local function stringLights(parent: Instance, a: Vector3, b: Vector3, bulbs: number, sag: number)
	local prev = a
	for i = 1, bulbs do
		local t = i / (bulbs + 1)
		local p = a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * sag, 0)
		Builder.between(parent, prev, p, 0.08, Color3.fromRGB(30, 30, 30), M.SmoothPlastic, { CanCollide = false, CastShadow = false })
		local bulb = P(parent, CFrame.new(p - Vector3.new(0, 0.3, 0)), Vector3.new(0.45, 0.45, 0.45), Color3.fromRGB(255, 220, 150), M.Glass, { Shape = Enum.PartType.Ball, CanCollide = false, CastShadow = false })
		if i % 3 == 0 then
			Builder.nightLight(bulb, WARM, 10, 0.7)
		else
			Builder.nightLight(bulb, WARM, 0.1, 0)
		end
		bulb.Material = M.Glass
		prev = p
	end
	Builder.between(parent, prev, b, 0.08, Color3.fromRGB(30, 30, 30), M.SmoothPlastic, { CanCollide = false, CastShadow = false })
end

local function picnicTable(parent: Instance, cf: CFrame)
	local m = Builder.model("PicnicTable", parent)
	P(m, cf * CFrame.new(0, 2.6, 0), Vector3.new(6, 0.3, 2.6), WOOD, M.WoodPlanks)
	for _, z in { -2.1, 2.1 } do
		P(m, cf * CFrame.new(0, 1.5, z), Vector3.new(6, 0.25, 1), WOOD, M.WoodPlanks)
	end
	for _, x in { -2.3, 2.3 } do
		P(m, cf * CFrame.new(x, 1.3, 0) * CFrame.Angles(rad(28), 0, 0), Vector3.new(0.3, 3, 0.3), WOOD_DARK, M.Wood)
		P(m, cf * CFrame.new(x, 1.3, 0) * CFrame.Angles(rad(-28), 0, 0), Vector3.new(0.3, 3, 0.3), WOOD_DARK, M.Wood)
		P(m, cf * CFrame.new(x, 1.35, 0), Vector3.new(0.3, 0.25, 5), WOOD_DARK, M.Wood)
	end
end

local function chair(parent: Instance, cf: CFrame, color: Color3)
	P(parent, cf * CFrame.new(0, 1.6, 0), Vector3.new(1.6, 0.2, 1.6), color, M.Wood)
	P(parent, cf * CFrame.new(0, 2.7, 0.75), Vector3.new(1.6, 2, 0.2), color, M.Wood)
	for _, x in { -0.65, 0.65 } do
		for _, z in { -0.65, 0.65 } do
			P(parent, cf * CFrame.new(x, 0.8, z), Vector3.new(0.18, 1.6, 0.18), DARK_METAL, M.Metal)
		end
	end
end

local function cafeTable(parent: Instance, cf: CFrame, seatColor: Color3, round: boolean?)
	local m = Builder.model("Table", parent)
	if round then
		Builder.cylinderY(m, cf * CFrame.new(0, 2.7, 0), 0.2, 3.6, Color3.fromRGB(240, 238, 232), M.Marble)
	else
		P(m, cf * CFrame.new(0, 2.7, 0), Vector3.new(3.4, 0.2, 3.4), WOOD, M.WoodPlanks)
	end
	Builder.cylinderY(m, cf * CFrame.new(0, 1.35, 0), 2.6, 0.35, DARK_METAL, M.Metal)
	Builder.cylinderY(m, cf * CFrame.new(0, 0.08, 0), 0.16, 1.8, DARK_METAL, M.Metal)
	for k = 0, 3 do
		chair(m, cf * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, 0, 2.6), seatColor)
	end
	-- a candle jar
	local candle = Builder.cylinderY(m, cf * CFrame.new(0, 3.05, 0), 0.5, 0.35, Color3.fromRGB(255, 210, 140), M.Glass)
	Builder.nightLight(candle, WARM, 5, 0.5)
	candle.Material = M.Glass
end

local function umbrella(parent: Instance, cf: CFrame, color: Color3)
	local m = Builder.model("Umbrella", parent)
	Builder.cylinderY(m, cf * CFrame.new(0, 4.5, 0), 9, 0.25, WOOD_DARK, M.Wood)
	for k = 0, 7 do
		local seg = cf * CFrame.new(0, 8.6, 0) * CFrame.Angles(0, k * math.pi / 4, 0) * CFrame.Angles(rad(-18), 0, 0) * CFrame.new(0, 0, -2.3)
		P(m, seg, Vector3.new(3.6, 0.12, 4.6), (k % 2 == 0) and color or Color3.fromRGB(245, 243, 236), M.Fabric, { CanCollide = false })
	end
	P(m, cf * CFrame.new(0, 9.3, 0), Vector3.new(0.5, 0.5, 0.5), WOOD_DARK, M.Wood, { Shape = Enum.PartType.Ball })
end

local function tikiTorch(parent: Instance, cf: CFrame)
	local m = Builder.model("TikiTorch", parent)
	Builder.cylinderY(m, cf * CFrame.new(0, 3, 0), 6, 0.35, Color3.fromRGB(150, 120, 80), M.Wood)
	Builder.cylinderY(m, cf * CFrame.new(0, 6.3, 0), 1, 0.8, Color3.fromRGB(110, 85, 55), M.Fabric)
	local flame = P(m, cf * CFrame.new(0, 7.1, 0), Vector3.new(0.5, 0.8, 0.5), Color3.fromRGB(255, 150, 50), M.Neon, { Shape = Enum.PartType.Ball, CanCollide = false, CastShadow = false })
	Builder.nightLight(flame, Color3.fromRGB(255, 160, 80), 14, 1.2)
	local fire = Instance.new("Fire")
	fire.Size = 2
	fire.Heat = 4
	fire.Color = Color3.fromRGB(255, 140, 40)
	fire.SecondaryColor = Color3.fromRGB(255, 220, 120)
	fire.Enabled = false
	fire.Parent = flame
end

local function crateStack(parent: Instance, cf: CFrame)
	P(parent, cf * CFrame.new(0, 1.1, 0), Vector3.new(2.2, 2.2, 2.2), WOOD, M.WoodPlanks)
	P(parent, cf * CFrame.new(0.2, 3, 0.1) * CFrame.Angles(0, 0.35, 0), Vector3.new(1.7, 1.6, 1.7), WOOD_DARK, M.WoodPlanks)
	P(parent, cf * CFrame.new(2.4, 1, 0.3) * CFrame.Angles(0, -0.2, 0), Vector3.new(2, 2, 2), WOOD, M.WoodPlanks)
end

local function grill(parent: Instance, cf: CFrame)
	local m = Builder.model("Grill", parent)
	P(m, cf * CFrame.new(0, 1.8, 0), Vector3.new(5, 3.6, 2.6), DARK_METAL, M.Metal)
	P(m, cf * CFrame.new(0, 3.65, 0), Vector3.new(4.6, 0.1, 2.2), Color3.fromRGB(80, 30, 15), M.Neon, { CastShadow = false })
	for k = -2, 2 do
		P(m, cf * CFrame.new(k * 0.9, 3.75, 0), Vector3.new(0.12, 0.12, 2.3), Color3.fromRGB(25, 25, 25), M.Metal)
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 120, 60)
	glow.Range = 6
	glow.Brightness = 0.6
	glow.Parent = m:FindFirstChildWhichIsA("Part")
	Builder.cylinderY(m, cf * CFrame.new(-1.8, 4.2, 0.9), 0.8, 0.3, STEEL, M.Metal) -- tongs holder
end

local function fridge(parent: Instance, cf: CFrame, height: number?)
	local h = height or 7
	P(parent, cf * CFrame.new(0, h / 2, 0), Vector3.new(3, h, 2.6), Color3.fromRGB(225, 228, 230), M.Metal)
	P(parent, cf * CFrame.new(1.2, h * 0.55, -1.35), Vector3.new(0.15, h * 0.4, 0.15), DARK_METAL, M.Metal)
end

local function shelfWithJars(parent: Instance, cf: CFrame, width: number)
	for level = 0, 1 do
		P(parent, cf * CFrame.new(0, level * 1.6, 0), Vector3.new(width, 0.2, 1), WOOD, M.WoodPlanks)
		for k = 1, math.floor(width / 0.9) - 1 do
			local colors = { Color3.fromRGB(220, 120, 60), Color3.fromRGB(200, 60, 50), Color3.fromRGB(120, 170, 80), Color3.fromRGB(240, 220, 160) }
			Builder.cylinderY(parent, cf * CFrame.new(-width / 2 + k * 0.9, level * 1.6 + 0.6, 0), 1, 0.55, colors[(k % #colors) + 1], M.Glass)
		end
	end
end

local function chalkboard(parent: Instance, cf: CFrame, text: string)
	local m = Builder.model("Chalkboard", parent)
	for _, side in { -1, 1 } do
		local panel = P(m, cf * CFrame.new(0, 2.2, side * 0.55) * CFrame.Angles(rad(side * -14), 0, 0), Vector3.new(2.6, 4.2, 0.2), Color3.fromRGB(40, 45, 42), M.Slate)
		Builder.sign(panel, text, Color3.fromRGB(240, 240, 230), side < 0 and Enum.NormalId.Front or Enum.NormalId.Back, Font.new("rbxasset://fonts/families/PatrickHand.json"))
	end
end

local function planter(parent: Instance, cf: CFrame, rng: Random, withPalm: boolean)
	P(parent, cf * CFrame.new(0, 1.2, 0), Vector3.new(3.4, 2.4, 3.4), STONE, M.Concrete)
	P(parent, cf * CFrame.new(0, 2.35, 0), Vector3.new(3, 0.2, 3), Color3.fromRGB(80, 60, 45), M.Ground)
	if withPalm then
		Flora.Palm(parent, (cf * CFrame.new(0, 3.4, 0)).Position, rng, 0.45)
	else
		Flora.Bush(parent, (cf * CFrame.new(0, 2.4, 0)).Position, rng, true)
	end
end

local function buoys(parent: Instance, cf: CFrame)
	local colors = { Color3.fromRGB(235, 80, 60), Color3.fromRGB(250, 200, 60), Color3.fromRGB(245, 245, 240) }
	for k = 1, 3 do
		local p = cf * CFrame.new((k - 2) * 1.3, -k * 0.4, 0)
		P(parent, p, Vector3.new(1.1, 1.1, 1.1), colors[k], M.SmoothPlastic, { Shape = Enum.PartType.Ball })
		P(parent, p * CFrame.new(0, 1.1, 0), Vector3.new(0.08, 1.4, 0.08), Color3.fromRGB(210, 190, 150), M.Fabric)
	end
end

local function fishingNet(parent: Instance, cf: CFrame, w: number, h: number)
	local color = Color3.fromRGB(190, 175, 140)
	for k = 0, 6 do
		P(parent, cf * CFrame.new(-w / 2 + k * w / 6, 0, 0) * CFrame.Angles(0, 0, rad(10)), Vector3.new(0.06, h, 0.06), color, M.Fabric, { CanCollide = false })
	end
	for k = 0, 5 do
		P(parent, cf * CFrame.new(0, -h / 2 + k * h / 5, 0), Vector3.new(w, 0.06, 0.06), color, M.Fabric, { CanCollide = false })
	end
end

local function stilts(parent: Instance, origin: CFrame, x0: number, x1: number, z0: number, z1: number, step: number, topY: number)
	for x = x0, x1, step do
		for z = z0, z1, step do
			local top = origin * CFrame.new(x, topY, z)
			local floorY = Layout.height(top.X, top.Z)
			local len = math.max(1, top.Y - floorY + 2)
			Builder.cylinderY(parent, CFrame.new(top.Position - Vector3.new(0, len / 2, 0)), len, 1, WOOD_DARK, M.Wood)
		end
	end
end

local function deckPlanks(parent: Instance, origin: CFrame, cx: number, cz: number, w: number, d: number, y: number, rng: Random)
	-- planks run along X
	local n = math.floor(d / 1.6)
	for k = 0, n - 1 do
		local z = cz - d / 2 + 0.8 + k * 1.6
		P(parent, origin * CFrame.new(cx, y, z), Vector3.new(w, 0.35, 1.5), WOOD:Lerp(WOOD_DARK, rng:NextNumber(0, 0.25)), M.WoodPlanks)
	end
end

local function railing(parent: Instance, a: CFrame, length: number, color: Color3, glass: boolean?)
	-- along local X from a, posts every 4 studs
	for x = 0, length, 4 do
		P(parent, a * CFrame.new(x, 1.75, 0), Vector3.new(0.4, 3.5, 0.4), color, M.Wood)
	end
	P(parent, a * CFrame.new(length / 2, 3.6, 0), Vector3.new(length + 0.4, 0.3, 0.6), color, M.Wood)
	if glass then
		P(parent, a * CFrame.new(length / 2, 1.8, 0), Vector3.new(length, 3.2, 0.15), Color3.fromRGB(200, 230, 240), M.Glass, { Transparency = 0.7, CastShadow = false })
	else
		P(parent, a * CFrame.new(length / 2, 1.8, 0), Vector3.new(length, 0.25, 0.3), color, M.Wood)
	end
end

local function customizeBoard(parent: Instance, cf: CFrame, colors: Colors): BasePart
	local m = Builder.model("CustomizeBoard", parent)
	P(m, cf * CFrame.new(0, 2, 0), Vector3.new(0.4, 4, 0.4), WOOD_DARK, M.Wood)
	local board = P(m, cf * CFrame.new(0, 4.6, 0) * CFrame.Angles(rad(-20), 0, 0), Vector3.new(3.2, 2.2, 0.25), Color3.fromRGB(245, 243, 236), M.SmoothPlastic)
	local stripe = P(m, board.CFrame * CFrame.new(0, 0.9, -0.05), Vector3.new(3.2, 0.4, 0.2), colors.Accent, M.SmoothPlastic)
	stripe.Name = "Stripe"
	Builder.sign(board, "Customize", Color3.fromRGB(40, 50, 60), Enum.NormalId.Front)
	return board
end

---------------------------------------------------------------------------
-- Tier 1: The Salty Shack
---------------------------------------------------------------------------

local function buildShack(model: Model, o: CFrame, c: Colors, rng: Random, name: string)
	local floorY = 2
	local W, D, H = 24, 20, 10 -- width (X), depth (Z), wall height

	stilts(model, o, -11, 11, -9, 9, 5.5, floorY - 0.6)
	deckPlanks(model, o, 0, 0, W, D, floorY - 0.2, rng)

	local wy = floorY
	-- front wall with the big serving window
	Builder.wall(model, o * CFrame.new(0, wy, -D / 2), W, H, 0.5, c.Walls, M.WoodPlanks, { { -8, 8, 3.5, 8 } })
	-- back wall with a small window
	Builder.wall(model, o * CFrame.new(0, wy, D / 2), W, H - 1.2, 0.5, c.Walls, M.WoodPlanks, { { 3, 7, 4, 7 } })
	Builder.window(model, o * CFrame.new(5, wy + 4, D / 2), 4, 3, c.Trim)
	-- side walls (left has the door)
	Builder.wall(model, o * CFrame.new(-W / 2, wy, 0) * CFrame.Angles(0, rad(90), 0), D, H - 0.6, 0.5, c.Walls, M.WoodPlanks, { { -2, 2.5, 0, 7.5 } })
	Builder.wall(model, o * CFrame.new(W / 2, wy, 0) * CFrame.Angles(0, rad(90), 0), D, H - 0.6, 0.5, c.Walls, M.WoodPlanks)
	-- door, standing ajar
	P(model, o * CFrame.new(-W / 2 - 1.4, wy + 3.75, -2.2) * CFrame.Angles(0, rad(-60), 0), Vector3.new(4.4, 7.4, 0.3), c.Trim, M.Wood)

	-- vertical battens on the outside for a board-and-batten look
	for x = -W / 2 + 1.5, W / 2 - 1.5, 3 do
		if math.abs(x) > 8.2 then
			P(model, o * CFrame.new(x, wy + H / 2, -D / 2 - 0.3), Vector3.new(0.3, H, 0.15), c.Walls:Lerp(Color3.new(0, 0, 0), 0.12), M.Wood)
		end
		P(model, o * CFrame.new(x, wy + (H - 1.2) / 2, D / 2 + 0.3), Vector3.new(0.3, H - 1.2, 0.15), c.Walls:Lerp(Color3.new(0, 0, 0), 0.12), M.Wood)
	end
	-- corner posts
	for _, x in { -W / 2, W / 2 } do
		for _, z in { -D / 2, D / 2 } do
			P(model, o * CFrame.new(x, wy + H / 2, z), Vector3.new(0.8, H, 0.8), c.Trim, M.Wood)
		end
	end
	-- window frame and counter
	P(model, o * CFrame.new(0, wy + 3.5, -D / 2 - 0.9), Vector3.new(17, 0.35, 2.2), c.Trim, M.Wood)
	P(model, o * CFrame.new(0, wy + 8.1, -D / 2 - 0.3), Vector3.new(16.8, 0.3, 0.4), c.Trim, M.Wood)
	for _, x in { -8.1, 8.1 } do
		P(model, o * CFrame.new(x, wy + 5.75, -D / 2 - 0.3), Vector3.new(0.3, 4.6, 0.4), c.Trim, M.Wood)
	end
	-- prop-up shutter and its struts
	local hinge = o * CFrame.new(0, wy + 8.2, -D / 2 - 0.3) * CFrame.Angles(rad(25), 0, 0)
	P(model, hinge * CFrame.new(0, 0, -2.4), Vector3.new(17, 0.3, 4.8), c.Accent, M.WoodPlanks)
	for _, x in { -7, 7 } do
		Builder.between(model, (o * CFrame.new(x, wy + 3.6, -D / 2 - 1.6)).Position, (hinge * CFrame.new(x, -0.2, -4.4)).Position, 0.2, WOOD_DARK, M.Wood)
	end

	-- corrugated tin shed roof, high at the front
	local frontY, backY = wy + H + 0.6, wy + H - 1.1
	local pitch = math.atan((frontY - backY) / D)
	local roofCf = o * CFrame.new(0, (frontY + backY) / 2 + 0.1, 0) * CFrame.Angles(pitch, 0, 0)
	if not Assets.panel("RoofTin", model, roofCf, Vector3.new(W + 4, 0.35, D + 5), c.Roof, M.CorrodedMetal) then
		P(model, roofCf, Vector3.new(W + 4, 0.3, D + 5), c.Roof, M.CorrodedMetal)
		for x = -W / 2 - 1.5, W / 2 + 1.5, 1.1 do
			P(model, roofCf * CFrame.new(x, 0.22, 0), Vector3.new(0.3, 0.2, D + 5), c.Roof:Lerp(Color3.new(0, 0, 0), 0.15), M.CorrodedMetal)
		end
	end
	-- rafters showing under the roof
	for x = -W / 2, W / 2, 4 do
		P(model, roofCf * CFrame.new(x, -0.35, 0), Vector3.new(0.4, 0.5, D + 4), WOOD_DARK, M.Wood)
	end

	-- hand-painted sign above the window
	local sign = P(model, o * CFrame.new(0, frontY + 1.8, -D / 2 - 2.2), Vector3.new(15, 2.8, 0.35), Color3.fromRGB(245, 240, 225), M.WoodPlanks)
	Builder.sign(sign, name, c.Accent:Lerp(Color3.new(0, 0, 0), 0.35), Enum.NormalId.Front, SIGN_FONT)
	P(model, sign.CFrame * CFrame.new(0, 0, 0.05), Vector3.new(15.6, 3.4, 0.25), c.Trim, M.Wood)
	for _, x in { -6, 6 } do
		P(model, o * CFrame.new(x, frontY + 0.6, -D / 2 - 2.2), Vector3.new(0.3, 1.4, 0.3), WOOD_DARK, M.Wood)
	end

	-- inside: grill, prep table, fridge, shelves
	grill(model, o * CFrame.new(-6.5, floorY, 6.5))
	P(model, o * CFrame.new(2, floorY + 3, 7.6), Vector3.new(7, 0.3, 3), STEEL, M.Metal)
	for _, x in { -1.2, 5.2 } do
		for _, z in { 6.4, 8.8 } do
			P(model, o * CFrame.new(x, floorY + 1.5, z), Vector3.new(0.25, 3, 0.25), STEEL, M.Metal)
		end
	end
	fridge(model, o * CFrame.new(9.5, floorY, 7.8))
	shelfWithJars(model, o * CFrame.new(W / 2 - 0.8, floorY + 5, 0) * CFrame.Angles(0, rad(90), 0), 8)
	P(model, o * CFrame.new(0, floorY + 3.4, -D / 2 + 1), Vector3.new(16, 0.3, 1.8), WOOD, M.WoodPlanks) -- inner counter
	local lamp = P(model, o * CFrame.new(0, wy + H - 1.5, 0), Vector3.new(0.9, 0.6, 0.9), Color3.fromRGB(255, 225, 170), M.Glass)
	Builder.nightLight(lamp, WARM, 18, 1)
	lamp.Material = M.Glass

	-- outside details
	buoys(model, o * CFrame.new(W / 2 + 0.6, wy + 7, -3) * CFrame.Angles(0, rad(90), 0))
	fishingNet(model, o * CFrame.new(W / 2 + 0.4, wy + 4.5, 4) * CFrame.Angles(0, rad(90), 0), 6, 4)
	crateStack(model, o * CFrame.new(-W / 2 - 3, 0, 6))
	P(model, o * CFrame.new(W / 2 + 2.2, 3.7, 6) * CFrame.Angles(rad(-15), 0, rad(5)), Vector3.new(1.8, 7, 0.3), c.Accent, M.SmoothPlastic) -- surfboard
	chalkboard(model, o * CFrame.new(-7, 0, -D / 2 - 6) * CFrame.Angles(0, rad(20), 0), "TODAY\nFresh catch\nFish tacos\nGrilled snapper")

	-- seating on the sand
	picnicTable(model, o * CFrame.new(-6, 0, -D / 2 - 13) * CFrame.Angles(0, rad(8), 0))
	picnicTable(model, o * CFrame.new(7, 0, -D / 2 - 14) * CFrame.Angles(0, rad(-6), 0))
	umbrella(model, o * CFrame.new(7, 0, -D / 2 - 14), c.Accent)
	tikiTorch(model, o * CFrame.new(-12, 0, -D / 2 - 8))
	tikiTorch(model, o * CFrame.new(13, 0, -D / 2 - 8))
	tikiTorch(model, o * CFrame.new(0, 0, -D / 2 - 20))

	-- string lights from the roof to two poles
	for _, x in { -12, 13 } do
		P(model, o * CFrame.new(x, 4.5, -D / 2 - 18), Vector3.new(0.5, 9, 0.5), WOOD_DARK, M.Wood)
	end
	stringLights(model, (o * CFrame.new(-W / 2, frontY - 0.4, -D / 2 - 1)).Position, (o * CFrame.new(-12, 8.8, -D / 2 - 18)).Position, 9, 1.2)
	stringLights(model, (o * CFrame.new(W / 2, frontY - 0.4, -D / 2 - 1)).Position, (o * CFrame.new(13, 8.8, -D / 2 - 18)).Position, 9, 1.2)
	stringLights(model, (o * CFrame.new(-12, 8.8, -D / 2 - 18)).Position, (o * CFrame.new(13, 8.8, -D / 2 - 18)).Position, 12, 1.5)

	-- stepping stones from the path
	for k = 1, 5 do
		P(model, o * CFrame.new(-W / 2 - 3 - k * 0.5, 0.1, -1 + k * 3.2) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Vector3.new(2.2, 0.4, 1.8), STONE, M.Slate)
	end
	-- steps up to the door
	for k = 1, 2 do
		P(model, o * CFrame.new(-W / 2 - 1.4 - (2 - k) * 1.1, floorY - k * 0.7, 0.2), Vector3.new(1.2, 0.3, 4.6), WOOD, M.WoodPlanks)
	end

	return customizeBoard(model, o * CFrame.new(-W / 2 - 4, 0, -4) * CFrame.Angles(0, rad(-60), 0), c)
end

---------------------------------------------------------------------------
-- Tier 2: Salty's Beach Grill
---------------------------------------------------------------------------

local function sidedWall(model: Model, cf: CFrame, width: number, height: number, c: Colors, openings)
	Builder.wall(model, cf, width, height, 0.6, c.Walls, M.Wood, openings)
	-- horizontal lap-siding lines on the outside face
	local shadow = c.Walls:Lerp(Color3.new(0, 0, 0), 0.14)
	for y = 1, height - 0.5, 1.1 do
		local x0 = -width / 2
		for _, o in openings or {} do
			if y > o[3] and y < o[4] then
				if o[1] - x0 > 0.2 then
					P(model, cf * CFrame.new((x0 + o[1]) / 2, y, -0.34), Vector3.new(o[1] - x0, 0.12, 0.1), shadow, M.Wood, { CastShadow = false })
				end
				x0 = o[2]
			end
		end
		if width / 2 - x0 > 0.2 then
			P(model, cf * CFrame.new((x0 + width / 2) / 2, y, -0.34), Vector3.new(width / 2 - x0, 0.12, 0.1), shadow, M.Wood, { CastShadow = false })
		end
	end
end

local function gableRoof(model: Model, cf: CFrame, length: number, span: number, rise: number, overhang: number, c: Colors)
	-- ridge runs along local X; cf is at the top of the walls, centred
	local half = span / 2 + overhang
	local slopeLen = math.sqrt(half * half + rise * rise)
	local angle = math.atan(rise / (span / 2))
	for _, side in { -1, 1 } do
		local panel = cf * CFrame.new(0, rise / 2, side * (span / 4 + overhang / 2 - 0.4)) * CFrame.Angles(side * angle, 0, 0)
		P(model, panel, Vector3.new(length + overhang * 2, 0.5, slopeLen), c.Roof, M.Slate)
		-- shingles: the mesh panel if the asset pack is imported, else simple courses
		local shingles = Assets.panel("RoofShingle", model, panel * CFrame.new(0, 0.45, 0) * CFrame.Angles(0, side > 0 and math.pi or 0, 0), Vector3.new(length + overhang * 2, 0.45, slopeLen), c.Roof:Lerp(Color3.new(0, 0, 0), 0.08), M.Slate)
		if not shingles then
			for k = -3, 3 do
				P(model, panel * CFrame.new(0, 0.3, k * slopeLen / 8), Vector3.new(length + overhang * 2, 0.12, 0.25), c.Roof:Lerp(Color3.new(0, 0, 0), 0.18), M.Slate, { CastShadow = false })
			end
		end
		-- fascia
		P(model, panel * CFrame.new(0, -0.1, side * slopeLen / 2), Vector3.new(length + overhang * 2 + 0.2, 0.9, 0.3), c.Trim, M.Wood)
	end
	P(model, cf * CFrame.new(0, rise + 0.3, 0), Vector3.new(length + overhang * 2 + 0.2, 0.6, 1.2), c.Trim, M.Wood)
	-- gable ends
	for _, sx in { -length / 2, length / 2 } do
		Builder.wedge(model, cf * CFrame.new(sx, rise / 2, -span / 4), Vector3.new(0.6, rise, span / 2), c.Walls, M.Wood)
		Builder.wedge(model, cf * CFrame.new(sx, rise / 2, span / 4) * CFrame.Angles(0, math.pi, 0), Vector3.new(0.6, rise, span / 2), c.Walls, M.Wood)
	end
end

local function buildGrill(model: Model, o: CFrame, c: Colors, rng: Random, name: string)
	local W, D, H = 40, 30, 12
	local fy = 2 -- floor height
	local bz = 4 -- building centre z (deck in front)

	-- foundation
	P(model, o * CFrame.new(0, fy / 2 - 0.5, bz), Vector3.new(W + 1, fy + 1, D + 1), STONE, M.Concrete)
	deckPlanks(model, o, 0, bz, W - 1, D - 1, fy + 0.05, rng)

	local b = o * CFrame.new(0, fy, bz)
	sidedWall(model, b * CFrame.new(0, 0, -D / 2), W, H, c, { { -16, -7, 3, 9.5 }, { -3.2, 3.2, 0, 9 }, { 7, 16, 3, 9.5 } })
	sidedWall(model, b * CFrame.new(0, 0, D / 2) * CFrame.Angles(0, math.pi, 0), W, H, c, { { -14, -10, 0, 8 }, { 4, 10, 5, 9 } })
	sidedWall(model, b * CFrame.new(-W / 2, 0, 0) * CFrame.Angles(0, rad(90), 0), D, H, c, { { -10, -3, 3, 9 }, { 3, 10, 3, 9 } })
	sidedWall(model, b * CFrame.new(W / 2, 0, 0) * CFrame.Angles(0, rad(-90), 0), D, H, c, { { -10, -3, 3, 9 }, { 3, 10, 3, 9 } })
	-- windows
	Builder.window(model, b * CFrame.new(-11.5, 3, -D / 2), 9, 6.5, c.Trim)
	Builder.window(model, b * CFrame.new(11.5, 3, -D / 2), 9, 6.5, c.Trim)
	for _, side in { -1, 1 } do
		for _, z in { -6.5, 6.5 } do
			Builder.window(model, b * CFrame.new(side * W / 2, 3, z) * CFrame.Angles(0, rad(90), 0), 7, 6, c.Trim)
		end
	end
	Builder.window(model, b * CFrame.new(-7, 5, D / 2), 6, 4, c.Trim)
	-- double doors, open
	for _, side in { -1, 1 } do
		P(model, b * CFrame.new(side * 4.4, 4.5, -D / 2 - 1.4) * CFrame.Angles(0, rad(side * 70), 0), Vector3.new(3.1, 8.8, 0.3), c.Accent, M.Wood)
	end
	P(model, b * CFrame.new(0, 9.2, -D / 2 - 0.35), Vector3.new(7.2, 0.5, 0.5), c.Trim, M.Wood)
	-- corner boards
	for _, x in { -W / 2, W / 2 } do
		for _, z in { -D / 2, D / 2 } do
			P(model, b * CFrame.new(x, H / 2, z), Vector3.new(1, H, 1), c.Trim, M.Wood)
		end
	end

	gableRoof(model, b * CFrame.new(0, H, 0), W, D, 9, 2.5, c)

	-- porch roof over the front deck
	local porchD = 14
	local porchCf = o * CFrame.new(0, fy + H - 1.2, bz - D / 2 - porchD / 2) * CFrame.Angles(rad(-6), 0, 0)
	P(model, porchCf, Vector3.new(W + 2, 0.4, porchD + 1), c.Roof, M.Slate)
	Assets.panel("RoofShingle", model, porchCf * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, math.pi, 0), Vector3.new(W + 2, 0.4, porchD + 1), c.Roof:Lerp(Color3.new(0, 0, 0), 0.08), M.Slate)
	P(model, porchCf * CFrame.new(0, -0.3, -porchD / 2 - 0.3), Vector3.new(W + 2.2, 0.8, 0.3), c.Trim, M.Wood)
	for x = -W / 2, W / 2, W / 4 do
		P(model, o * CFrame.new(x, fy + (H - 1.6) / 2, bz - D / 2 - porchD + 0.5), Vector3.new(0.8, H - 1.6, 0.8), c.Trim, M.Wood)
	end

	-- front deck
	local deckZ = bz - D / 2 - 8
	stilts(model, o, -18, 18, deckZ - 7, deckZ + 7, 6, fy - 0.4)
	deckPlanks(model, o, 0, deckZ, W, 16, fy - 0.15, rng)
	railing(model, o * CFrame.new(-W / 2, fy, deckZ - 8), 15, c.Trim)
	railing(model, o * CFrame.new(5, fy, deckZ - 8), 15, c.Trim)
	railing(model, o * CFrame.new(-W / 2, fy, deckZ + 8) * CFrame.Angles(0, rad(90), 0), 16, c.Trim)
	railing(model, o * CFrame.new(W / 2, fy, deckZ + 8) * CFrame.Angles(0, rad(90), 0), 16, c.Trim)
	-- steps to the sand
	for k = 1, 3 do
		P(model, o * CFrame.new(0, fy - k * 0.6, deckZ - 8 - k * 1.1), Vector3.new(10, 0.35, 1.2), WOOD, M.WoodPlanks)
	end
	for _, x in { -14, -5, 5, 14 } do
		cafeTable(model, o * CFrame.new(x, fy, deckZ + ((x % 2 == 0) and 1 or -1)), c.Trim)
	end
	umbrella(model, o * CFrame.new(-9.5, fy, deckZ - 4), c.Accent)
	umbrella(model, o * CFrame.new(9.5, fy, deckZ - 4), c.Accent)
	planter(model, o * CFrame.new(-8, 0, deckZ - 12), rng, true)
	planter(model, o * CFrame.new(8, 0, deckZ - 12), rng, true)
	stringLights(model, (o * CFrame.new(-W / 2, fy + 9.6, deckZ - 7)).Position, (o * CFrame.new(W / 2, fy + 9.6, deckZ - 7)).Position, 16, 1.2)

	-- inside: bar with stools, kitchen line, tables, pendant lights
	local barZ = bz + 3
	P(model, o * CFrame.new(0, fy + 1.8, barZ), Vector3.new(22, 3.6, 2), c.Walls:Lerp(WOOD_DARK, 0.6), M.WoodPlanks)
	P(model, o * CFrame.new(0, fy + 3.75, barZ - 0.2), Vector3.new(22.6, 0.3, 2.8), Color3.fromRGB(235, 232, 225), M.Marble)
	for x = -9, 9, 3 do
		Builder.cylinderY(model, o * CFrame.new(x, fy + 1.4, barZ - 2.4), 2.8, 0.3, DARK_METAL, M.Metal)
		Builder.cylinderY(model, o * CFrame.new(x, fy + 2.9, barZ - 2.4), 0.35, 1.5, c.Accent, M.Fabric)
	end
	-- kitchen along the back wall
	local kz = bz + D / 2 - 2
	P(model, o * CFrame.new(-6, fy + 1.8, kz), Vector3.new(10, 3.6, 2.6), STEEL, M.Metal)
	for k = 0, 3 do
		Builder.cylinderY(model, o * CFrame.new(-9.5 + k * 2.4, fy + 3.7, kz), 0.2, 1.4, DARK_METAL, M.Metal)
	end
	P(model, o * CFrame.new(-6, fy + 9.5, kz + 0.2), Vector3.new(10, 2.4, 3), STEEL, M.Metal) -- hood
	grill(model, o * CFrame.new(3, fy, kz))
	fridge(model, o * CFrame.new(10, fy, kz))
	fridge(model, o * CFrame.new(13.2, fy, kz))
	shelfWithJars(model, o * CFrame.new(-16, fy + 5, kz + 0.6), 6)
	for _, x in { -14, 14 } do
		cafeTable(model, o * CFrame.new(x, fy, bz - 6), c.Trim, true)
	end
	for x = -8, 8, 8 do
		Builder.between(model, (o * CFrame.new(x, fy + H, barZ)).Position, (o * CFrame.new(x, fy + 8.5, barZ)).Position, 0.08, DARK_METAL, M.Metal)
		local shade = P(model, o * CFrame.new(x, fy + 8.2, barZ), Vector3.new(1.4, 0.8, 1.4), c.Accent, M.Metal)
		Builder.nightLight(shade, WARM, 14, 0.9, "Spot")
	end
	local menu = P(model, o * CFrame.new(0, fy + 8, kz + 1.1), Vector3.new(9, 3.6, 0.2), Color3.fromRGB(35, 40, 38), M.Slate)
	Builder.sign(menu, "Fish Tacos · Grilled Snapper · Crab Cakes", Color3.fromRGB(240, 240, 230), Enum.NormalId.Front, Font.new("rbxasset://fonts/families/PatrickHand.json"))

	-- gable sign
	local sign = P(model, o * CFrame.new(0, fy + H + 3.5, bz - D / 2 - 2.9), Vector3.new(16, 3.2, 0.4), Color3.fromRGB(245, 240, 225), M.WoodPlanks)
	P(model, sign.CFrame * CFrame.new(0, 0, 0.1), Vector3.new(16.8, 4, 0.3), c.Accent, M.Wood)
	Builder.sign(sign, name, c.Trim:Lerp(Color3.new(0, 0, 0), 0.5), Enum.NormalId.Front, SIGN_FONT)
	for _, x in { -5, 5 } do
		local l = P(model, o * CFrame.new(x, fy + H + 6, bz - D / 2 - 3.4), Vector3.new(0.6, 0.6, 1), DARK_METAL, M.Metal)
		Builder.nightLight(l, WARM, 12, 1, "Spot")
	end

	tikiTorch(model, o * CFrame.new(-W / 2 - 4, 0, deckZ - 8))
	tikiTorch(model, o * CFrame.new(W / 2 + 4, 0, deckZ - 8))
	crateStack(model, o * CFrame.new(W / 2 + 4, 0, bz + 10))
	buoys(model, o * CFrame.new(W / 2 + 0.7, fy + 9, bz + 2) * CFrame.Angles(0, rad(90), 0))

	return customizeBoard(model, o * CFrame.new(-W / 2 - 5, 0, deckZ - 2) * CFrame.Angles(0, rad(-50), 0), c)
end

---------------------------------------------------------------------------
-- Tier 3: Salty's Seafood House
---------------------------------------------------------------------------

local function buildHouse(model: Model, o: CFrame, c: Colors, rng: Random, name: string)
	local W, D, H = 60, 40, 16
	local fy = 2.5
	local bz = 6

	P(model, o * CFrame.new(0, fy / 2 - 0.5, bz), Vector3.new(W + 2, fy + 1, D + 2), STONE, M.Concrete)
	-- polished wood floor inside
	deckPlanks(model, o, 0, bz, W - 1, D - 1, fy + 0.05, rng)

	local b = o * CFrame.new(0, fy, bz)
	-- glass curtain wall facing the sea
	local glassFrame = DARK_METAL
	P(model, b * CFrame.new(0, H / 2, -D / 2), Vector3.new(W, H, 0.2), Color3.fromRGB(170, 210, 225), M.Glass, { Transparency = 0.6, CastShadow = false })
	for x = -W / 2, W / 2, 6 do
		if math.abs(x) > 3.5 or x == 0 then
			P(model, b * CFrame.new(x, H / 2, -D / 2), Vector3.new(0.5, H, 0.6), glassFrame, M.Metal)
		end
	end
	P(model, b * CFrame.new(0, 10, -D / 2), Vector3.new(W, 0.4, 0.6), glassFrame, M.Metal)
	-- glass doors (open)
	for _, side in { -1, 1 } do
		P(model, b * CFrame.new(side * 3.6, 4.5, -D / 2 - 1.6) * CFrame.Angles(0, rad(side * 75), 0), Vector3.new(3.4, 9, 0.2), Color3.fromRGB(180, 215, 230), M.Glass, { Transparency = 0.5 })
	end
	-- stone side walls with tall windows, rear wall with kitchen door
	for _, side in { -1, 1 } do
		local cf = b * CFrame.new(side * W / 2, 0, 0) * CFrame.Angles(0, rad(side * -90), 0)
		Builder.wall(model, cf, D, H, 0.8, c.Walls, M.Plaster, { { -14, -6, 3, 12 }, { 6, 14, 3, 12 } })
		Builder.window(model, cf * CFrame.new(-10, 3, 0), 8, 9, c.Trim, false)
		Builder.window(model, cf * CFrame.new(10, 3, 0), 8, 9, c.Trim, false)
		-- stone base course
		P(model, cf * CFrame.new(0, 1.5, -0.55), Vector3.new(D, 3, 0.4), STONE, M.Slate)
	end
	Builder.wall(model, b * CFrame.new(0, 0, D / 2), W, H, 0.8, c.Walls, M.Plaster, { { 18, 23, 0, 8.5 } })
	-- wood slat accent panel on the front corners
	for _, side in { -1, 1 } do
		for k = 0, 6 do
			P(model, b * CFrame.new(side * (W / 2 + 0.6), H / 2, -D / 2 + 1 + k * 0.9), Vector3.new(0.3, H, 0.5), WOOD, M.Wood)
		end
	end

	-- flat roof with a deep overhang and fascia
	local roof = b * CFrame.new(0, H + 0.4, -3)
	P(model, roof, Vector3.new(W + 8, 0.8, D + 14), c.Roof, M.Concrete)
	P(model, roof * CFrame.new(0, 0.3, 0), Vector3.new(W + 8.4, 1.6, D + 14.4), c.Trim, M.Wood, { Transparency = 0 })
	P(model, roof * CFrame.new(0, 1.3, 0), Vector3.new(W + 6, 0.4, D + 12), c.Roof:Lerp(Color3.new(0, 0, 0), 0.25), M.Concrete)
	for x = -W / 2, W / 2, 10 do
		P(model, roof * CFrame.new(x, -0.8, -D / 2 - 2), Vector3.new(0.6, 0.8, 9), WOOD, M.Wood) -- exposed beams
	end
	-- recessed soffit lights under the overhang
	for x = -W / 2 + 5, W / 2 - 5, 10 do
		local l = P(model, roof * CFrame.new(x, -0.45, -D / 2 - 4), Vector3.new(1, 0.1, 1), Color3.fromRGB(255, 230, 180), M.Glass)
		Builder.nightLight(l, WARM, 14, 0.9, "Spot")
		l.Material = M.Glass
	end

	-- big roof sign
	local signBack = P(model, b * CFrame.new(0, H + 4.5, -D / 2 - 6), Vector3.new(30, 4.8, 0.5), Color3.fromRGB(30, 35, 40), M.Metal)
	local label = Builder.sign(signBack, name, Color3.fromRGB(255, 240, 220), Enum.NormalId.Front, SIGN_FONT)
	label.TextStrokeTransparency = 0.6
	local strip = P(model, signBack.CFrame * CFrame.new(0, -2.6, 0), Vector3.new(31, 0.3, 0.8), c.Accent, M.SmoothPlastic)
	Builder.nightLight(strip, c.Accent, 18, 1)

	-- inside: island bar, dining tables, kitchen behind a half wall, pendants
	P(model, o * CFrame.new(0, fy + 2, bz + 4), Vector3.new(20, 4, 6), WOOD_DARK, M.WoodPlanks)
	P(model, o * CFrame.new(0, fy + 4.15, bz + 4), Vector3.new(21, 0.3, 7), Color3.fromRGB(240, 240, 235), M.Marble)
	for x = -8, 8, 2.6 do
		for _, z in { bz + 0.2, bz + 7.8 } do
			Builder.cylinderY(model, o * CFrame.new(x, fy + 1.6, z), 3.2, 0.3, DARK_METAL, M.Metal)
			Builder.cylinderY(model, o * CFrame.new(x, fy + 3.3, z), 0.35, 1.5, c.Accent, M.Leather)
		end
	end
	for x = -6, 6, 6 do
		Builder.between(model, (o * CFrame.new(x, fy + H, bz + 4)).Position, (o * CFrame.new(x, fy + 10, bz + 4)).Position, 0.08, DARK_METAL, M.Metal)
		local shade = P(model, o * CFrame.new(x, fy + 9.6, bz + 4), Vector3.new(1.8, 1.8, 1.8), Color3.fromRGB(255, 220, 160), M.Glass, { Shape = Enum.PartType.Ball })
		Builder.nightLight(shade, WARM, 16, 0.9)
		shade.Material = M.Glass
	end
	for _, x in { -22, -14, 14, 22 } do
		for _, z in { bz - 12, bz - 4 } do
			cafeTable(model, o * CFrame.new(x, fy, z), c.Trim, true)
		end
	end
	P(model, o * CFrame.new(0, fy + 2.5, bz + D / 2 - 9), Vector3.new(W - 2, 5, 0.6), c.Walls, M.Plaster) -- half wall
	local kz = bz + D / 2 - 3
	P(model, o * CFrame.new(-10, fy + 1.8, kz), Vector3.new(24, 3.6, 3), STEEL, M.Metal)
	P(model, o * CFrame.new(-10, fy + 11, kz + 0.3), Vector3.new(24, 2.4, 3.4), STEEL, M.Metal)
	grill(model, o * CFrame.new(8, fy, kz))
	for k = 0, 2 do
		fridge(model, o * CFrame.new(16 + k * 3.2, fy, kz), 8)
	end
	shelfWithJars(model, o * CFrame.new(-24, fy + 6, kz + 1), 8)
	for _, x in { -27, 27 } do
		planter(model, o * CFrame.new(x, fy, bz - 17), rng, true)
	end

	-- dining pier over the water
	local pz0, pz1 = bz - D / 2 - 2, bz - D / 2 - 36
	local pcz = (pz0 + pz1) / 2
	local pd = pz0 - pz1
	stilts(model, o, -26, 26, pz1 + 2, pz0 - 2, 7, fy - 0.4)
	deckPlanks(model, o, 0, pcz, W - 4, pd, fy - 0.15, rng)
	railing(model, o * CFrame.new(-W / 2 + 2, fy, pz1), W - 4, DARK_METAL, true)
	railing(model, o * CFrame.new(-W / 2 + 2, fy, pz0) * CFrame.Angles(0, rad(90), 0), pd, DARK_METAL, true)
	railing(model, o * CFrame.new(W / 2 - 2, fy, pz0) * CFrame.Angles(0, rad(90), 0), pd, DARK_METAL, true)
	-- pergola over the pier
	for x = -24, 24, 12 do
		for _, z in { pz1 + 3, pz0 - 3 } do
			P(model, o * CFrame.new(x, fy + 5.5, z), Vector3.new(0.9, 11, 0.9), WOOD, M.Wood)
		end
		P(model, o * CFrame.new(x, fy + 11.2, pcz), Vector3.new(0.8, 0.8, pd - 4), WOOD, M.Wood)
	end
	for z = pz1 + 3, pz0 - 3, 3 do
		P(model, o * CFrame.new(0, fy + 11.8, z), Vector3.new(50, 0.4, 0.5), WOOD, M.Wood)
	end
	for _, z in { pz1 + 6, pcz, pz0 - 6 } do
		stringLights(model, (o * CFrame.new(-24, fy + 11, z)).Position, (o * CFrame.new(24, fy + 11, z)).Position, 18, 0.8)
	end
	for _, x in { -18, -6, 6, 18 } do
		for _, z in { pz1 + 8, pcz + 2, pz0 - 6 } do
			cafeTable(model, o * CFrame.new(x, fy, z) * CFrame.Angles(0, rad(45), 0), c.Accent, true)
		end
	end
	-- lounge with a fire pit at the end of the pier
	local fire = o * CFrame.new(0, fy, pz1 + 6)
	Builder.cylinderY(model, fire * CFrame.new(0, 0.9, 0), 1.8, 5, STONE, M.Slate)
	local coals = Builder.cylinderY(model, fire * CFrame.new(0, 1.85, 0), 0.2, 4, Color3.fromRGB(255, 120, 40), M.Neon)
	Builder.nightLight(coals, Color3.fromRGB(255, 150, 80), 16, 1.2)
	local flames = Instance.new("Fire")
	flames.Size = 4
	flames.Heat = 6
	flames.Enabled = false
	flames.Parent = coals

	-- entry path and landscaping
	for k = 0, 5 do
		P(model, o * CFrame.new(-W / 2 - 6, 0.15, bz - 14 + k * 5), Vector3.new(4, 0.3, 3.4), STONE, M.Slate)
	end
	for _, x in { -W / 2 - 10, W / 2 + 6 } do
		for _, z in { bz - 10, bz + 10 } do
			Flora.Palm(model, (o * CFrame.new(x, 0, z)).Position, rng, 0.8)
		end
	end

	return customizeBoard(model, o * CFrame.new(-W / 2 - 9, 0, bz - 18) * CFrame.Angles(0, rad(-40), 0), c)
end

---------------------------------------------------------------------------

function RestaurantBuilder.Colors(choice: { [string]: string }?): Colors
	local pick: { [string]: string } = choice or Config.Restaurant.DefaultColors
	return {
		Walls = Config.paletteColor("Walls", pick.Walls),
		Trim = Config.paletteColor("Trim", pick.Trim),
		Roof = Config.paletteColor("Roof", pick.Roof),
		Accent = Config.paletteColor("Accent", pick.Accent),
	}
end

-- Builds the restaurant and returns the model and the part to put the
-- Customize prompt on.
function RestaurantBuilder.Build(tier: number, colorChoice: { [string]: string }?): (Model, BasePart)
	local model = Builder.model("Restaurant")
	local colors = RestaurantBuilder.Colors(colorChoice)
	local rng = Random.new(77 + tier)
	local origin = Layout.RestaurantCFrame
	local info = Config.Restaurant.Tiers[tier] or Config.Restaurant.Tiers[1]
	local board
	if tier >= 3 then
		board = buildHouse(model, origin, colors, rng, info.name)
	elseif tier == 2 then
		board = buildGrill(model, origin, colors, rng, info.name)
	else
		board = buildShack(model, origin, colors, rng, info.name)
	end
	model:SetAttribute("Tier", info.id)
	return model, board
end

return RestaurantBuilder
