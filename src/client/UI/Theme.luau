-- Shared look for every screen: colours, fonts and small builders.

local Theme = {}

Theme.Font = Enum.Font.FredokaOne
Theme.BodyFont = Enum.Font.GothamMedium

Theme.Colors = {
	Panel = Color3.fromRGB(18, 42, 66),
	PanelLight = Color3.fromRGB(32, 68, 100),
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
	l.Font = Theme.Font
	l.TextColor3 = Theme.Colors.Text
	l.TextScaled = true
	for key, value in props do
		(l :: any)[key] = value
	end
	local textStroke = Instance.new("UIStroke")
	textStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	textStroke.Thickness = 1.5
	textStroke.Transparency = 0.5
	textStroke.Color = Color3.fromRGB(0, 20, 40)
	textStroke.Parent = l
	return l
end

function Theme.panel(props): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Theme.Colors.Panel
	f.BackgroundTransparency = 0.15
	f.BorderSizePixel = 0
	for key, value in props do
		(f :: any)[key] = value
	end
	Theme.corner(f)
	Theme.stroke(f)
	return f
end

return Theme
