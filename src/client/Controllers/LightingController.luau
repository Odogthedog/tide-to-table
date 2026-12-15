-- Animates the sky, sun, fog and colour grading through the day, from the
-- clock the server sets. Each keyframe is a look at a time of day; values in
-- between are blended smoothly.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local LightingController = {}

local rgb = Color3.fromRGB

-- clock = hour of day (0-24)
local KEYS = {
	{
		clock = 0,
		Brightness = 0.6, Exposure = 0.1,
		Ambient = rgb(30, 36, 60), Outdoor = rgb(55, 65, 105),
		AtmoColor = rgb(70, 90, 140), AtmoDecay = rgb(40, 50, 90), Density = 0.36, Haze = 1.4, Glare = 0,
		Tint = rgb(200, 215, 255), Saturation = -0.1, Contrast = 0.08,
		Bloom = 1.2, SunRays = 0,
	},
	{
		clock = 5.2,
		Brightness = 0.8, Exposure = 0.1,
		Ambient = rgb(40, 44, 70), Outdoor = rgb(80, 85, 120),
		AtmoColor = rgb(120, 120, 170), AtmoDecay = rgb(80, 70, 120), Density = 0.38, Haze = 1.8, Glare = 0.2,
		Tint = rgb(220, 215, 245), Saturation = -0.05, Contrast = 0.06,
		Bloom = 1, SunRays = 0.02,
	},
	{
		clock = 6.6, -- sunrise
		Brightness = 2, Exposure = 0,
		Ambient = rgb(70, 55, 55), Outdoor = rgb(150, 120, 115),
		AtmoColor = rgb(255, 190, 150), AtmoDecay = rgb(200, 120, 110), Density = 0.34, Haze = 2.2, Glare = 1.2,
		Tint = rgb(255, 230, 210), Saturation = 0.12, Contrast = 0.06,
		Bloom = 0.8, SunRays = 0.12,
	},
	{
		clock = 9,
		Brightness = 3, Exposure = 0,
		Ambient = rgb(70, 70, 75), Outdoor = rgb(140, 140, 150),
		AtmoColor = rgb(200, 220, 240), AtmoDecay = rgb(120, 155, 190), Density = 0.27, Haze = 1.2, Glare = 0.4,
		Tint = rgb(255, 250, 242), Saturation = 0.14, Contrast = 0.06,
		Bloom = 0.5, SunRays = 0.06,
	},
	{
		clock = 13,
		Brightness = 3.3, Exposure = -0.05,
		Ambient = rgb(75, 75, 80), Outdoor = rgb(145, 145, 155),
		AtmoColor = rgb(205, 225, 245), AtmoDecay = rgb(120, 160, 200), Density = 0.25, Haze = 1, Glare = 0.3,
		Tint = rgb(255, 252, 245), Saturation = 0.16, Contrast = 0.07,
		Bloom = 0.45, SunRays = 0.05,
	},
	{
		clock = 16.5, -- golden hour
		Brightness = 2.6, Exposure = 0,
		Ambient = rgb(80, 65, 55), Outdoor = rgb(160, 130, 105),
		AtmoColor = rgb(255, 210, 160), AtmoDecay = rgb(210, 140, 100), Density = 0.3, Haze = 1.6, Glare = 0.9,
		Tint = rgb(255, 235, 205), Saturation = 0.2, Contrast = 0.08,
		Bloom = 0.7, SunRays = 0.14,
	},
	{
		clock = 18.1, -- sunset
		Brightness = 1.6, Exposure = 0.05,
		Ambient = rgb(70, 50, 60), Outdoor = rgb(140, 95, 105),
		AtmoColor = rgb(255, 150, 120), AtmoDecay = rgb(170, 80, 110), Density = 0.35, Haze = 2.4, Glare = 1.4,
		Tint = rgb(255, 215, 200), Saturation = 0.22, Contrast = 0.08,
		Bloom = 1, SunRays = 0.16,
	},
	{
		clock = 19.4, -- blue hour
		Brightness = 0.8, Exposure = 0.1,
		Ambient = rgb(40, 40, 70), Outdoor = rgb(75, 75, 120),
		AtmoColor = rgb(100, 100, 160), AtmoDecay = rgb(60, 60, 110), Density = 0.36, Haze = 1.8, Glare = 0.1,
		Tint = rgb(210, 210, 255), Saturation = -0.02, Contrast = 0.08,
		Bloom = 1.2, SunRays = 0,
	},
	{
		clock = 24,
		Brightness = 0.6, Exposure = 0.1,
		Ambient = rgb(30, 36, 60), Outdoor = rgb(55, 65, 105),
		AtmoColor = rgb(70, 90, 140), AtmoDecay = rgb(40, 50, 90), Density = 0.36, Haze = 1.4, Glare = 0,
		Tint = rgb(200, 215, 255), Saturation = -0.1, Contrast = 0.08,
		Bloom = 1.2, SunRays = 0,
	},
}

local function lerp(a, b, t)
	if typeof(a) == "Color3" then
		return a:Lerp(b, t)
	end
	return a + (b - a) * t
end

local function sample(clock: number)
	for i = 1, #KEYS - 1 do
		local a, b = KEYS[i], KEYS[i + 1]
		if clock >= a.clock and clock <= b.clock then
			local t = (clock - a.clock) / (b.clock - a.clock)
			t = t * t * (3 - 2 * t)
			local out = {}
			for key, value in a do
				out[key] = lerp(value, b[key], t)
			end
			return out
		end
	end
	return KEYS[1]
end

function LightingController.Start()
	local atmosphere = Lighting:WaitForChild("IslandAtmosphere", 30) :: Atmosphere?
	local color = Lighting:WaitForChild("IslandColor", 30) :: ColorCorrectionEffect?
	local bloom = Lighting:WaitForChild("IslandBloom", 30) :: BloomEffect?
	local rays = Lighting:WaitForChild("IslandSunRays", 30) :: SunRaysEffect?

	RunService.RenderStepped:Connect(function()
		local v = sample(Lighting.ClockTime % 24)
		Lighting.Brightness = v.Brightness
		Lighting.ExposureCompensation = v.Exposure
		Lighting.Ambient = v.Ambient
		Lighting.OutdoorAmbient = v.Outdoor
		if atmosphere then
			atmosphere.Color = v.AtmoColor
			atmosphere.Decay = v.AtmoDecay
			atmosphere.Density = v.Density
			atmosphere.Haze = v.Haze
			atmosphere.Glare = v.Glare
			atmosphere.Offset = 0.15
		end
		if color then
			color.TintColor = v.Tint
			color.Saturation = v.Saturation
			color.Contrast = v.Contrast
		end
		if bloom then
			bloom.Intensity = v.Bloom
			bloom.Size = 24
			bloom.Threshold = 1.4
		end
		if rays then
			rays.Intensity = v.SunRays
			rays.Spread = 0.7
		end
	end)
end

return LightingController
