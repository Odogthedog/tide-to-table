-- One place that defines every client/server remote.
-- The server creates them; clients wait for them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EVENTS = {
	"CastRequest", -- client -> server (target: Vector3)
	"HookRequest", -- client -> server
	"ReelResult", -- client -> server (success: boolean)
	"CancelFishing", -- client -> server
	"FishingState", -- server -> client (state: string, info: table?)
	"Notify", -- server -> client (text: string, kind: string?)
	"DataChanged", -- server -> client (snapshot: table)
	"DaySummary", -- server -> client (summary: table)
	"TravelRequest", -- client -> server (destination: string)
	"OpenCustomize", -- server -> client
	"CustomizeRestaurant", -- client -> server (category: string, optionId: string)
	"DevCommand", -- client -> server, Studio only (command: string, arg: any)
	"OpenShop", -- server -> client
	"BuyRod", -- client -> server (rodId: string)
	"EquipRod", -- client -> server (rodId: string)
}

local FUNCTIONS = {
	"GetData", -- client -> server, returns snapshot
}

local Remotes = {}

local folder
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
	end
	for _, name in EVENTS do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
	for _, name in FUNCTIONS do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteFunction")
			remote.Name = name
			remote.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

for _, name in EVENTS do
	Remotes[name] = folder:WaitForChild(name)
end
for _, name in FUNCTIONS do
	Remotes[name] = folder:WaitForChild(name)
end

return Remotes
