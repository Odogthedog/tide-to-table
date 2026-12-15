-- Loads, holds and saves each player's progress with DataStoreService.
-- Everything that matters (money, cooler, journal) lives here on the server.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local DataService = {}

local profiles: { [Player]: any } = {}
local daily: { [Player]: any } = {} -- today's catches, not saved
local canSave: { [Player]: boolean } = {}

local store
do
	local ok, err = pcall(function()
		store = DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if not ok then
		warn("[DataService] DataStores unavailable, progress will not save:", err)
	end
end

local function defaultData()
	return {
		version = 1,
		money = Config.StartingMoney,
		rod = Config.StartingRod,
		ownedRods = { [Config.StartingRod] = true },
		cooler = {}, -- { { id, weight, value } }
		journal = {}, -- [fishId] = { caught = n, heaviest = kg }
		stats = { totalCaught = 0, totalEarned = 0 },
		day = 1,
		restaurant = {
			tier = 1,
			colors = table.clone(Config.Restaurant.DefaultColors),
		},
	}
end

local function reconcile(data)
	local template = defaultData()
	for key, value in template do
		if data[key] == nil then
			data[key] = value
		end
	end
	for key, value in template.stats do
		if data.stats[key] == nil then
			data.stats[key] = value
		end
	end
	for key, value in template.restaurant do
		if data.restaurant[key] == nil then
			data.restaurant[key] = value
		end
	end
	for key, value in template.restaurant.colors do
		if data.restaurant.colors[key] == nil then
			data.restaurant.colors[key] = value
		end
	end
	if not Config.Rods[data.rod] then
		data.rod = Config.StartingRod
	end
	data.ownedRods[Config.StartingRod] = true
	data.ownedRods[data.rod] = true
	return data
end

local function retry(fn)
	local lastErr
	for attempt = 1, 3 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		task.wait(attempt)
	end
	return false, lastErr
end

local function key(player: Player)
	return "player_" .. player.UserId
end

function DataService.Snapshot(player: Player)
	local data = profiles[player]
	if not data then
		return nil
	end
	return {
		money = data.money,
		rod = data.rod,
		ownedRods = data.ownedRods,
		cooler = data.cooler,
		coolerSlots = Config.CoolerSlots,
		journal = data.journal,
		stats = data.stats,
		day = data.day,
		restaurant = data.restaurant,
	}
end

function DataService.Push(player: Player)
	local snapshot = DataService.Snapshot(player)
	if snapshot then
		Remotes.DataChanged:FireClient(player, snapshot)
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	local money = leaderstats and leaderstats:FindFirstChild("Money")
	if money and profiles[player] then
		money.Value = profiles[player].money
	end
end

function DataService.Get(player: Player)
	return profiles[player]
end

function DataService.WaitFor(player: Player, timeout: number?)
	local deadline = os.clock() + (timeout or 15)
	while not profiles[player] and player.Parent and os.clock() < deadline do
		task.wait(0.1)
	end
	return profiles[player]
end

function DataService.AddMoney(player: Player, amount: number)
	local data = profiles[player]
	if not data then
		return
	end
	data.money += amount
	if amount > 0 then
		data.stats.totalEarned += amount
	end
	DataService.Push(player)
end

function DataService.AddToCooler(player: Player, entry): boolean
	local data = profiles[player]
	if not data or #data.cooler >= Config.CoolerSlots then
		return false
	end
	table.insert(data.cooler, entry)
	return true
end

-- Records a catch in the journal. Returns true if it is a new species.
function DataService.RecordCatch(player: Player, fishId: string, weight: number): boolean
	local data = profiles[player]
	if not data then
		return false
	end
	local page = data.journal[fishId]
	local isNew = page == nil
	if isNew then
		page = { caught = 0, heaviest = 0 }
		data.journal[fishId] = page
	end
	page.caught += 1
	page.heaviest = math.max(page.heaviest, weight)
	data.stats.totalCaught += 1
	return isNew
end

-- Counts a catch toward today's summary.
function DataService.RecordDaily(player: Player, name: string, weight: number, value: number)
	local today = daily[player]
	if not today then
		today = { caught = 0, best = nil }
		daily[player] = today
	end
	today.caught += 1
	if not today.best or value > today.best.value then
		today.best = { name = name, weight = weight, value = value }
	end
end

function DataService.TakeDaily(player: Player)
	local today = daily[player] or { caught = 0, best = nil }
	daily[player] = nil
	return today
end

function DataService.TakeCooler(player: Player)
	local data = profiles[player]
	if not data then
		return {}
	end
	local items = data.cooler
	data.cooler = {}
	return items
end

local function save(player: Player)
	local data = profiles[player]
	if not data or not store or not canSave[player] then
		return
	end
	local ok, err = retry(function()
		store:UpdateAsync(key(player), function()
			return data
		end)
	end)
	if not ok then
		warn("[DataService] Save failed for", player.Name, err)
	end
end

local function load(player: Player)
	local data
	if store then
		local ok, result = retry(function()
			return store:GetAsync(key(player))
		end)
		if ok then
			data = result
			canSave[player] = true
		else
			-- Never overwrite a save we could not read.
			warn("[DataService] Load failed for", player.Name, result)
			canSave[player] = false
		end
	end
	if not player.Parent then
		return
	end

	profiles[player] = reconcile(data or defaultData())

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local money = Instance.new("IntValue")
	money.Name = "Money"
	money.Value = profiles[player].money
	money.Parent = leaderstats
	leaderstats.Parent = player

	DataService.Push(player)
end

function DataService.Start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player] = nil
		canSave[player] = nil
		daily[player] = nil
	end)

	game:BindToClose(function()
		local threads = {}
		for _, player in Players:GetPlayers() do
			table.insert(threads, task.spawn(save, player))
		end
		task.wait(3)
	end)

	task.spawn(function()
		while true do
			task.wait(Config.AutosaveInterval)
			for _, player in Players:GetPlayers() do
				task.spawn(save, player)
			end
		end
	end)

	Remotes.GetData.OnServerInvoke = function(player)
		DataService.WaitFor(player)
		return DataService.Snapshot(player)
	end
end

return DataService
