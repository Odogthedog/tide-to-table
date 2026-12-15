-- Shared look for every screen: colours, fonts and small builders.

local Theme = {}

local FAMILY = "rbxasset://fonts/families/BuilderSans.json"
Theme.Bold = Font.new(FAMILY, Enum.FontWeight.Bold)
Theme.SemiBold = Font.new(FAMILY, Enum.FontWeight.SemiBold)
Theme.Body = Font.new(FAMILY, Enum.FontWeight.Medium)
Theme.Light = Font.new(FAMILY, Enum.FontWeight.Light)

Theme.Colors = {
	Panel = Color3.fromRGB(14, 20, 28),
	PanelLight = Color3.fromRGB(32, 40, 52),
	Stroke = Color3.fromRGB(255, 255, 255),
	Text = Color3.fromRGB(255, 255, 255),
	SubText = Color3.fromRGB(190, 215, 235),
	Money = Color3.fromRGB(120, 230, 120),
	Warning = Color3.fromRGB(255, 190, 80),
	Danger = Color3.fromRGB(255, 95, 95),
	Water = Color3.fromRGB(25, 110, 150),
	WaterDeep = Color3.fromRGB(10, 50, 85),
	Zone = Color3.fromRGB(110, 230, 120),
}

function Theme.corner(parent: GuiObject, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = parent
	return c
end

function Theme.stroke(parent: GuiObject, thickness: number?, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = Theme.Colors.Stroke
	s.Thickness = thickness or 2
	s.Transparency = transparency or 0.6
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function Theme.label(props): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = Theme.Bold
	l.TextColor3 = Theme.Colors.Text
	l.TextScaled = true
	for key, value in props do
		(l :: any)[key] = value
	end
	return l
end

function Theme.panel(props): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Theme.Colors.Panel
	f.BackgroundTransparency = 0.25
	f.BorderSizePixel = 0
	for key, value in props do
		(f :: any)[key] = value
	end
	Theme.corner(f)
	Theme.stroke(f, 1, 0.85)
	return f
end

-- A soft dark outline so text reads over sky, sand or water without a box.
function Theme.textShadow(label: TextLabel)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Color = Color3.fromRGB(0, 0, 0)
	s.Thickness = 1.2
	s.Transparency = 0.55
	s.Parent = label
	return s
end

-- A rounded text button.
function Theme.button(props): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = true
	b.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	b.TextColor3 = Color3.fromRGB(14, 20, 28)
	b.FontFace = Theme.SemiBold
	b.TextSize = 18
	b.BorderSizePixel = 0
	for key, value in props do
		(b :: any)[key] = value
	end
	Theme.corner(b, 999)
	return b
end

return Theme
