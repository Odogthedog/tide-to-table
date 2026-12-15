-- The reel minigame: hold to lift the green zone and keep the fish inside it
-- until the catch meter fills. If the meter empties, the fish escapes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local FishData = require(ReplicatedStorage:WaitForChild("Shared").FishData)
local Theme = require(script.Parent.Theme)

local ReelMinigame = {}

local TRACK_HEIGHT = 270
local rng = Random.new()

local gui: ScreenGui
local root: Frame
local zone: Frame
local fishIcon: TextLabel
local meterFill: Frame
local titleLabel: TextLabel
local hintLabel: TextLabel
local zoneStroke: UIStroke

local connection: RBXScriptConnection?
local touchHolding = false
local running = false

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "ReelMinigame"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	root = Theme.panel({
		Name = "Root",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0.5, 150, 0.5, 0),
		Size = UDim2.fromOffset(112, TRACK_HEIGHT + 74),
		BackgroundTransparency = 0.45,
		Parent = gui,
	})

	titleLabel = Theme.label({
		Name = "Title",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 0, 18),
		Text = "???",
		TextScaled = false,
		TextSize = 14,
		Parent = root,
	})

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Position = UDim2.fromOffset(14, 32)
	track.Size = UDim2.fromOffset(58, TRACK_HEIGHT)
	track.BackgroundColor3 = Color3.new(1, 1, 1)
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.Parent = root
	Theme.corner(track, 10)
	Theme.stroke(track, 2, 0.4)
	local waterGradient = Instance.new("UIGradient")
	waterGradient.Rotation = 90
	waterGradient.Color = ColorSequence.new(Theme.Colors.Water, Theme.Colors.WaterDeep)
	waterGradient.Parent = track

	-- Light bubbles in the water for depth.
	for i = 1, 6 do
		local bubble = Instance.new("Frame")
		bubble.BackgroundColor3 = Color3.new(1, 1, 1)
		bubble.BackgroundTransparency = 0.8
		bubble.BorderSizePixel = 0
		local size = rng:NextInteger(4, 9)
		bubble.Size = UDim2.fromOffset(size, size)
		bubble.Position = UDim2.fromScale(rng:NextNumber(0.1, 0.85), i / 7)
		bubble.Parent = track
		Theme.corner(bubble, 10)
	end

	zone = Instance.new("Frame")
	zone.Name = "Zone"
	zone.AnchorPoint = Vector2.new(0, 1)
	zone.Size = UDim2.new(1, -8, 0.3, 0)
	zone.Position = UDim2.new(0, 4, 1, 0)
	zone.BackgroundColor3 = Theme.Colors.Zone
	zone.BackgroundTransparency = 0.45
	zone.BorderSizePixel = 0
	zone.Parent = track
	Theme.corner(zone, 8)
	zoneStroke = Theme.stroke(zone, 3, 0.1)
	zoneStroke.Color = Theme.Colors.Zone

	fishIcon = Theme.label({
		Name = "Fish",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(34, 34),
		Text = "🐟",
		ZIndex = 3,
		Parent = track,
	})

	local meter = Instance.new("Frame")
	meter.Name = "Meter"
	meter.Position = UDim2.fromOffset(82, 32)
	meter.Size = UDim2.fromOffset(14, TRACK_HEIGHT)
	meter.BackgroundColor3 = Color3.fromRGB(10, 25, 40)
	meter.BorderSizePixel = 0
	meter.ClipsDescendants = true
	meter.Parent = root
	Theme.corner(meter, 8)
	Theme.stroke(meter, 2, 0.4)

	meterFill = Instance.new("Frame")
	meterFill.Name = "Fill"
	meterFill.AnchorPoint = Vector2.new(0, 1)
	meterFill.Position = UDim2.fromScale(0, 1)
	meterFill.Size = UDim2.fromScale(1, 0.3)
	meterFill.BackgroundColor3 = Theme.Colors.Zone
	meterFill.BorderSizePixel = 0
	meterFill.Parent = meter
	Theme.corner(meterFill, 8)

	hintLabel = Theme.label({
		Name = "Hint",
		Position = UDim2.new(0, 6, 1, -34),
		Size = UDim2.new(1, -12, 0, 28),
		Text = "Hold to reel",
		FontFace = Theme.Body,
		TextScaled = false,
		TextSize = 12,
		TextWrapped = true,
		TextColor3 = Theme.Colors.SubText,
		Parent = root,
	})
end

local function isHolding(): boolean
	if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
		return true
	end
	if UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR2) then
		return true
	end
	if UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA) then
		return true
	end
	return touchHolding
end

function ReelMinigame.Init()
	build()
	UserInputService.TouchStarted:Connect(function(_, processed)
		if not processed then
			touchHolding = true
		end
	end)
	UserInputService.TouchEnded:Connect(function()
		touchHolding = false
	end)
end

function ReelMinigame.IsRunning(): boolean
	return running
end

function ReelMinigame.Stop()
	running = false
	if connection then
		connection:Disconnect()
		connection = nil
	end
	gui.Enabled = false
end

-- What the minigame reports every frame, for rod animation and sounds.
export type Tick = {
	holding: boolean,
	inZone: boolean,
	fishPos: number, -- 0 bottom .. 1 top of the bar
	progress: number, -- 0..1
	dart: number, -- 0 calm .. 1 the fish just made a run
}

-- params: { rarity, big, heavy, speed, erratic, drain, gain, zoneSize, reelSpeed, control }
function ReelMinigame.Start(params, onDone: (boolean) -> (), onTick: ((Tick) -> ())?)
	ReelMinigame.Stop()
	running = true

	local rarity = FishData.Rarities[params.rarity]
	titleLabel.Text = string.upper(params.rarity) .. (params.big and " · BIG" or "")
	titleLabel.TextColor3 = rarity and rarity.color or Theme.Colors.Text
	if params.heavy then
		hintLabel.Text = "Too strong for this rod!"
		hintLabel.TextColor3 = Theme.Colors.Warning
	else
		hintLabel.Text = UserInputService.TouchEnabled and "Hold to reel" or "Hold click to reel"
		hintLabel.TextColor3 = Theme.Colors.SubText
	end

	local zoneSize = params.zoneSize
	local speed = params.speed
	local erratic = params.erratic
	local reelSpeed = params.reelSpeed
	local control = params.control or 1
	local drain = params.drain or 0.15
	local gain = params.gain or 1

	zone.Size = UDim2.new(1, -8, zoneSize, 0)

	local zonePos = 0 -- bottom edge, 0..1-zoneSize
	local zoneVel = 0
	local fishPos = 0.5
	local fishTarget = 0.5
	local fishTimer = 0.3
	local dartTimer = rng:NextNumber(1.5, 3) / (0.5 + erratic)
	local dartBoost = 1
	local progress = 0.3
	local elapsed = 0
	local seed = rng:NextNumber(0, 100)

	-- Pop in.
	local scale = root:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = root
	scale.Scale = 0.7
	gui.Enabled = true
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	connection = RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 1 / 20)
		elapsed += dt

		-- Player zone: lift while holding, sink otherwise. Better rods respond faster.
		local holding = isHolding()
		local accel = (holding and 3.4 or -2.9) * control
		zoneVel = math.clamp(zoneVel + accel * dt, -1.4, 1.4)
		zonePos += zoneVel * dt
		if zonePos < 0 then
			zonePos = 0
			zoneVel = math.max(zoneVel, 0) * 0.25
		elseif zonePos > 1 - zoneSize then
			zonePos = 1 - zoneSize
			zoneVel = math.min(zoneVel, 0) * 0.25
		end

		-- Fish: picks new spots often, and sometimes darts across the whole bar.
		fishTimer -= dt
		dartTimer -= dt
		if dartTimer <= 0 then
			fishTarget = (fishPos > 0.5) and rng:NextNumber(0.03, 0.3) or rng:NextNumber(0.7, 0.97)
			dartBoost = 2.2
			dartTimer = rng:NextNumber(1.2, 3.2) / (0.5 + erratic)
			fishTimer = rng:NextNumber(0.5, 0.9)
		elseif fishTimer <= 0 then
			local jump = 0.2 + 0.55 * erratic
			fishTarget = math.clamp(fishPos + rng:NextNumber(-jump, jump), 0.03, 0.97)
			fishTimer = rng:NextNumber(0.25, 1.1) / (0.6 + erratic)
		end
		dartBoost = math.max(1, dartBoost - dt * 1.8)
		fishPos += (fishTarget - fishPos) * math.min(1, dt * speed * 2.6 * dartBoost)
		fishPos += math.noise(elapsed * (1.5 + 3.5 * erratic), seed) * dt * erratic * 1.1
		fishPos = math.clamp(fishPos, 0.02, 0.98)

		local inZone = fishPos >= zonePos and fishPos <= zonePos + zoneSize
		if elapsed > 0.6 then -- short grace period at the start
			if inZone then
				progress += 0.27 * reelSpeed * gain * dt
			else
				progress -= drain * dt
			end
		end
		progress = math.clamp(progress, 0, 1)

		-- Draw.
		zone.Position = UDim2.new(0, 4, 1 - zonePos, 0)
		fishIcon.Position = UDim2.new(0.5, math.sin(elapsed * 9) * 3, 1 - fishPos, 0)
		fishIcon.Rotation = math.sin(elapsed * 6) * 15 + (dartBoost - 1) * 25
		local zoneColor = inZone and Theme.Colors.Zone or Theme.Colors.Danger
		zone.BackgroundColor3 = zoneColor
		zoneStroke.Color = zoneColor
		meterFill.Size = UDim2.fromScale(1, progress)
		meterFill.BackgroundColor3 = Theme.Colors.Danger:Lerp(Theme.Colors.Zone, progress)

		if onTick then
			onTick({
				holding = holding,
				inZone = inZone,
				fishPos = fishPos,
				progress = progress,
				dart = math.clamp((dartBoost - 1) / 1.2, 0, 1),
			})
		end

		if progress >= 1 then
			ReelMinigame.Stop()
			onDone(true)
		elseif progress <= 0 then
			ReelMinigame.Stop()
			onDone(false)
		end
	end)
end

return ReelMinigame
