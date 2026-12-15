-- Always-on screen: money, cooler, hints, toasts and the catch card.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local FishData = require(ReplicatedStorage:WaitForChild("Shared").FishData)
local Theme = require(script.Parent.Theme)

local Hud = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local moneyLabel: TextLabel
local coolerLabel: TextLabel
local hintLabel: TextLabel
local toastHolder: Frame
local catchCard: Frame
local powerFrame: Frame
local powerFill: Frame

local shownMoney = 0
local moneyTween: Tween?

local function formatMoney(n: number): string
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return "$" .. formatted
end

function Hud.IsTouch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

function Hud.Build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Top-right: money and cooler as plain text, no box. The clock sits
	-- under it (PhaseController), so everything stays in one corner.
	local stats = Instance.new("Frame")
	stats.Name = "Stats"
	stats.BackgroundTransparency = 1
	stats.AnchorPoint = Vector2.new(1, 0)
	stats.Position = UDim2.new(1, -18, 0, 8)
	stats.Size = UDim2.fromOffset(220, 48)
	stats.Parent = gui
	moneyLabel = Theme.label({
		Name = "Money",
		Size = UDim2.new(1, 0, 0, 28),
		Text = "$0",
		TextScaled = false,
		TextSize = 26,
		TextColor3 = Theme.Colors.Money,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = stats,
	})
	Theme.textShadow(moneyLabel)
	coolerLabel = Theme.label({
		Name = "Cooler",
		Position = UDim2.fromOffset(0, 28),
		Size = UDim2.new(1, 0, 0, 18),
		Text = "Cooler 0/10",
		TextScaled = false,
		TextSize = 14,
		FontFace = Theme.SemiBold,
		TextColor3 = Theme.Colors.SubText,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = stats,
	})
	Theme.textShadow(coolerLabel)

	-- Bottom hint, small and quiet, above the hotbar.
	hintLabel = Theme.label({
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -96),
		Size = UDim2.fromOffset(520, 20),
		Text = "",
		TextScaled = false,
		TextSize = 15,
		FontFace = Theme.SemiBold,
		TextTransparency = 0.15,
		Parent = gui,
	})
	Theme.textShadow(hintLabel)

	-- Cast power: a thin line.
	powerFrame = Instance.new("Frame")
	powerFrame.Name = "Power"
	powerFrame.AnchorPoint = Vector2.new(0.5, 1)
	powerFrame.Position = UDim2.new(0.5, 0, 1, -124)
	powerFrame.Size = UDim2.fromOffset(220, 6)
	powerFrame.BackgroundColor3 = Color3.fromRGB(10, 14, 20)
	powerFrame.BackgroundTransparency = 0.5
	powerFrame.BorderSizePixel = 0
	powerFrame.Visible = false
	powerFrame.Parent = gui
	Theme.corner(powerFrame, 3)
	powerFill = Instance.new("Frame")
	powerFill.Name = "Fill"
	powerFill.BorderSizePixel = 0
	powerFill.Size = UDim2.fromScale(0, 1)
	powerFill.BackgroundColor3 = Color3.new(1, 1, 1)
	powerFill.Parent = powerFrame
	Theme.corner(powerFill, 3)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 200, 255)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(120, 230, 120)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 210, 80)),
	})
	gradient.Parent = powerFill

	-- Toasts stack under the stats panel.
	toastHolder = Instance.new("Frame")
	toastHolder.Name = "Toasts"
	toastHolder.BackgroundTransparency = 1
	toastHolder.AnchorPoint = Vector2.new(0.5, 0)
	toastHolder.Position = UDim2.new(0.5, 0, 0, 10)
	toastHolder.Size = UDim2.fromOffset(460, 160)
	toastHolder.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = toastHolder

	-- Catch notifications stack just below the centre of the screen.
	catchCard = Instance.new("Frame")
	catchCard.Name = "CatchFeed"
	catchCard.BackgroundTransparency = 1
	catchCard.AnchorPoint = Vector2.new(0.5, 0)
	catchCard.Position = UDim2.fromScale(0.5, 0.64)
	catchCard.Size = UDim2.fromOffset(400, 150)
	catchCard.Parent = gui
	local feedLayout = Instance.new("UIListLayout")
	feedLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	feedLayout.SortOrder = Enum.SortOrder.LayoutOrder
	feedLayout.Padding = UDim.new(0, 6)
	feedLayout.Parent = catchCard
end

function Hud.SetData(snapshot)
	if not snapshot then
		return
	end
	if moneyTween then
		moneyTween:Cancel()
	end
	local counter = Instance.new("NumberValue")
	counter.Value = shownMoney
	counter.Changed:Connect(function(v)
		shownMoney = v
		moneyLabel.Text = formatMoney(v)
	end)
	local tween = TweenService:Create(counter, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Value = snapshot.money })
	moneyTween = tween
	tween:Play()

	local count = #snapshot.cooler
	coolerLabel.Text = string.format("Cooler %d/%d", count, snapshot.coolerSlots)
	coolerLabel.TextColor3 = (count >= snapshot.coolerSlots) and Theme.Colors.Danger or Theme.Colors.SubText
end

function Hud.SetHint(text: string)
	hintLabel.Text = text
end

function Hud.ShowPower(visible: boolean)
	powerFrame.Visible = visible
end

function Hud.SetPower(alpha: number)
	powerFill.Size = UDim2.fromScale(math.clamp(alpha, 0.02, 1), 1)
end

local KIND_COLORS = {
	info = Theme.Colors.Text,
	warning = Theme.Colors.Warning,
	money = Theme.Colors.Money,
	danger = Theme.Colors.Danger,
}

function Hud.Toast(text: string, kind: string?)
	local toast = Theme.panel({
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = toastHolder,
	})
	Theme.corner(toast, 15)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = toast
	local label = Theme.label({
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		TextScaled = false,
		TextSize = 15,
		FontFace = Theme.SemiBold,
		Text = text,
		TextColor3 = KIND_COLORS[kind or "info"] or Theme.Colors.Text,
		TextTransparency = 1,
		Parent = toast,
	})
	local fadeIn = TweenInfo.new(0.2)
	TweenService:Create(toast, fadeIn, { BackgroundTransparency = 0.3 }):Play()
	TweenService:Create(label, fadeIn, { TextTransparency = 0 }):Play()
	task.delay(3, function()
		local fadeOut = TweenInfo.new(0.4)
		TweenService:Create(toast, fadeOut, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(label, fadeOut, { TextTransparency = 1 }):Play()
		local stroke = toast:FindFirstChildOfClass("UIStroke")
		if stroke then
			TweenService:Create(stroke, fadeOut, { Transparency = 1 }):Play()
		end
		task.wait(0.45)
		toast:Destroy()
	end)
end

local feedOrder = 0
local HABITAT_NAMES = {
	Pond = "Pond",
	Flats = "Lagoon flats",
	Reef = "Reef",
	Deep = "Deep water",
}

-- A compact catch notification, in the style of a shooter's kill feed:
-- a rarity stripe, CAUGHT + the fish's name, details underneath, value on the right.
function Hud.ShowCatch(info)
	feedOrder -= 1
	local rarity = FishData.Rarities[info.rarity]
	local color = rarity and rarity.color or Theme.Colors.Text

	local row = Instance.new("Frame")
	row.LayoutOrder = feedOrder
	row.Size = UDim2.fromOffset(380, 46)
	row.BackgroundColor3 = Color3.fromRGB(10, 14, 20)
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.ClipsDescendants = true
	row.Parent = catchCard
	Theme.corner(row, 6)
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.8, 0.15),
		NumberSequenceKeypoint.new(1, 0.6),
	})
	gradient.Parent = row

	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(0, 4, 1, 0)
	stripe.BackgroundColor3 = color
	stripe.BorderSizePixel = 0
	stripe.Parent = row

	local function label(text: string, x: number, y: number, w: number, h: number, size: number, font: Font, c: Color3, align: Enum.TextXAlignment?)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(x, y)
		l.Size = UDim2.fromOffset(w, h)
		l.Text = text
		l.TextSize = size
		l.FontFace = font
		l.TextColor3 = c
		l.TextXAlignment = align or Enum.TextXAlignment.Left
		l.TextTransparency = 1
		l.Parent = row
		return l
	end

	local tag = (not info.stored) and "RELEASED" or (info.isNew and "NEW" or "CAUGHT")
	local labels = {
		label(tag, 16, 7, 80, 18, 14, Theme.Bold, color),
		label(string.upper(info.name), 16 + (#tag * 9) + 8, 6, 250, 20, 17, Theme.Bold, Theme.Colors.Text),
		label(string.format("%s  ·  %.2f kg  ·  %s  ·  %s", info.rarity, info.weight, HABITAT_NAMES[info.habitat] or "", string.rep("★", info.stars or 1)), 16, 25, 280, 16, 12, Theme.Body, Theme.Colors.SubText),
		label("+" .. formatMoney(info.value), 270, 0, 96, 46, 19, Theme.Bold, Theme.Colors.Money, Enum.TextXAlignment.Right),
	}
	-- slide up and punch in
	local scale = Instance.new("UIScale")
	scale.Scale = 1.15
	scale.Parent = row
	row.Position = UDim2.fromOffset(0, 12)
	local fast = TweenInfo.new(0.18, Enum.EasingStyle.Quad)
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(row, fast, { BackgroundTransparency = 0.25 }):Play()
	for _, l in labels do
		TweenService:Create(l, fast, { TextTransparency = 0 }):Play()
		if l:GetAttribute("Badge") then
			TweenService:Create(l, fast, { BackgroundTransparency = 0 }):Play()
		end
	end

	task.delay(3.6, function()
		local out = TweenInfo.new(0.35, Enum.EasingStyle.Quad)
		TweenService:Create(row, out, { BackgroundTransparency = 1, Size = UDim2.fromOffset(380, 0) }):Play()
		TweenService:Create(stripe, out, { BackgroundTransparency = 1 }):Play()
		for _, l in labels do
			TweenService:Create(l, out, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		end
		task.wait(0.4)
		row:Destroy()
	end)

	-- keep at most three on screen
	local rows = {}
	for _, child in catchCard:GetChildren() do
		if child:IsA("Frame") then
			table.insert(rows, child)
		end
	end
	if #rows > 3 then
		table.sort(rows, function(a, b)
			return a.LayoutOrder > b.LayoutOrder
		end)
		rows[1]:Destroy()
	end
end

function Hud.Gui(): ScreenGui
	return gui
end

return Hud
