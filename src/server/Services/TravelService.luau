-- Fast travel between the restaurant and the dock, since the island is big.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.IslandLayout)
local Remotes = require(Shared.Remotes)

local TravelService = {}

local lastTravel: { [Player]: number } = {}

local function destination(name: string): CFrame?
	if name == "restaurant" then
		local cf = Layout.RestaurantCFrame
		-- stand on the sand in front of the building, facing it
		local p = (cf * CFrame.new(-6, 0, -34)).Position
		local y = Layout.height(p.X, p.Z) + 4
		return CFrame.lookAt(Vector3.new(p.X, y, p.Z), Vector3.new(cf.X, y, cf.Z))
	elseif name == "dock" then
		local d = Layout.Dock
		local p = d.start + d.direction * 8
		return CFrame.lookAt(Vector3.new(p.X, 7.5, p.Z), Vector3.new(p.X, 7.5, p.Z) + d.direction)
	end
	return nil
end

function TravelService.Start()
	Remotes.TravelRequest.OnServerEvent:Connect(function(player, name)
		if typeof(name) ~= "string" then
			return
		end
		local t = os.clock()
		if lastTravel[player] and t - lastTravel[player] < Config.TravelCooldown then
			return
		end
		local target = destination(name)
		local character = player.Character
		if not target or not character or not character.PrimaryPart then
			return
		end
		lastTravel[player] = t
		pcall(function()
			player:RequestStreamAroundAsync(target.Position, 5)
		end)
		character:PivotTo(target)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastTravel[player] = nil
	end)
end

return TravelService
