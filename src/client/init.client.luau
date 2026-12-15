-- Client entry point: loading screen, UI, then the controllers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared").Remotes)
local Hud = require(script.UI.Hud)
local ReelMinigame = require(script.UI.ReelMinigame)
local PhaseCard = require(script.UI.PhaseCard)
local CustomizePanel = require(script.UI.CustomizePanel)
local RodShop = require(script.UI.RodShop)
local LoadingScreen = require(script.UI.LoadingScreen)
local FishingController = require(script.Controllers.FishingController)
local LightingController = require(script.Controllers.LightingController)
local PhaseController = require(script.Controllers.PhaseController)
local AmbientController = require(script.Controllers.AmbientController)

task.spawn(LoadingScreen.Run)

Hud.Build()
ReelMinigame.Init()
PhaseCard.Init()
CustomizePanel.Init()
RodShop.Init()
LightingController.Start()
FishingController.Start()
AmbientController.Start()

local function onData(snapshot)
	Hud.SetData(snapshot)
	FishingController.OnData(snapshot)
	PhaseController.OnData(snapshot)
	CustomizePanel.OnData(snapshot)
	RodShop.OnData(snapshot)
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
	-- Phase cards wait until the island has loaded.
	while not ReplicatedStorage:GetAttribute("WorldReady") do
		task.wait(0.2)
	end
	task.wait(1.2)
	PhaseController.Start()
end)
