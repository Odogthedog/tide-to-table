-- Side panel for restaurant colours and building tiers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Theme = require(script.Parent.Theme)

local CustomizePanel = {}

local CATEGORIES = { "Walls", "Trim", "Roof", "Accent" }

local gui: ScreenGui
local panel: Frame
local body: ScrollingFrame
local snapshot = nil
local open = false

local function formatMoney(n: number): string
	local s = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if s:sub(1, 1) == "," then
		s = s:sub(2)
	end
	return "$" .. s
end

local function header(order: number, text: string)
	local l = Instance.new("TextLabel")
	l.LayoutOrder = order
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, 22)
	l.Text = string.upper(text)
	l.TextSize = 13
	l.FontFace = Theme.SemiBold
	l.TextColor3 = Theme.Colors.SubText
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = body
end

local function render()
	for _, child in body:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if not snapshot then
		return
	end
	local current = snapshot.restaurant
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	for _, category in CATEGORIES do
		header(nextOrder(), category)
		local row = Instance.new("Frame")
		row.LayoutOrder = nextOrder()
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 0, 48)
		row.Parent = body
		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.Padding = UDim.new(0, 10)
		rowLayout.Parent = row
		for _, option in Config.Restaurant.Palettes[category] do
			local selected = current.colors[category] == option.id
			local swatch = Instance.new("TextButton")
			swatch.Text = ""
			swatch.AutoButtonColor = true
			swatch.Size = UDim2.fromOffset(38, 38)
			swatch.BackgroundColor3 = option.color
			swatch.BorderSizePixel = 0
			swatch.Parent = row
			Theme.corner(swatch, 99)
			local stroke = Theme.stroke(swatch, selected and 3 or 1, selected and 0 or 0.7)
			stroke.Color = selected and Color3.new(1, 1, 1) or Color3.fromRGB(0, 0, 0)
			swatch.MouseEnter:Connect(function()
				swatch:SetAttribute("Hover", true)
			end)
			swatch.Activated:Connect(function()
				Remotes.CustomizeRestaurant:FireServer(category, option.id)
				current.colors[category] = option.id -- show the choice straight away
				render()
			end)
		end
	end

	header(nextOrder(), "Building")
	for _, tier in Config.Restaurant.Tiers do
		local owned = tier.id <= current.tier
		local isCurrent = tier.id == current.tier
		local card = Instance.new("Frame")
		card.LayoutOrder = nextOrder()
		card.Size = UDim2.new(1, 0, 0, 78)
		card.BackgroundColor3 = Color3.new(1, 1, 1)
		card.BackgroundTransparency = isCurrent and 0.88 or 0.95
		card.BorderSizePixel = 0
		card.Parent = body
		Theme.corner(card, 12)
		local stroke = Theme.stroke(card, 1, isCurrent and 0.4 or 0.85)
		stroke.Color = Color3.new(1, 1, 1)
		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.fromOffset(14, 10)
		name.Size = UDim2.new(1, -130, 0, 22)
		name.Text = tier.name
		name.TextSize = 17
		name.FontFace = Theme.SemiBold
		name.TextColor3 = Theme.Colors.Text
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Parent = card
		local blurb = Instance.new("TextLabel")
		blurb.BackgroundTransparency = 1
		blurb.Position = UDim2.fromOffset(14, 34)
		blurb.Size = UDim2.new(1, -130, 0, 36)
		blurb.Text = tier.blurb
		blurb.TextSize = 13
		blurb.TextWrapped = true
		blurb.FontFace = Theme.Body
		blurb.TextColor3 = Theme.Colors.SubText
		blurb.TextXAlignment = Enum.TextXAlignment.Left
		blurb.TextYAlignment = Enum.TextYAlignment.Top
		blurb.Parent = card

		local status = Instance.new("TextLabel")
		status.BackgroundTransparency = 1
		status.AnchorPoint = Vector2.new(1, 0)
		status.Position = UDim2.new(1, -14, 0, 10)
		status.Size = UDim2.fromOffset(110, 20)
		status.TextSize = 13
		status.FontFace = Theme.SemiBold
		status.TextXAlignment = Enum.TextXAlignment.Right
		status.Parent = card
		if isCurrent then
			status.Text = "CURRENT"
			status.TextColor3 = Theme.Colors.Money
		elseif owned then
			status.Text = "OWNED"
			status.TextColor3 = Theme.Colors.SubText
		else
			status.Text = formatMoney(tier.price)
			status.TextColor3 = Theme.Colors.Warning
		end

		if RunService:IsStudio() and not isCurrent then
			local preview = Theme.button({
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -12, 1, -10),
				Size = UDim2.fromOffset(96, 28),
				Text = "Preview",
				TextSize = 14,
				Parent = card,
			})
			preview.Activated:Connect(function()
				Remotes.DevCommand:FireServer("tier", tier.id)
			end)
		elseif not owned then
			local soon = Instance.new("TextLabel")
			soon.BackgroundTransparency = 1
			soon.AnchorPoint = Vector2.new(1, 1)
			soon.Position = UDim2.new(1, -14, 1, -12)
			soon.Size = UDim2.fromOffset(110, 18)
			soon.Text = "Upgrades soon"
			soon.TextSize = 12
			soon.FontFace = Theme.Body
			soon.TextColor3 = Theme.Colors.SubText
			soon.TextXAlignment = Enum.TextXAlignment.Right
			soon.Parent = card
		end
	end
end

function CustomizePanel.Init()
	gui = Instance.new("ScreenGui")
	gui.Name = "Customize"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	panel = Theme.panel({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 420, 0.5, 0),
		Size = UDim2.new(0, 380, 1, -140),
		Active = true,
		Parent = gui,
	})
	Theme.corner(panel, 18)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(22, 18)
	title.Size = UDim2.new(1, -80, 0, 32)
	title.Text = "Customize"
	title.TextSize = 28
	title.FontFace = Theme.Bold
	title.TextColor3 = Theme.Colors.Text
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel

	local subtitle = Instance.new("TextLabel")
	subtitle.Name = "Subtitle"
	subtitle.BackgroundTransparency = 1
	subtitle.Position = UDim2.fromOffset(22, 50)
	subtitle.Size = UDim2.new(1, -44, 0, 20)
	subtitle.TextSize = 15
	subtitle.FontFace = Theme.Body
	subtitle.TextColor3 = Theme.Colors.SubText
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.Parent = panel

	local close = Theme.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 18),
		Size = UDim2.fromOffset(36, 36),
		Text = "×",
		TextSize = 22,
		BackgroundTransparency = 0.85,
		TextColor3 = Theme.Colors.Text,
		Parent = panel,
	})
	close.Activated:Connect(function()
		CustomizePanel.Close()
	end)

	body = Instance.new("ScrollingFrame")
	body.Position = UDim2.fromOffset(22, 86)
	body.Size = UDim2.new(1, -44, 1, -100)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.ScrollBarThickness = 3
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.CanvasSize = UDim2.new()
	body.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = body

	Remotes.OpenCustomize.OnClientEvent:Connect(CustomizePanel.Open)
end

function CustomizePanel.OnData(data)
	snapshot = data
	if open then
		render()
	end
end

function CustomizePanel.Open()
	open = true
	local subtitle = panel:FindFirstChild("Subtitle") :: TextLabel
	subtitle.Text = ReplicatedStorage:GetAttribute("RestaurantName") or ""
	render()
	TweenService:Create(panel, TweenInfo.new(0.35, Enum.EasingStyle.Quint), { Position = UDim2.new(1, -20, 0.5, 0) }):Play()
end

function CustomizePanel.Close()
	open = false
	TweenService:Create(panel, TweenInfo.new(0.3, Enum.EasingStyle.Quint), { Position = UDim2.new(1, 420, 0.5, 0) }):Play()
end

return CustomizePanel
