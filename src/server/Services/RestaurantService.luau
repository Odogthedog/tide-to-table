-- Builds the host's restaurant at the coast and handles customization.
-- The game is single-player by default, so the restaurant belongs to the
-- first player on the server (the host).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)
local DayCycleService = require(script.Parent.DayCycleService)
local RestaurantBuilder = require(script.Parent.Parent.World.RestaurantBuilder)

local RestaurantService = {}

local owner: Player? = nil
local current: Model? = nil
local pendingRebuild = false

local function ownerState()
	local data = owner and DataService.Get(owner)
	if data then
		return data.restaurant.tier, data.restaurant.colors
	end
	return 1, Config.Restaurant.DefaultColors
end

local function rebuild()
	local tier, colors = ownerState()
	local model, board = RestaurantBuilder.Build(tier, colors)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Customize"
	prompt.ObjectText = "Restaurant"
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = board
	prompt.Triggered:Connect(function(player)
		Remotes.OpenCustomize:FireClient(player)
	end)

	if current then
		current:Destroy()
	end
	model.Parent = workspace
	current = model

	local info = Config.Restaurant.Tiers[tier]
	ReplicatedStorage:SetAttribute("RestaurantTier", tier)
	ReplicatedStorage:SetAttribute("RestaurantName", info.name)

	-- Match the lights to the time of day straight away.
	local night = DayCycleService.IsNight()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("OnMaterial") then
			DayCycleService.ApplyLight(d, night)
		end
	end
end

-- Coalesce quick clicks in the customize panel into one rebuild.
local function scheduleRebuild()
	if pendingRebuild then
		return
	end
	pendingRebuild = true
	task.delay(0.3, function()
		pendingRebuild = false
		rebuild()
	end)
end

local function isValidOption(category: string, id: string): boolean
	local palette = Config.Restaurant.Palettes[category]
	if not palette then
		return false
	end
	for _, option in palette do
		if option.id == id then
			return true
		end
	end
	return false
end

function RestaurantService.SetTier(tier: number)
	local data = owner and DataService.Get(owner)
	if not data or not Config.Restaurant.Tiers[tier] then
		return
	end
	data.restaurant.tier = tier
	DataService.Push(owner :: Player)
	scheduleRebuild()
end

function RestaurantService.Start()
	rebuild()

	local function claim(player: Player)
		if owner and owner.Parent then
			return
		end
		owner = player
		DataService.WaitFor(player)
		if owner == player then
			rebuild()
		end
	end
	Players.PlayerAdded:Connect(claim)
	for _, player in Players:GetPlayers() do
		task.spawn(claim, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		if player == owner then
			owner = nil
			local nextPlayer = Players:GetPlayers()[1]
			if nextPlayer and nextPlayer ~= player then
				task.spawn(claim, nextPlayer)
			end
		end
	end)

	Remotes.CustomizeRestaurant.OnServerEvent:Connect(function(player, category, optionId)
		if player ~= owner or typeof(category) ~= "string" or typeof(optionId) ~= "string" then
			return
		end
		if not isValidOption(category, optionId) then
			return
		end
		local data = DataService.Get(player)
		if not data then
			return
		end
		data.restaurant.colors[category] = optionId
		DataService.Push(player)
		scheduleRebuild()
	end)

	-- Testing helpers, only in Roblox Studio.
	Remotes.DevCommand.OnServerEvent:Connect(function(player, command, arg)
		if not RunService:IsStudio() then
			return
		end
		if command == "tier" and typeof(arg) == "number" then
			if player ~= owner then
				owner = player
			end
			RestaurantService.SetTier(math.clamp(math.floor(arg), 1, #Config.Restaurant.Tiers))
		elseif command == "skip" then
			DayCycleService.Skip()
		elseif command == "money" then
			DataService.AddMoney(player, 5000)
		end
	end)
end

return RestaurantService
