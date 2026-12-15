-- The Tackle Shop on the dock: buy and equip better rods.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local FishingService = require(script.Parent.FishingService)

local ShopService = {}

local function notify(player: Player, text: string, kind: string)
	Remotes.Notify:FireClient(player, text, kind)
end

function ShopService.Start(world)
	if world.ShopPrompt then
		world.ShopPrompt.Triggered:Connect(function(player)
			Remotes.OpenShop:FireClient(player)
		end)
	end

	Remotes.BuyRod.OnServerEvent:Connect(function(player, rodId)
		if typeof(rodId) ~= "string" then
			return
		end
		local rod = Config.Rods[rodId]
		local data = DataService.Get(player)
		if not rod or not data then
			return
		end
		if data.ownedRods[rodId] then
			return
		end
		if data.money < rod.price then
			notify(player, string.format("You need $%d more for the %s.", rod.price - data.money, rod.name), "warning")
			return
		end
		data.money -= rod.price
		data.ownedRods[rodId] = true
		data.rod = rodId
		DataService.Push(player)
		FishingService.RefreshRod(player)
		notify(player, "Bought the " .. rod.name .. "!", "money")
	end)

	Remotes.EquipRod.OnServerEvent:Connect(function(player, rodId)
		if typeof(rodId) ~= "string" then
			return
		end
		local data = DataService.Get(player)
		if not data or not Config.Rods[rodId] or not data.ownedRods[rodId] or data.rod == rodId then
			return
		end
		data.rod = rodId
		DataService.Push(player)
		FishingService.RefreshRod(player)
	end)
end

return ShopService
