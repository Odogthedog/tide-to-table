-- Builds the island world: terrain, nature, structures and lighting.
--
-- Bake it into your place so the game starts instantly: in Studio (not
-- playing), open View > Command Bar and run
--   require(game.ServerScriptService.Server.World.WorldBuilder).Bake()
-- then save the place. After that the game skips generation, and you can
-- hand-edit the island in Studio.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").IslandLayout)
local TerrainGenerator = require(script.Parent.TerrainGenerator)
local Props = require(script.Parent.Props)

local WorldBuilder = {}

local function setProgress(stage: string, value: number)
	ReplicatedStorage:SetAttribute("WorldStage", stage)
	ReplicatedStorage:SetAttribute("WorldProgress", value)
end

-- Base lighting objects. The client animates their values through the day.
local function buildLighting()
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.2
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ClockTime = 6
	Lighting.GeographicLatitude = 18

	local function ensure(className: string, name: string)
		local existing = Lighting:FindFirstChild(name)
		if existing and existing.ClassName == className then
			return existing
		end
		if existing then
			existing:Destroy()
		end
		local inst = Instance.new(className)
		inst.Name = name
		inst.Parent = Lighting
		return inst
	end

	-- Remove the defaults a new place comes with.
	for _, child in Lighting:GetChildren() do
		local keep = { IslandAtmosphere = true, IslandSky = true, IslandBloom = true, IslandSunRays = true, IslandColor = true, IslandDepth = true }
		if not keep[child.Name] and (child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky")) then
			child:Destroy()
		end
	end

	local sky = ensure("Sky", "IslandSky")
	sky.SunAngularSize = 12
	sky.MoonAngularSize = 9
	sky.StarCount = 4000
	sky.CelestialBodiesShown = true

	ensure("Atmosphere", "IslandAtmosphere")
	ensure("BloomEffect", "IslandBloom")
	ensure("SunRaysEffect", "IslandSunRays")
	ensure("ColorCorrectionEffect", "IslandColor")
	local dof = ensure("DepthOfFieldEffect", "IslandDepth")
	dof.FarIntensity = 0.12
	dof.FocusDistance = 60
	dof.InFocusRadius = 80
	dof.NearIntensity = 0
end

local function buildSpawn(map: Instance)
	local p = Layout.Spawn
	local y = Layout.height(p.X, p.Z)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "IslandSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(6, 0.4, 6)
	spawn.CFrame = CFrame.lookAt(Vector3.new(p.X, y + 0.3, p.Z), Layout.RestaurantCFrame.Position)
	spawn.Color = Color3.fromRGB(150, 140, 125)
	spawn.Material = Enum.Material.Slate
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 0
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = map
end

local function mapIsBaked(): boolean
	local map = workspace:FindFirstChild("Island")
	return map ~= nil and map:GetAttribute("IslandVersion") == Layout.Version
end

local function buildAll(force: boolean): ProximityPrompt
	for _, name in { "Baseplate", "SpawnLocation", "Map" } do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	buildLighting()
	TerrainGenerator.ApplyLook()
	workspace.GlobalWind = Vector3.new(9, 0, 5) -- moves grass, clouds and particles

	if force or not TerrainGenerator.IsBaked() then
		setProgress("Shaping the island", 0)
		TerrainGenerator.Generate(function(v)
			setProgress("Shaping the island", v)
		end)
	end

	if force or not mapIsBaked() then
		local old = workspace:FindFirstChild("Island")
		if old then
			old:Destroy()
		end
		local map = Instance.new("Folder")
		map.Name = "Island"
		setProgress("Growing the forests", 0)
		Props.Build(map, function(v)
			setProgress("Growing the forests", v)
		end)
		buildSpawn(map)
		map:SetAttribute("IslandVersion", Layout.Version)
		map.Parent = workspace
	end

	-- Where things are, for clients (parts may not be streamed in yet).
	ReplicatedStorage:SetAttribute("RestaurantPosition", Layout.RestaurantCFrame.Position)
	ReplicatedStorage:SetAttribute("DockPosition", Layout.Dock.start + Layout.Dock.direction * (Layout.Dock.length * 0.6) + Vector3.new(0, 4, 0))
	-- The Tackle Shop is rebuilt every start so its prompt is always fresh.
	local oldShop = workspace:FindFirstChild("TackleShop")
	if oldShop then
		oldShop:Destroy()
	end
	local shopCounter = Props.BuildTackleShop(workspace)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Browse rods"
	prompt.ObjectText = "Tackle Shop"
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = shopCounter
	ReplicatedStorage:SetAttribute("ShopPosition", shopCounter.Position)

	setProgress("Ready", 1)
	return prompt
end

function WorldBuilder.Build()
	local shopPrompt = buildAll(false)
	return { ShopPrompt = shopPrompt }
end

-- Run from the Studio command bar to save the island into the place file.
function WorldBuilder.Bake()
	buildAll(true)
	print("[Tide to Table] Island baked. Save the place to keep it.")
end

return WorldBuilder
