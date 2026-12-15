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
local biteLabel: TextLabel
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

	-- Top-right stats.
	local stats = Theme.panel({
		Name = "Stats",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 12),
		Size = UDim2.fromOffset(210, 86),
		Parent = gui,
	})
	moneyLabel = Theme.label({
		Name = "Money",
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -28, 0, 40),
		Text = "$0",
		TextColor3 = Theme.Colors.Money,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = stats,
	})
	coolerLabel = Theme.label({
		Name = "Cooler",
		Position = UDim2.fromOffset(14, 50),
		Size = UDim2.new(1, -28, 0, 26),
		Text = "Cooler 0/10",
		TextColor3 = Theme.Colors.SubText,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = stats,
	})

	-- Bottom hint.
	hintLabel = Theme.label({
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.fromOffset(520, 30),
		Text = "",
		Parent = gui,
	})

	-- Cast power bar.
	powerFrame = Theme.panel({
		Name = "Power",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		Size = UDim2.fromOffset(300, 26),
		Visible = false,
		Parent = gui,
	})
	powerFill = Instance.new("Frame")
	powerFill.Name = "Fill"
	powerFill.BorderSizePixel = 0
	powerFill.Size = UDim2.fromScale(0, 1)
	powerFill.BackgroundColor3 = Color3.new(1, 1, 1)
	powerFill.Parent = powerFrame
	Theme.corner(powerFill)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 200, 255)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(120, 230, 120)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 210, 80)),
	})
	gradient.Parent = powerFill

	-- Bite alert.
	biteLabel = Theme.label({
		Name = "Bite",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.38),
		Size = UDim2.fromOffset(420, 90),
		Text = "",
		TextColor3 = Theme.Colors.Warning,
		Visible = false,
		Parent = gui,
	})

	-- Toasts stack under the stats panel.
	toastHolder = Instance.new("Frame")
	toastHolder.Name = "Toasts"
	toastHolder.BackgroundTransparency = 1
	toastHolder.AnchorPoint = Vector2.new(0.5, 0)
	toastHolder.Position = UDim2.new(0.5, 0, 0, 84)
	toastHolder.Size = UDim2.fromOffset(460, 200)
	toastHolder.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = toastHolder

	-- Catch card.
	catchCard = Theme.panel({
		Name = "CatchCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(360, 200),
		Visible = false,
		Parent = gui,
	})
	Theme.label({ Name = "Header", Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 24), Text = "YOU CAUGHT", TextColor3 = Theme.Colors.SubText, Parent = catchCard })
	Theme.label({ Name = "FishName", Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 0, 44), Text = "", Parent = catchCard })
	Theme.label({ Name = "Rarity", Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 0, 22), Text = "", Parent = catchCard })
	Theme.label({ Name = "Details", Position = UDim2.fromOffset(0, 114), Size = UDim2.new(1, 0, 0, 28), Text = "", TextColor3 = Theme.Colors.Money, Parent = catchCard })
	Theme.label({
		Name = "Description",
		Position = UDim2.fromOffset(20, 148),
		Size = UDim2.new(1, -40, 0, 38),
		Text = "",
		FontFace = Theme.Body,
		TextColor3 = Theme.Colors.SubText,
		TextWrapped = true,
		Parent = catchCard,
	})
	local newBadge = Theme.label({
		Name = "New",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -18, 0, 10),
		Size = UDim2.fromOffset(84, 30),
		Rotation = 12,
		Text = "NEW!",
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.Colors.Danger,
		Visible = false,
		Parent = catchCard,
	})
	Theme.corner(newBadge, 8)
	local cardScale = Instance.new("UIScale")
	cardScale.Parent = catchCard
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

function Hud.ShowBite(visible: boolean)
	biteLabel.Visible = visible
	if visible then
		biteLabel.Text = Hud.IsTouch() and "! TAP TO HOOK !" or "! CLICK TO HOOK !"
		biteLabel.Size = UDim2.fromOffset(300, 60)
		TweenService:Create(biteLabel, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(440, 90) }):Play()
	end
end

local KIND_COLORS = {
	info = Theme.Colors.Text,
	warning = Theme.Colors.Warning,
	money = Theme.Colors.Money,
	danger = Theme.Colors.Danger,
}

function Hud.Toast(text: string, kind: string?)
	local toast = Theme.panel({
		Size = UDim2.fromOffset(440, 40),
		BackgroundTransparency = 1,
		Parent = toastHolder,
	})
	local label = Theme.label({
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -24, 1, -12),
		Text = text,
		TextColor3 = KIND_COLORS[kind or "info"] or Theme.Colors.Text,
		TextTransparency = 1,
		Parent = toast,
	})
	local fadeIn = TweenInfo.new(0.2)
	TweenService:Create(toast, fadeIn, { BackgroundTransparency = 0.15 }):Play()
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

local cardToken = 0
function Hud.ShowCatch(info)
	cardToken += 1
	local token = cardToken
	local rarity = FishData.Rarities[info.rarity]
	local color = rarity and rarity.color or Theme.Colors.Text

	local nameLabel = catchCard:FindFirstChild("FishName") :: TextLabel
	local rarityLabel = catchCard:FindFirstChild("Rarity") :: TextLabel
	local details = catchCard:FindFirstChild("Details") :: TextLabel
	local description = catchCard:FindFirstChild("Description") :: TextLabel
	local newBadge = catchCard:FindFirstChild("New") :: TextLabel
	local stroke = catchCard:FindFirstChildOfClass("UIStroke") :: UIStroke
	local scale = catchCard:FindFirstChildOfClass("UIScale") :: UIScale

	nameLabel.Text = info.name
	nameLabel.TextColor3 = color
	rarityLabel.Text = string.upper(info.rarity)
	rarityLabel.TextColor3 = color
	details.Text = string.format("%.2f kg   ·   %s", info.weight, formatMoney(info.value))
	description.Text = info.stored and info.description or "Cooler full! This one went back in the sea."
	newBadge.Visible = info.isNew
	stroke.Color = color
	stroke.Transparency = 0.1

	catchCard.Visible = true
	scale.Scale = 0.6
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	task.delay(3.2, function()
		if cardToken ~= token then
			return
		end
		local out = TweenService:Create(scale, TweenInfo.new(0.2), { Scale = 0.01 })
		out:Play()
		out.Completed:Wait()
		if cardToken == token then
			catchCard.Visible = false
		end
	end)
end

function Hud.Gui(): ScreenGui
	return gui
end

return Hud
