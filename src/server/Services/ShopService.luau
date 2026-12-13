-- The Fish Market: sells everything in the player's cooler.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)

local ShopService = {}

local function sellAll(player: Player)
	local items = DataService.TakeCooler(player)
	if #items == 0 then
		Remotes.Notify:FireClient(player, "Your cooler is empty. Go catch something!", "info")
		return
	end
	local total = 0
	for _, item in items do
		total += item.value
	end
	DataService.AddMoney(player, total)
	Remotes.Notify:FireClient(player, string.format("Sold %d fish for $%d", #items, total), "money")
end

function ShopService.Start(world)
	local busy: { [Player]: boolean } = {}
	world.SellPrompt.Triggered:Connect(function(player)
		if busy[player] then
			return
		end
		busy[player] = true
		sellAll(player)
		task.wait(0.5)
		busy[player] = nil
	end)
end

return ShopService
