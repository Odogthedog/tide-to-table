-- Everything about the day on the client: the clock pill, the phase cards,
-- the end-of-day summary, the restaurant waypoint at night, fast travel and
-- the Studio-only test buttons.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local UI = script.Parent.Parent.UI
local Theme = require(UI.Theme)
local PhaseCard = require(UI.PhaseCard)
local FieldGuide = require(UI.FieldGuide)

local PhaseController = {}

local player = Players.LocalPlayer
local snapshot = nil

local SUN = Color3.fromRGB(255, 200, 90)
local MOON = Color3.fromRGB(140, 170, 255)
local DUSK = Color3.fromRGB(255, 150, 120)

local pill: Frame
local phaseLabel: TextLabel
local timeLabel: TextLabel
local dayLabel: TextLabel
local dot: Frame
local progressFill: Frame
local waypointPart: Part
local waypointGui: BillboardGui
local waypointText: TextLabel

local function formatClock(clock: number): string
	clock = clock % 24
	local h = math.floor(clock)
	local m = math.floor((clock - h) * 60 / 5) * 5
	local suffix = h >= 12 and "PM" or "AM"
	local h12 = h % 12
	if h12 == 0 then
		h12 = 12
	end
	return string.format("%d:%02d %s", h12, m, suffix)
end

local function travel(destination: string)
	Remotes.TravelRequest:FireServer(destination)
end

local function restaurantName(): string
	return ReplicatedStorage:GetAttribute("RestaurantName") or "your restaurant"
end

local function coolerText(): string
	if not snapshot then
		return "0/10"
	end
	return string.format("%d/%d", #snapshot.cooler, snapshot.coolerSlots)
end

-- A small clock tucked under the money in the top-right corner:
-- "● CATCH  10:35 AM", the day underneath, and a hairline of phase progress.
local function buildPill()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Clock"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	pill = Instance.new("Frame")
	pill.BackgroundTransparency = 1
	pill.AnchorPoint = Vector2.new(1, 0)
	pill.Position = UDim2.new(1, -18, 0, 58)
	pill.Size = UDim2.fromOffset(180, 40)
	pill.Parent = gui

	timeLabel = Instance.new("TextLabel")
	timeLabel.BackgroundTransparency = 1
	timeLabel.AnchorPoint = Vector2.new(1, 0)
	timeLabel.Position = UDim2.new(1, 0, 0, 0)
	timeLabel.Size = UDim2.fromOffset(80, 18)
	timeLabel.FontFace = Theme.SemiBold
	timeLabel.TextSize = 15
	timeLabel.TextColor3 = Theme.Colors.Text
	timeLabel.TextXAlignment = Enum.TextXAlignment.Right
	timeLabel.Text = "6:00 AM"
	timeLabel.Parent = pill
	Theme.textShadow(timeLabel)

	phaseLabel = Instance.new("TextLabel")
	phaseLabel.BackgroundTransparency = 1
	phaseLabel.AnchorPoint = Vector2.new(1, 0)
	phaseLabel.Position = UDim2.new(1, -86, 0, 0)
	phaseLabel.Size = UDim2.fromOffset(70, 18)
	phaseLabel.FontFace = Theme.Bold
	phaseLabel.TextSize = 13
	phaseLabel.TextColor3 = Theme.Colors.Text
	phaseLabel.TextXAlignment = Enum.TextXAlignment.Right
	phaseLabel.Text = "CATCH"
	phaseLabel.Parent = pill
	Theme.textShadow(phaseLabel)

	dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(1, 0.5)
	dot.Position = UDim2.new(1, -86 - 70 - 2, 0, 9)
	dot.Size = UDim2.fromOffset(7, 7)
	dot.BackgroundColor3 = SUN
	dot.BorderSizePixel = 0
	dot.Parent = pill
	Theme.corner(dot, 99)

	dayLabel = Instance.new("TextLabel")
	dayLabel.BackgroundTransparency = 1
	dayLabel.AnchorPoint = Vector2.new(1, 0)
	dayLabel.Position = UDim2.new(1, 0, 0, 19)
	dayLabel.Size = UDim2.fromOffset(180, 14)
	dayLabel.FontFace = Theme.Body
	dayLabel.TextSize = 12
	dayLabel.TextColor3 = Theme.Colors.SubText
	dayLabel.TextXAlignment = Enum.TextXAlignment.Right
	dayLabel.Text = "Day 1"
	dayLabel.Parent = pill
	Theme.textShadow(dayLabel)

	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(1, 0)
	track.Position = UDim2.new(1, 0, 0, 36)
	track.Size = UDim2.fromOffset(110, 2)
	track.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	track.BackgroundTransparency = 0.8
	track.BorderSizePixel = 0
	track.Parent = pill
	progressFill = Instance.new("Frame")
	progressFill.Size = UDim2.fromScale(0, 1)
	progressFill.BackgroundColor3 = SUN
	progressFill.BorderSizePixel = 0
	progressFill.Parent = track

	-- Field guide button (also the G key).
	local guide = Theme.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 104),
		Size = UDim2.fromOffset(86, 24),
		Text = "Guide  ·  G",
		TextSize = 13,
		BackgroundTransparency = 0.8,
		TextColor3 = Theme.Colors.Text,
		Parent = gui,
	})
	guide.Activated:Connect(FieldGuide.Toggle)
end

local function buildWaypoint()
	waypointPart = Instance.new("Part")
	waypointPart.Name = "RestaurantWaypoint"
	waypointPart.Anchored = true
	waypointPart.CanCollide = false
	waypointPart.CanQuery = false
	waypointPart.CanTouch = false
	waypointPart.Transparency = 1
	waypointPart.Size = Vector3.one
	waypointPart.Parent = workspace

	waypointGui = Instance.new("BillboardGui")
	waypointGui.Size = UDim2.fromOffset(180, 56)
	waypointGui.AlwaysOnTop = true
	waypointGui.LightInfluence = 0
	waypointGui.MaxDistance = math.huge
	waypointGui.Enabled = false
	waypointGui.Adornee = waypointPart
	waypointGui.Parent = player:WaitForChild("PlayerGui")

	local bg = Theme.panel({
		Size = UDim2.fromScale(1, 1),
		Parent = waypointGui,
	})
	Theme.corner(bg, 14)
	local icon = Instance.new("Frame")
	icon.Position = UDim2.fromOffset(14, 23)
	icon.Size = UDim2.fromOffset(10, 10)
	icon.BackgroundColor3 = MOON
	icon.BorderSizePixel = 0
	icon.Parent = bg
	Theme.corner(icon, 99)
	waypointText = Instance.new("TextLabel")
	waypointText.BackgroundTransparency = 1
	waypointText.Position = UDim2.fromOffset(32, 6)
	waypointText.Size = UDim2.new(1, -40, 1, -12)
	waypointText.FontFace = Theme.SemiBold
	waypointText.TextSize = 15
	waypointText.TextColor3 = Theme.Colors.Text
	waypointText.TextXAlignment = Enum.TextXAlignment.Left
	waypointText.TextWrapped = true
	waypointText.Parent = bg
end

local function showPhaseCard(phase: string)
	local day = ReplicatedStorage:GetAttribute("Day") or 1
	if phase == "Catch" then
		PhaseCard.Show({
			eyebrow = string.format("DAY %d  ·  6:00 AM", day),
			title = "Catch",
			subtitle = "The tide is out and the fish are biting. Fill your cooler before night falls.",
			accent = SUN,
			tiles = {
				{ label = "Daylight", value = "6 AM – 6 PM" },
				{ label = "Cooler", value = coolerText() },
				{ label = "Tonight", value = restaurantName() },
			},
			buttons = {
				{ text = "Go to the dock", primary = true, onClick = function()
					travel("dock")
				end },
				{ text = "Let's go" },
			},
		})
	elseif phase == "Cook" then
		PhaseCard.Show({
			eyebrow = string.format("DAY %d  ·  6:00 PM", day),
			title = "Cook",
			subtitle = "The sun is down. Head to " .. restaurantName() .. " and open up for the night shift.",
			accent = DUSK,
			tiles = {
				{ label = "Open", value = "6 PM – 1 AM" },
				{ label = "Your catch", value = snapshot and (#snapshot.cooler .. " fish") or "0 fish" },
				{ label = "Kitchen", value = "Coming soon" },
			},
			buttons = {
				{ text = "Go to restaurant", primary = true, onClick = function()
					travel("restaurant")
				end },
				{ text = "Continue" },
			},
		})
	end
end

local function showSummary(summary)
	local best = summary.best
	PhaseCard.Show({
		eyebrow = string.format("DAY %d COMPLETE", summary.day),
		title = "Good night",
		subtitle = "Anything left in your cooler spoils overnight. A new day starts at 6:00 AM.",
		accent = MOON,
		tiles = {
			{ label = "Fish caught", value = tostring(summary.caught) },
			{ label = "Best catch", value = best and string.format("%s · %.1f kg", best.name, best.weight) or "None yet" },
			{ label = "Spoiled", value = tostring(summary.spoiled) },
		},
		buttons = {
			{ text = "Sleep", primary = true },
		},
		duration = Config.Day.SummarySeconds - 0.5,
	})
end

local function buildDevPanel()
	if not RunService:IsStudio() then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "DevTools"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local panel = Theme.panel({
		Position = UDim2.new(0, 12, 0.5, -90),
		Size = UDim2.fromOffset(124, 214),
		BackgroundTransparency = 0.5,
		Parent = gui,
	})
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.Parent = panel
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 18)
	title.Text = "STUDIO ONLY"
	title.FontFace = Theme.SemiBold
	title.TextSize = 12
	title.TextColor3 = Theme.Colors.SubText
	title.Parent = panel
	local function add(text: string, command: string, arg: any)
		local b = Theme.button({
			Size = UDim2.fromOffset(104, 28),
			Text = text,
			TextSize = 13,
			Parent = panel,
		})
		b.Activated:Connect(function()
			Remotes.DevCommand:FireServer(command, arg)
		end)
	end
	add("Skip phase", "skip")
	add("+$5,000", "money")
	add("Shack", "tier", 1)
	add("Beach Grill", "tier", 2)
	add("Seafood House", "tier", 3)
end

function PhaseController.OnData(data)
	snapshot = data
end

function PhaseController.Start()
	buildPill()
	buildWaypoint()
	buildDevPanel()

	local lastPhase = nil
	local function onPhase()
		local phase = ReplicatedStorage:GetAttribute("Phase")
		if phase and phase ~= lastPhase then
			lastPhase = phase
			if phase ~= "Summary" then
				showPhaseCard(phase)
			end
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal("Phase"):Connect(onPhase)
	task.defer(onPhase)

	Remotes.DaySummary.OnClientEvent:Connect(showSummary)

	RunService.RenderStepped:Connect(function()
		local phase = ReplicatedStorage:GetAttribute("Phase") or "Catch"
		local day = ReplicatedStorage:GetAttribute("Day") or 1
		local start = ReplicatedStorage:GetAttribute("PhaseStart") or 0
		local duration = ReplicatedStorage:GetAttribute("PhaseDuration") or 1
		local t = math.clamp((workspace:GetServerTimeNow() - start) / duration, 0, 1)
		local color = (phase == "Catch") and SUN or ((phase == "Cook") and DUSK or MOON)

		phaseLabel.Text = string.upper(phase == "Summary" and "Night" or phase)
		timeLabel.Text = formatClock(Lighting.ClockTime)
		dayLabel.Text = "Day " .. day .. (phase == "Cook" and ("  ·  " .. restaurantName()) or "")
		dot.BackgroundColor3 = color
		progressFill.BackgroundColor3 = color
		progressFill.Size = UDim2.fromScale(t, 1)

		-- Restaurant waypoint during the night shift.
		local target = ReplicatedStorage:GetAttribute("RestaurantPosition")
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if phase == "Cook" and typeof(target) == "Vector3" and root then
			local distance = (root.Position - target).Magnitude
			waypointPart.Position = target + Vector3.new(0, 28, 0)
			waypointGui.Enabled = distance > 70
			waypointText.Text = string.format("%s\n%d m away", restaurantName(), math.floor(distance * 0.28))
		else
			waypointGui.Enabled = false
		end
	end)
end

return PhaseController
