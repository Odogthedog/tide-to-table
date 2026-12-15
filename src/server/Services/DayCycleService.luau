-- Runs the day: Catch (6 AM to 6 PM) -> Cook (6 PM to 1 AM) -> Summary -> next day.
-- Publishes the phase on ReplicatedStorage attributes so every client
-- (including late joiners) can show the right UI, and drives Lighting.ClockTime.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)

local DayCycleService = {}

local DAY = Config.Day

local PHASES = {
	{ id = "Catch", startClock = DAY.CatchStartClock, endClock = DAY.CatchEndClock, duration = DAY.CatchSeconds },
	{ id = "Cook", startClock = DAY.CatchEndClock, endClock = DAY.CookEndClock, duration = DAY.CookSeconds },
	{ id = "Summary", startClock = DAY.CookEndClock, endClock = DAY.CookEndClock, duration = DAY.SummarySeconds },
}

local phaseIndex = 1
local phaseStart = 0
local day = 1
local skipRequested = false
local nightOn: boolean? = nil

local function now(): number
	return workspace:GetServerTimeNow()
end

local function publish()
	local phase = PHASES[phaseIndex]
	ReplicatedStorage:SetAttribute("Day", day)
	ReplicatedStorage:SetAttribute("Phase", phase.id)
	ReplicatedStorage:SetAttribute("PhaseStart", phaseStart)
	ReplicatedStorage:SetAttribute("PhaseDuration", phase.duration)
	ReplicatedStorage:SetAttribute("PhaseStartClock", phase.startClock)
	ReplicatedStorage:SetAttribute("PhaseEndClock", phase.endClock)
end

local function setNightLights(on: boolean)
	nightOn = on
	for _, part in CollectionService:GetTagged("NightLight") do
		DayCycleService.ApplyLight(part, on)
	end
end

function DayCycleService.ApplyLight(part: Instance, on: boolean)
	if not part:IsA("BasePart") then
		return
	end
	for _, child in part:GetChildren() do
		if child:IsA("Light") or child:IsA("Fire") then
			child.Enabled = on
		end
	end
	local onMaterial = part:GetAttribute("OnMaterial")
	if on then
		part.Material = Enum.Material.Neon
	elseif typeof(onMaterial) == "string" then
		part.Material = (Enum.Material :: any)[onMaterial == "Neon" and "SmoothPlastic" or onMaterial]
	end
end

function DayCycleService.IsNight(): boolean
	local clock = Lighting.ClockTime
	return clock >= 18.2 or clock < 6.1
end

local function endOfDay()
	-- Summaries, then fish left in coolers spoil overnight.
	for _, player in Players:GetPlayers() do
		local today = DataService.TakeDaily(player)
		local spoiled = DataService.TakeCooler(player)
		local data = DataService.Get(player)
		if data then
			data.day = day + 1
		end
		Remotes.DaySummary:FireClient(player, {
			day = day,
			caught = today.caught,
			best = today.best,
			spoiled = #spoiled,
			money = data and data.money or 0,
		})
		DataService.Push(player)
	end
end

local function enterPhase(index: number)
	phaseIndex = index
	phaseStart = now()
	skipRequested = false
	local phase = PHASES[phaseIndex]
	if phase.id == "Summary" then
		endOfDay()
	end
	publish()
end

function DayCycleService.Skip()
	skipRequested = true
end

function DayCycleService.SetDay(newDay: number)
	day = newDay
	publish()
end

function DayCycleService.Start()
	-- The host's saved day carries over.
	task.spawn(function()
		local first = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
		local data = DataService.WaitFor(first)
		if data and data.day then
			day = data.day
			publish()
		end
	end)

	CollectionService:GetInstanceAddedSignal("NightLight"):Connect(function(part)
		if nightOn ~= nil then
			DayCycleService.ApplyLight(part, nightOn)
		end
	end)

	enterPhase(1)

	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		if accumulator < 0.1 then
			return
		end
		accumulator = 0

		local phase = PHASES[phaseIndex]
		local t = math.clamp((now() - phaseStart) / phase.duration, 0, 1)
		Lighting.ClockTime = (phase.startClock + (phase.endClock - phase.startClock) * t) % 24

		local night = DayCycleService.IsNight()
		if night ~= nightOn then
			setNightLights(night)
		end

		if t >= 1 or skipRequested then
			if phaseIndex == #PHASES then
				day += 1
				enterPhase(1)
			else
				enterPhase(phaseIndex + 1)
			end
		end
	end)
end

return DayCycleService
