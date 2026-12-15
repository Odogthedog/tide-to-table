-- The field guide: every species by habitat, with where and when it bites,
-- how hard it fights, and what it's worth. Fish you haven't caught yet show
-- as "???" but still give their habitat and time, so you know where to look.
-- Opens with G or the small book button under the clock.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local FishData = require(ReplicatedStorage:WaitForChild("Shared").FishData)
local Theme = require(script.Parent.Theme)

local FieldGuide = {}

local gui: ScreenGui
local list: ScrollingFrame
local countLabel: TextLabel
local tabs: { [string]: TextButton } = {}
local journal = {}
local habitat = "Pond"

local function text(props): TextLabel
	local l = Theme.label(props)
	l.TextScaled = false
	return l
end

local function stars(n: number): string
	return string.rep("★", n) .. string.rep("☆", 5 - n)
end

local function render()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local found, total = 0, 0
	for _, f in FishData.Fish do
		total += 1
		if journal[f.id] then
			found += 1
		end
	end
	countLabel.Text = string.format("%d / %d species", found, total)

	for name, tab in tabs do
		local active = name == habitat
		tab.BackgroundTransparency = active and 0 or 0.85
		tab.TextColor3 = active and Color3.fromRGB(14, 20, 28) or Theme.Colors.Text
	end

	local order = 0
	for _, rarityName in FishData.RarityOrder do
		for _, f in FishData.Fish do
			if f.rarity == rarityName and table.find(f.habitats, habitat) then
				order += 1
				local page = journal[f.id]
				local rarity = FishData.Rarities[f.rarity]
				local row = Instance.new("Frame")
				row.LayoutOrder = order
				row.Size = UDim2.new(1, -8, 0, 52)
				row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				row.BackgroundTransparency = 0.94
				row.BorderSizePixel = 0
				row.Parent = list
				Theme.corner(row, 8)

				local stripe = Instance.new("Frame")
				stripe.Size = UDim2.new(0, 3, 1, -14)
				stripe.Position = UDim2.fromOffset(8, 7)
				stripe.BackgroundColor3 = rarity.color
				stripe.BorderSizePixel = 0
				stripe.Parent = row

				local swatch = Instance.new("Frame")
				swatch.Size = UDim2.fromOffset(30, 14)
				swatch.Position = UDim2.fromOffset(20, 19)
				swatch.BackgroundColor3 = page and f.color or Color3.fromRGB(60, 66, 76)
				swatch.BorderSizePixel = 0
				swatch.Parent = row
				Theme.corner(swatch, 7)

				text({
					Position = UDim2.fromOffset(62, 7),
					Size = UDim2.fromOffset(250, 20),
					Text = page and f.name or "???",
					TextSize = 16,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = row,
				})
				local others = {}
				for _, h in f.habitats do
					table.insert(others, FishData.Habitats[h].short)
				end
				text({
					Position = UDim2.fromOffset(62, 28),
					Size = UDim2.fromOffset(330, 16),
					Text = string.format("%s  ·  %s  ·  %s", f.rarity, table.concat(others, ", "), FishData.timesText(f.times)),
					FontFace = Theme.Body,
					TextSize = 13,
					TextColor3 = Theme.Colors.SubText,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = row,
				})
				text({
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -12, 0, 7),
					Size = UDim2.fromOffset(160, 20),
					Text = stars(FishData.stars(f)),
					TextSize = 14,
					TextColor3 = Theme.Colors.Warning,
					TextXAlignment = Enum.TextXAlignment.Right,
					Parent = row,
				})
				text({
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -12, 0, 28),
					Size = UDim2.fromOffset(200, 16),
					Text = page and string.format("$%d  ·  best %.1f kg", f.basePrice, page.heaviest or 0) or string.format("~$%d", f.basePrice),
					FontFace = Theme.Body,
					TextSize = 13,
					TextColor3 = page and Theme.Colors.Money or Theme.Colors.SubText,
					TextXAlignment = Enum.TextXAlignment.Right,
					Parent = row,
				})
			end
		end
	end
end

function FieldGuide.Init()
	gui = Instance.new("ScreenGui")
	gui.Name = "FieldGuide"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local panel = Theme.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(620, 470),
		BackgroundTransparency = 0.1,
		Parent = gui,
	})
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(620, 470)
	constraint.Parent = panel
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local function fit()
		local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
		scale.Scale = math.min(1, (view.X - 20) / 620, (view.Y - 60) / 470)
	end
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	text({
		Position = UDim2.fromOffset(20, 14),
		Size = UDim2.fromOffset(300, 26),
		Text = "Field Guide",
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})
	countLabel = text({
		Position = UDim2.fromOffset(20, 40),
		Size = UDim2.fromOffset(300, 16),
		Text = "",
		FontFace = Theme.Body,
		TextSize = 13,
		TextColor3 = Theme.Colors.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})
	local close = Theme.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 14),
		Size = UDim2.fromOffset(32, 32),
		Text = "✕",
		TextSize = 16,
		BackgroundTransparency = 0.85,
		TextColor3 = Theme.Colors.Text,
		Parent = panel,
	})
	close.Activated:Connect(FieldGuide.Close)

	local tabRow = Instance.new("Frame")
	tabRow.BackgroundTransparency = 1
	tabRow.Position = UDim2.fromOffset(20, 66)
	tabRow.Size = UDim2.new(1, -40, 0, 30)
	tabRow.Parent = panel
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabRow
	for i, name in FishData.HabitatOrder do
		local tab = Theme.button({
			LayoutOrder = i,
			Size = UDim2.fromOffset(132, 30),
			Text = FishData.Habitats[name].name,
			TextSize = 14,
			Parent = tabRow,
		})
		tab.Activated:Connect(function()
			habitat = name
			render()
		end)
		tabs[name] = tab
	end

	list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(16, 106)
	list.Size = UDim2.new(1, -24, 1, -146)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 4
	list.ScrollBarImageTransparency = 0.6
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	text({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 20, 1, -12),
		Size = UDim2.new(1, -40, 0, 16),
		Text = "★ = how hard it fights. A fish stronger than your rod is much harder to land.",
		FontFace = Theme.Body,
		TextSize = 12,
		TextColor3 = Theme.Colors.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.G then
			FieldGuide.Toggle()
		elseif input.KeyCode == Enum.KeyCode.Escape and gui.Enabled then
			FieldGuide.Close()
		end
	end)
end

function FieldGuide.OnData(snapshot)
	if snapshot and snapshot.journal then
		journal = snapshot.journal
		if gui.Enabled then
			render()
		end
	end
end

function FieldGuide.Open()
	render()
	gui.Enabled = true
end

function FieldGuide.Close()
	gui.Enabled = false
end

function FieldGuide.Toggle()
	if gui.Enabled then
		FieldGuide.Close()
	else
		FieldGuide.Open()
	end
end

return FieldGuide
