-- The Tackle Shop panel: compare rods, buy them, and pick which one to use.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Theme = require(script.Parent.Theme)

local RodShop = {}

local gui: ScreenGui
local panel: Frame
local list: ScrollingFrame
local moneyLabel: TextLabel
local snapshot = nil
local open = false

-- The best value of each stat, to scale the bars.
local MAX = { power = 10, zoneSize = 0.32, reelSpeed = 1.75, control = 1.45, luck = 1.8, maxCastDistance = 92 }
local STATS = {
	{ key = "power", label = "Strength" },
	{ key = "zoneSize", label = "Catch zone" },
	{ key = "reelSpeed", label = "Reel speed" },
	{ key = "control", label = "Control" },
	{ key = "luck", label = "Luck" },
	{ key = "maxCastDistance", label = "Cast range" },
}

local function formatMoney(n: number): string
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if s:sub(1, 1) == "," then
		s = s:sub(2)
	end
	return "$" .. s
end

local function sortedRods()
	local rods = {}
	for id, rod in Config.Rods do
		table.insert(rods, { id = id, rod = rod })
	end
	table.sort(rods, function(a, b)
		return a.rod.order < b.rod.order
	end)
	return rods
end

local function render()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if not snapshot then
		return
	end
	moneyLabel.Text = formatMoney(snapshot.money)
	for i, entry in sortedRods() do
		local id, rod = entry.id, entry.rod
		local owned = snapshot.ownedRods and snapshot.ownedRods[id]
		local equipped = snapshot.rod == id

		local card = Instance.new("Frame")
		card.LayoutOrder = i
		card.Size = UDim2.new(1, -6, 0, 150)
		card.BackgroundColor3 = Color3.new(1, 1, 1)
		card.BackgroundTransparency = equipped and 0.88 or 0.95
		card.BorderSizePixel = 0
		card.Parent = list
		Theme.corner(card, 12)
		local stroke = Theme.stroke(card, 1, equipped and 0.4 or 0.85)
		stroke.Color = Color3.new(1, 1, 1)

		local swatch = Instance.new("Frame")
		swatch.Position = UDim2.fromOffset(14, 16)
		swatch.Size = UDim2.fromOffset(6, 40)
		swatch.BackgroundColor3 = rod.color
		swatch.BorderSizePixel = 0
		swatch.Parent = card
		Theme.corner(swatch, 3)

		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.fromOffset(30, 12)
		name.Size = UDim2.new(1, -170, 0, 22)
		name.Text = rod.name
		name.TextSize = 18
		name.FontFace = Theme.Bold
		name.TextColor3 = Theme.Colors.Text
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Parent = card

		local blurb = Instance.new("TextLabel")
		blurb.BackgroundTransparency = 1
		blurb.Position = UDim2.fromOffset(30, 34)
		blurb.Size = UDim2.new(1, -170, 0, 22)
		blurb.Text = rod.blurb
		blurb.TextSize = 13
		blurb.TextWrapped = true
		blurb.FontFace = Theme.Body
		blurb.TextColor3 = Theme.Colors.SubText
		blurb.TextXAlignment = Enum.TextXAlignment.Left
		blurb.Parent = card

		for k, stat in STATS do
			local y = 62 + (k - 1) * 16
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Position = UDim2.fromOffset(30, y)
			l.Size = UDim2.fromOffset(90, 14)
			l.Text = stat.label
			l.TextSize = 12
			l.FontFace = Theme.Body
			l.TextColor3 = Theme.Colors.SubText
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.Parent = card
			local track = Instance.new("Frame")
			track.Position = UDim2.fromOffset(122, y + 5)
			track.Size = UDim2.new(1, -270, 0, 4)
			track.BackgroundColor3 = Color3.new(1, 1, 1)
			track.BackgroundTransparency = 0.85
			track.BorderSizePixel = 0
			track.Parent = card
			Theme.corner(track, 2)
			local fill = Instance.new("Frame")
			fill.Size = UDim2.fromScale(math.clamp(rod[stat.key] / MAX[stat.key], 0.05, 1), 1)
			fill.BackgroundColor3 = rod.color:Lerp(Color3.new(1, 1, 1), 0.3)
			fill.BorderSizePixel = 0
			fill.Parent = track
			Theme.corner(fill, 2)
		end

		local action = Theme.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(120, 40),
			TextSize = 16,
			Parent = card,
		})
		if equipped then
			action.Text = "Equipped"
			action.AutoButtonColor = false
			action.BackgroundTransparency = 0.85
			action.TextColor3 = Theme.Colors.Money
		elseif owned then
			action.Text = "Equip"
			action.Activated:Connect(function()
				Remotes.EquipRod:FireServer(id)
			end)
		else
			local affordable = snapshot.money >= rod.price
			action.Text = formatMoney(rod.price)
			if not affordable then
				action.BackgroundTransparency = 0.85
				action.TextColor3 = Theme.Colors.Warning
			end
			action.Activated:Connect(function()
				Remotes.BuyRod:FireServer(id)
			end)
		end
	end
end

function RodShop.Init()
	gui = Instance.new("ScreenGui")
	gui.Name = "RodShop"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	panel = Theme.panel({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 520, 0.5, 0),
		Size = UDim2.new(0, 480, 1, -140),
		Active = true,
		Parent = gui,
	})
	Theme.corner(panel, 18)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(22, 18)
	title.Size = UDim2.new(1, -80, 0, 32)
	title.Text = "Tackle Shop"
	title.TextSize = 28
	title.FontFace = Theme.Bold
	title.TextColor3 = Theme.Colors.Text
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel

	moneyLabel = Instance.new("TextLabel")
	moneyLabel.BackgroundTransparency = 1
	moneyLabel.Position = UDim2.fromOffset(22, 50)
	moneyLabel.Size = UDim2.new(1, -44, 0, 20)
	moneyLabel.TextSize = 15
	moneyLabel.FontFace = Theme.SemiBold
	moneyLabel.TextColor3 = Theme.Colors.Money
	moneyLabel.TextXAlignment = Enum.TextXAlignment.Left
	moneyLabel.Parent = panel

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
	close.Activated:Connect(RodShop.Close)

	list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(22, 84)
	list.Size = UDim2.new(1, -38, 1, -98)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 3
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	Remotes.OpenShop.OnClientEvent:Connect(RodShop.Open)
end

function RodShop.OnData(data)
	snapshot = data
	if open then
		render()
	end
end

function RodShop.Open()
	open = true
	render()
	TweenService:Create(panel, TweenInfo.new(0.35, Enum.EasingStyle.Quint), { Position = UDim2.new(1, -20, 0.5, 0) }):Play()
end

function RodShop.Close()
	open = false
	TweenService:Create(panel, TweenInfo.new(0.3, Enum.EasingStyle.Quint), { Position = UDim2.new(1, 520, 0.5, 0) }):Play()
end

return RodShop
