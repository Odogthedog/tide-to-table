-- The minimal full-screen card shown between phases and at the end of a day.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local PhaseCard = {}

local gui: ScreenGui
local root: Frame
local blur: BlurEffect
local token = 0

type Tile = { label: string, value: string }
type Button = { text: string, primary: boolean?, onClick: (() -> ())? }
export type CardSpec = {
	eyebrow: string,
	title: string,
	subtitle: string,
	accent: Color3,
	tiles: { Tile },
	buttons: { Button },
	duration: number?,
}

local function clear()
	for _, child in root:GetChildren() do
		if not child:IsA("UIGradient") then
			child:Destroy()
		end
	end
end

function PhaseCard.Init()
	gui = Instance.new("ScreenGui")
	gui.Name = "PhaseCard"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 10
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.fromRGB(8, 12, 18)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Active = true -- swallow clicks so they don't cast the rod
	root.Parent = gui
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(1, 0.5),
	})
	gradient.Parent = root

	blur = Instance.new("BlurEffect")
	blur.Name = "PhaseBlur"
	blur.Size = 0
	blur.Parent = Lighting
end

function PhaseCard.Hide()
	token += 1
	local my = token
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad)
	TweenService:Create(root, info, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(blur, info, { Size = 0 }):Play()
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			TweenService:Create(d, info, { TextTransparency = 1 }):Play()
		end
		if d:IsA("GuiObject") and d.BackgroundTransparency < 1 then
			TweenService:Create(d, info, { BackgroundTransparency = 1 }):Play()
		end
		if d:IsA("UIStroke") then
			TweenService:Create(d, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(0.4, function()
		if token == my then
			gui.Enabled = false
		end
	end)
end

function PhaseCard.Show(spec: CardSpec)
	token += 1
	local my = token
	clear()
	gui.Enabled = true

	local column = Instance.new("Frame")
	column.AnchorPoint = Vector2.new(0.5, 0.5)
	column.Position = UDim2.fromScale(0.5, 0.5)
	column.Size = UDim2.fromOffset(600, 420)
	column.BackgroundTransparency = 1
	column.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 10)
	layout.Parent = column
	local sizeLimit = Instance.new("UIScale")
	sizeLimit.Parent = column
	local camera = workspace.CurrentCamera
	if camera then
		sizeLimit.Scale = math.clamp(camera.ViewportSize.X / 900, 0.6, 1)
	end

	local function text(order: number, value: string, size: number, font: Font, color: Color3, height: number)
		local l = Instance.new("TextLabel")
		l.LayoutOrder = order
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, 0, height)
		l.Text = value
		l.TextSize = size
		l.FontFace = font
		l.TextColor3 = color
		l.TextWrapped = true
		l.TextTransparency = 1
		l.Parent = column
		return l
	end

	local eyebrow = text(1, spec.eyebrow, 16, Theme.SemiBold, spec.accent, 22)
	local title = text(2, spec.title, 84, Theme.Bold, Theme.Colors.Text, 92)
	local line = Instance.new("Frame")
	line.LayoutOrder = 3
	line.Size = UDim2.fromOffset(48, 3)
	line.BackgroundColor3 = spec.accent
	line.BorderSizePixel = 0
	line.BackgroundTransparency = 1
	line.Parent = column
	local subtitle = text(4, spec.subtitle, 20, Theme.Body, Theme.Colors.SubText, 56)

	local tiles = Instance.new("Frame")
	tiles.LayoutOrder = 5
	tiles.BackgroundTransparency = 1
	tiles.Size = UDim2.new(1, 0, 0, 86)
	tiles.Parent = column
	local tileLayout = Instance.new("UIListLayout")
	tileLayout.FillDirection = Enum.FillDirection.Horizontal
	tileLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tileLayout.Padding = UDim.new(0, 12)
	tileLayout.Parent = tiles
	for _, tile in spec.tiles do
		local t = Instance.new("Frame")
		t.Size = UDim2.fromOffset(180, 80)
		t.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		t.BackgroundTransparency = 1
		t.BorderSizePixel = 0
		t.Parent = tiles
		t:SetAttribute("TargetTransparency", 0.93)
		Theme.corner(t, 14)
		local s = Theme.stroke(t, 1, 1)
		s:SetAttribute("Target", 0.85)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(16, 12)
		label.Size = UDim2.new(1, -32, 0, 16)
		label.Text = string.upper(tile.label)
		label.TextSize = 13
		label.FontFace = Theme.SemiBold
		label.TextColor3 = Theme.Colors.SubText
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextTransparency = 1
		label.Parent = t
		local value = Instance.new("TextLabel")
		value.BackgroundTransparency = 1
		value.Position = UDim2.fromOffset(16, 34)
		value.Size = UDim2.new(1, -32, 0, 30)
		value.Text = tile.value
		value.TextSize = 22
		value.TextScaled = false
		value.TextTruncate = Enum.TextTruncate.AtEnd
		value.FontFace = Theme.SemiBold
		value.TextColor3 = Theme.Colors.Text
		value.TextXAlignment = Enum.TextXAlignment.Left
		value.TextTransparency = 1
		value.Parent = t
	end

	local buttons = Instance.new("Frame")
	buttons.LayoutOrder = 6
	buttons.BackgroundTransparency = 1
	buttons.Size = UDim2.new(1, 0, 0, 64)
	buttons.Parent = column
	local buttonLayout = Instance.new("UIListLayout")
	buttonLayout.FillDirection = Enum.FillDirection.Horizontal
	buttonLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	buttonLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	buttonLayout.Padding = UDim.new(0, 12)
	buttonLayout.Parent = buttons
	for _, spec2 in spec.buttons do
		local b = Theme.button({
			Size = UDim2.fromOffset(190, 46),
			Text = spec2.text,
			BackgroundTransparency = 1,
			TextTransparency = 1,
			Parent = buttons,
		})
		if spec2.primary then
			b:SetAttribute("TargetTransparency", 0)
		else
			b.TextColor3 = Theme.Colors.Text
			b:SetAttribute("TargetTransparency", 0.88)
		end
		b.Activated:Connect(function()
			if spec2.onClick then
				spec2.onClick()
			end
			PhaseCard.Hide()
		end)
	end

	-- auto-dismiss progress line
	local duration = spec.duration or 9
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 1)
	track.Position = UDim2.new(0.5, 0, 1, -48)
	track.Size = UDim2.fromOffset(160, 2)
	track.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	track.BackgroundTransparency = 0.85
	track.BorderSizePixel = 0
	track.Parent = root
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = spec.accent
	fill.BorderSizePixel = 0
	fill.Parent = track
	TweenService:Create(fill, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()

	-- fade in, with a small rise on the column
	local info = TweenInfo.new(0.5, Enum.EasingStyle.Quint)
	TweenService:Create(root, info, { BackgroundTransparency = 0.25 }):Play()
	TweenService:Create(blur, info, { Size = 14 }):Play()
	column.Position = UDim2.new(0.5, 0, 0.5, 18)
	TweenService:Create(column, TweenInfo.new(0.7, Enum.EasingStyle.Quint), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	for i, l in { eyebrow, title, subtitle } do
		task.delay(0.06 * i, function()
			TweenService:Create(l, info, { TextTransparency = 0 }):Play()
		end)
	end
	TweenService:Create(line, info, { BackgroundTransparency = 0 }):Play()
	for _, d in column:GetDescendants() do
		if d:IsA("TextLabel") and d.Parent ~= column then
			TweenService:Create(d, info, { TextTransparency = 0 }):Play()
		elseif d:IsA("TextButton") then
			TweenService:Create(d, info, { TextTransparency = 0 }):Play()
		end
		local target = d:GetAttribute("TargetTransparency")
		if target and d:IsA("GuiObject") then
			TweenService:Create(d, info, { BackgroundTransparency = target }):Play()
		end
		local strokeTarget = d:GetAttribute("Target")
		if strokeTarget and d:IsA("UIStroke") then
			TweenService:Create(d, info, { Transparency = strokeTarget }):Play()
		end
	end

	task.delay(duration, function()
		if token == my then
			PhaseCard.Hide()
		end
	end)
end

function PhaseCard.IsOpen(): boolean
	return gui.Enabled
end

return PhaseCard
