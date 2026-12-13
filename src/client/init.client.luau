-- Client entry point: builds the UI, then starts the controllers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared").Remotes)
local Hud = require(script.UI.Hud)
local ReelMinigame = require(script.UI.ReelMinigame)
local FishingController = require(script.Controllers.FishingController)

Hud.Build()
ReelMinigame.Init()
FishingController.Start()

local function onData(snapshot)
	Hud.SetData(snapshot)
	FishingController.OnData(snapshot)
end

Remotes.DataChanged.OnClientEvent:Connect(onData)
Remotes.Notify.OnClientEvent:Connect(Hud.Toast)

task.spawn(function()
	local ok, snapshot = pcall(function()
		return Remotes.GetData:InvokeServer()
	end)
	if ok then
		onData(snapshot)
	end
end)
