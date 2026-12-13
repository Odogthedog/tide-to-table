-- Builds the Phase 1 test island from code: terrain, sea, dock, Fish Market,
-- palm trees and lighting. Press Play in Studio to see it.
-- Phase 7 replaces this with a handcrafted map.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local WorldBuilder = {}

local WATER = Config.WaterLevel
local WOOD = Color3.fromRGB(150, 105, 70)
local WOOD_DARK = Color3.fromRGB(105, 72, 48)

local map: Folder

local function part(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	-- Shape first: setting it later can resize the part.
	if props.Shape then
		p.Shape = props.Shape
	end
	for key, value in props do
		if key ~= "Shape" and key ~= "Parent" then
			(p :: any)[key] = value
		end
	end
	p.Parent = props.Parent or map
	return p
end

local function buildTerrain()
	local terrain = workspace.Terrain
	terrain:Clear()

	-- The sea first, so everything after it carves solid ground out of the water.
	terrain:FillBlock(CFrame.new(0, WATER - 15, 0), Vector3.new(1200, 30, 1200), Enum.Material.Water)

	-- Seabed, shallower near the island and deeper away from it.
	terrain:FillBlock(CFrame.new(0, WATER - 34, 0), Vector3.new(1200, 8, 1200), Enum.Material.Sand)
	terrain:FillCylinder(CFrame.new(0, WATER - 22, 0), 16, 160, Enum.Material.Sand)

	-- Island: sand beach ring, grass in the middle, a small hill and rocks.
	terrain:FillCylinder(CFrame.new(0, WATER - 8, 0), 20, 72, Enum.Material.Sand)
	terrain:FillCylinder(CFrame.new(-12, WATER + 1, 0), 6, 50, Enum.Material.Grass)
	terrain:FillBall(Vector3.new(-30, WATER - 6, 14), 20, Enum.Material.Grass)
	terrain:FillBall(Vector3.new(-40, WATER + 4, -26), 7, Enum.Material.Rock)
	terrain:FillBall(Vector3.new(30, WATER - 2, 62), 9, Enum.Material.Rock)
	terrain:FillBall(Vector3.new(-62, WATER - 3, 38), 8, Enum.Material.Rock)
	terrain:FillBall(Vector3.new(52, WATER - 4, -55), 7, Enum.Material.Basalt)

	-- A reef patch to swim over later (Phase 3).
	terrain:FillBall(Vector3.new(-120, WATER - 20, -90), 14, Enum.Material.Salt)
	terrain:FillBall(Vector3.new(-105, WATER - 22, -110), 10, Enum.Material.Limestone)

	terrain.WaterColor = Color3.fromRGB(30, 150, 170)
	terrain.WaterTransparency = 0.75
	terrain.WaterReflectance = 0.6
	terrain.WaterWaveSize = 0.18
	terrain.WaterWaveSpeed = 9
	terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(235, 215, 165))
	terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(110, 170, 80))

	local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.6
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Parent = terrain
end

local function buildLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 3
	Lighting.GlobalShadows = true
	Lighting.Ambient = Color3.fromRGB(40, 40, 50)
	Lighting.OutdoorAmbient = Color3.fromRGB(130, 130, 145)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ShadowSoftness = 0.25

	for _, child in Lighting:GetChildren() do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky") then
			child:Destroy()
		end
	end

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(200, 225, 240)
	atmosphere.Decay = Color3.fromRGB(110, 150, 180)
	atmosphere.Glare = 0.3
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting

	local sky = Instance.new("Sky")
	sky.SunAngularSize = 14
	sky.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 28
	bloom.Threshold = 1.6
	bloom.Parent = Lighting

	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Intensity = 0.06
	sunRays.Spread = 0.6
	sunRays.Parent = Lighting

	local color = Instance.new("ColorCorrectionEffect")
	color.Saturation = 0.15
	color.Contrast = 0.06
	color.TintColor = Color3.fromRGB(255, 250, 240)
	color.Parent = Lighting
end

local function buildDock()
	local dock = Instance.new("Model")
	dock.Name = "Dock"
	dock.Parent = map

	local deckY = WATER + 2.6
	local startX, endX = 60, 132
	local width = 10

	-- Planks with small gaps and slight colour variation.
	local x = startX
	local i = 0
	while x < endX do
		i += 1
		local shade = (i % 3 == 0) and WOOD_DARK:Lerp(WOOD, 0.6) or WOOD
		part({
			Name = "Plank",
			Size = Vector3.new(1.8, 0.4, width),
			Position = Vector3.new(x, deckY, 0),
			Color = shade,
			Material = Enum.Material.WoodPlanks,
			Parent = dock,
		})
		x += 2
	end

	-- Support posts down to the seabed.
	for px = startX + 4, endX, 8 do
		for _, pz in { -width / 2 + 0.4, width / 2 - 0.4 } do
			local post = part({
				Name = "Post",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(26, 0.9, 0.9),
				Color = WOOD_DARK,
				Material = Enum.Material.Wood,
				Parent = dock,
			})
			post.CFrame = CFrame.new(px, deckY + 1 - 13, pz) * CFrame.Angles(0, 0, math.rad(90))
		end
	end

	-- Rope railings.
	for _, pz in { -width / 2 + 0.4, width / 2 - 0.4 } do
		part({
			Name = "Rail",
			Size = Vector3.new(endX - startX - 4, 0.25, 0.25),
			Position = Vector3.new((startX + endX) / 2 + 2, deckY + 2.2, pz),
			Color = Color3.fromRGB(205, 185, 140),
			Material = Enum.Material.Fabric,
			Parent = dock,
		})
	end

	-- Crates, a bucket and lanterns for detail.
	part({ Name = "Crate", Size = Vector3.new(2.4, 2.4, 2.4), Position = Vector3.new(84, deckY + 1.4, 3.2), Color = WOOD, Material = Enum.Material.WoodPlanks, Parent = dock })
	part({ Name = "Crate", Size = Vector3.new(1.8, 1.8, 1.8), Position = Vector3.new(84.4, deckY + 3.5, 3.2), Orientation = Vector3.new(0, 20, 0), Color = WOOD_DARK, Material = Enum.Material.WoodPlanks, Parent = dock })
	local bucket = part({ Name = "Bucket", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 1.3, 1.3), Color = Color3.fromRGB(70, 110, 160), Material = Enum.Material.Metal, Parent = dock })
	bucket.CFrame = CFrame.new(110, deckY + 0.9, -3.4) * CFrame.Angles(0, 0, math.rad(90))

	for _, lx in { 72, 100, 128 } do
		local pole = part({ Name = "LanternPole", Size = Vector3.new(0.4, 6, 0.4), Position = Vector3.new(lx, deckY + 3, -width / 2 + 0.4), Color = WOOD_DARK, Material = Enum.Material.Wood, Parent = dock })
		local lantern = part({
			Name = "Lantern",
			Size = Vector3.new(0.9, 1.1, 0.9),
			Position = pole.Position + Vector3.new(0, 3.4, 0),
			Color = Color3.fromRGB(255, 210, 120),
			Material = Enum.Material.Neon,
			Parent = dock,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 200, 120)
		light.Range = 14
		light.Brightness = 0.8
		light.Parent = lantern
	end
end

local function buildMarket(): ProximityPrompt
	local market = Instance.new("Model")
	market.Name = "FishMarket"
	market.Parent = map

	local base = Vector3.new(50, WATER + 3, -16)
	local floorY = base.Y

	part({ Name = "Floor", Size = Vector3.new(14, 0.6, 10), Position = Vector3.new(base.X, floorY, base.Z), Color = WOOD, Material = Enum.Material.WoodPlanks, Parent = market })

	for _, offset in { Vector3.new(-6.5, 0, -4.5), Vector3.new(6.5, 0, -4.5), Vector3.new(-6.5, 0, 4.5), Vector3.new(6.5, 0, 4.5) } do
		part({ Name = "Post", Size = Vector3.new(0.7, 8, 0.7), Position = Vector3.new(base.X, floorY + 4, base.Z) + offset, Color = WOOD_DARK, Material = Enum.Material.Wood, Parent = market })
	end

	-- Striped awning.
	for s = 0, 6 do
		local striped = s % 2 == 0
		local stripe = part({
			Name = "Awning",
			Size = Vector3.new(2, 0.25, 11.5),
			Color = striped and Color3.fromRGB(40, 140, 200) or Color3.fromRGB(245, 245, 240),
			Material = Enum.Material.Fabric,
			Parent = market,
		})
		stripe.CFrame = CFrame.new(base.X - 6 + s * 2, floorY + 8.4, base.Z) * CFrame.Angles(math.rad(-8), 0, 0)
	end

	-- Counter facing the path to the dock (+Z side).
	local counter = part({ Name = "Counter", Size = Vector3.new(12, 3.2, 1.8), Position = Vector3.new(base.X, floorY + 1.9, base.Z + 3.6), Color = WOOD, Material = Enum.Material.WoodPlanks, Parent = market })
	part({ Name = "CounterTop", Size = Vector3.new(12.4, 0.3, 2.2), Position = counter.Position + Vector3.new(0, 1.75, 0), Color = Color3.fromRGB(220, 220, 225), Material = Enum.Material.Marble, Parent = market })

	-- Ice tray with a few display fish.
	part({ Name = "Ice", Size = Vector3.new(6, 0.3, 1.4), Position = counter.Position + Vector3.new(0, 2.05, 0), Color = Color3.fromRGB(220, 240, 255), Material = Enum.Material.Ice, Parent = market })
	for f = -2, 2 do
		local fishPart = part({
			Name = "DisplayFish",
			Size = Vector3.new(1.1, 0.3, 0.4),
			Color = Color3.fromRGB(170, 185, 200),
			Material = Enum.Material.Metal,
			Parent = market,
		})
		fishPart.CFrame = CFrame.new(counter.Position + Vector3.new(f * 1.1, 2.35, 0)) * CFrame.Angles(0, math.rad(15 * f), 0)
	end

	-- Sign.
	local sign = part({ Name = "Sign", Size = Vector3.new(8, 1.8, 0.3), Position = Vector3.new(base.X, floorY + 10, base.Z + 4.8), Color = WOOD_DARK, Material = Enum.Material.Wood, Parent = market })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "FISH MARKET"
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 240, 200)
	label.Parent = gui
	-- The sign's Front face points -Z; turn it so the text faces the dock path.
	sign.CFrame = CFrame.new(sign.Position) * CFrame.Angles(0, math.rad(180), 0)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Sell Catch"
	prompt.ObjectText = "Fish Market"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter

	return prompt
end

local function palm(position: Vector3, height: number, lean: number)
	local tree = Instance.new("Model")
	tree.Name = "PalmTree"
	tree.Parent = map

	local segments = 6
	local segLength = height / segments
	local cf = CFrame.new(position) * CFrame.Angles(0, lean, 0)
	for s = 1, segments do
		local tilt = math.rad(4 + s * 1.5)
		cf = cf * CFrame.Angles(tilt / segments * 2, 0, 0) * CFrame.new(0, segLength / 2, 0)
		part({
			Name = "Trunk",
			Size = Vector3.new(1.3 - s * 0.08, segLength + 0.2, 1.3 - s * 0.08),
			CFrame = cf,
			Color = (s % 2 == 0) and Color3.fromRGB(140, 105, 70) or Color3.fromRGB(120, 90, 60),
			Material = Enum.Material.Wood,
			Parent = tree,
		})
		cf = cf * CFrame.new(0, segLength / 2, 0)
	end

	local top = cf.Position
	for l = 0, 7 do
		local angle = math.rad(l * 45)
		part({
			Name = "Frond",
			Size = Vector3.new(1.6, 0.2, 7),
			CFrame = CFrame.new(top) * CFrame.Angles(0, angle, 0) * CFrame.Angles(math.rad(-25), 0, 0) * CFrame.new(0, 0, -3.2),
			Color = (l % 2 == 0) and Color3.fromRGB(70, 150, 60) or Color3.fromRGB(85, 170, 70),
			Material = Enum.Material.Grass,
			Parent = tree,
		})
	end
	for c = 0, 2 do
		part({
			Name = "Coconut",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.8, 0.8, 0.8),
			Position = top + Vector3.new(math.cos(c * 2.1) * 0.6, -0.6, math.sin(c * 2.1) * 0.6),
			Color = Color3.fromRGB(95, 70, 40),
			Material = Enum.Material.Wood,
			Parent = tree,
		})
	end
end

local function buildSpawn()
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "IslandSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 0.6, 8)
	spawn.Position = Vector3.new(44, WATER + 2.4, 0)
	spawn.Color = WOOD
	spawn.Material = Enum.Material.WoodPlanks
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = map
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
end

function WorldBuilder.Build()
	-- Remove the default baseplate and spawn from a new Studio place.
	for _, name in { "Baseplate", "SpawnLocation" } do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	map = workspace:FindFirstChild("Map") or Instance.new("Folder")
	map.Name = "Map"
	map:ClearAllChildren()
	map.Parent = workspace

	buildTerrain()
	buildLighting()
	buildDock()
	local sellPrompt = buildMarket()
	buildSpawn()

	palm(Vector3.new(30, WATER + 2, -30), 18, 0.3)
	palm(Vector3.new(22, WATER + 2, 26), 20, 2.1)
	palm(Vector3.new(-5, WATER + 4, 40), 17, 4)
	palm(Vector3.new(-20, WATER + 4, -38), 21, 1.2)
	palm(Vector3.new(58, WATER + 2, 20), 16, 3.3)
	palm(Vector3.new(-48, WATER + 4, 5), 19, 5.2)

	return {
		Map = map,
		SellPrompt = sellPrompt,
	}
end

return WorldBuilder
