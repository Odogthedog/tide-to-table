-- Shown while the server builds the island the first time.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local LoadingScreen = {}

function LoadingScreen.Run()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "Loading"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 100
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(10, 16, 24)
	bg.BorderSizePixel = 0
	bg.Parent = gui
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.fromRGB(16, 60, 80), Color3.fromRGB(8, 12, 18))
	gradient.Parent = bg

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.45)
	title.Size = UDim2.fromOffset(600, 80)
	title.Text = "Tide to Table"
	title.TextSize = 64
	title.FontFace = Theme.Bold
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Parent = bg

	local stage = Instance.new("TextLabel")
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0)
	stage.Position = UDim2.new(0.5, 0, 0.45, 50)
	stage.Size = UDim2.fromOffset(400, 24)
	stage.TextSize = 16
	stage.FontFace = Theme.Body
	stage.TextColor3 = Theme.Colors.SubText
	stage.Text = "Loading"
	stage.Parent = bg

	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.new(0.5, 0, 0.45, 86)
	track.Size = UDim2.fromOffset(240, 3)
	track.BackgroundColor3 = Color3.new(1, 1, 1)
	track.BackgroundTransparency = 0.85
	track.BorderSizePixel = 0
	track.Parent = bg
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 200, 90)
	fill.BorderSizePixel = 0
	fill.Parent = track

	while not ReplicatedStorage:GetAttribute("WorldReady") or not player.Character do
		stage.Text = ReplicatedStorage:GetAttribute("WorldStage") or "Loading"
		local p = ReplicatedStorage:GetAttribute("WorldProgress") or 0
		fill.Size = UDim2.fromScale(math.clamp(p, 0, 1), 1)
		task.wait(0.1)
	end
	fill.Size = UDim2.fromScale(1, 1)
	task.wait(0.4)

	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad)
	TweenService:Create(bg, info, { BackgroundTransparency = 1 }):Play()
	for _, l in { title, stage } do
		TweenService:Create(l, info, { TextTransparency = 1 }):Play()
	end
	TweenService:Create(track, info, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(fill, info, { BackgroundTransparency = 1 }):Play()
	task.wait(0.9)
	gui:Destroy()
end

return LoadingScreen
