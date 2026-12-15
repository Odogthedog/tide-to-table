-- Server entry point: builds the world, then starts every service.
-- Characters only spawn once the island exists.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

Players.CharacterAutoLoads = false
ReplicatedStorage:SetAttribute("WorldReady", false)

local WorldBuilder = require(script.World.WorldBuilder)
local DataService = require(script.Services.DataService)
local FishingService = require(script.Services.FishingService)
local DayCycleService = require(script.Services.DayCycleService)
local RestaurantService = require(script.Services.RestaurantService)
local TravelService = require(script.Services.TravelService)
local ShopService = require(script.Services.ShopService)

DataService.Start()
FishingService.Start()

local world = WorldBuilder.Build()

DayCycleService.Start()
RestaurantService.Start()
TravelService.Start()
ShopService.Start(world)

local function load(player: Player)
	local ok = pcall(function()
		(player :: any):LoadCharacterAsync()
	end)
	if not ok then
		player:LoadCharacter()
	end
end

-- Spawn everyone now that there is ground to stand on, and respawn on death.
local function spawnPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.Died:Connect(function()
			task.wait(3)
			if player.Parent then
				load(player)
			end
		end)
	end)
	load(player)
end

ReplicatedStorage:SetAttribute("WorldReady", true)
Players.PlayerAdded:Connect(spawnPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(spawnPlayer, player)
end

print("[Tide to Table] Server ready")
