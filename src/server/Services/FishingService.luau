-- Runs fishing on the server: gives out rods, validates casts, decides
-- which fish bites, and pays out catches. The client only plays the minigame.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local FishData = require(Shared.FishData)
local Layout = require(Shared.IslandLayout)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.DataService)

local FishingService = {}

local ROD_NAME = "Fishing Rod"
local F = Config.Fishing
local rng = Random.new()

type Session = {
	token: number,
	state: string, -- "flying" | "waiting" | "bite" | "reeling"
	bobber: BasePart?,
	beam: Beam?,
	fish: any,
	habitat: string,
	weight: number,
	value: number,
	biteDeadline: number,
	reelStart: number,
}

local sessions: { [Player]: Session } = {}
local lastCast: { [Player]: number } = {}
local tokenCounter = 0

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind or "info")
end

-- Builds the rod tool from parts so it needs no uploaded model.
local function buildRod(rodId: string): Tool
	local rodInfo = Config.Rods[rodId] or Config.Rods[Config.StartingRod]
	local tool = Instance.new("Tool")
	tool.Name = ROD_NAME
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = rodInfo.name
	tool:SetAttribute("RodId", rodId)
	-- Handle's +Z points out of the hand, like a classic sword grip.
	tool.Grip = CFrame.new(0, 0, -0.35, 0, 0, 1, 1, 0, 0, 0, 1, 0)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.32, 0.32, 1.4)
	handle.Color = Color3.fromRGB(176, 128, 82)
	handle.Material = Enum.Material.Wood
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local function attach(part: BasePart, offset: CFrame)
		part.CanCollide = false
		part.Massless = true
		part.Anchored = false
		part.CFrame = handle.CFrame * offset
		local weld = Instance.new("Weld")
		weld.Part0 = handle
		weld.Part1 = part
		weld.C0 = offset
		weld.Parent = part
		part.Parent = tool
	end

	-- Bamboo shaft (cylinders run along their X axis, so turn them to face +Z).
	local shaftLength = 7
	local shaft = Instance.new("Part")
	shaft.Name = "Shaft"
	shaft.Shape = Enum.PartType.Cylinder
	shaft.Size = Vector3.new(shaftLength, 0.16, 0.16)
	shaft.Color = rodInfo.color
	shaft.Material = Enum.Material.Wood
	attach(shaft, CFrame.new(0, 0, 0.7 + shaftLength / 2) * CFrame.Angles(0, math.rad(90), 0))

	-- Bamboo joints for detail.
	for i = 1, 4 do
		local ring = Instance.new("Part")
		ring.Name = "Joint"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.08, 0.2, 0.2)
		ring.Color = rodInfo.color:Lerp(Color3.new(0, 0, 0), 0.3)
		ring.Material = Enum.Material.Wood
		attach(ring, CFrame.new(0, 0, 0.7 + i * (shaftLength / 5)) * CFrame.Angles(0, math.rad(90), 0))
	end

	-- Reel.
	local reel = Instance.new("Part")
	reel.Name = "Reel"
	reel.Shape = Enum.PartType.Cylinder
	reel.Size = Vector3.new(0.2, 0.55, 0.55)
	reel.Color = Color3.fromRGB(60, 65, 75)
	reel.Material = Enum.Material.Metal
	attach(reel, CFrame.new(-0.3, 0, 0.9))

	-- Tip, where the line comes from.
	local tip = Instance.new("Attachment")
	tip.Name = "TipAttachment"
	tip.Position = Vector3.new(-shaftLength / 2, 0, 0)
	tip.Parent = shaft

	return tool
end

local function giveRod(player: Player)
	local backpack = player:WaitForChild("Backpack", 10)
	if not backpack then
		return
	end
	local character = player.Character
	if backpack:FindFirstChild(ROD_NAME) or (character and character:FindFirstChild(ROD_NAME)) then
		return
	end
	local data = DataService.WaitFor(player)
	buildRod(data and data.rod or Config.StartingRod).Parent = backpack
end

-- Swaps the player's rod for the one they have equipped in their save.
function FishingService.RefreshRod(player: Player)
	local data = DataService.Get(player)
	local character = player.Character
	local backpack = player:FindFirstChild("Backpack")
	if not data or not backpack then
		return
	end
	local wasHolding = false
	for _, container in { character, backpack } do
		if container then
			local old = container:FindFirstChild(ROD_NAME)
			if old then
				wasHolding = wasHolding or container == character
				old:Destroy()
			end
		end
	end
	local tool = buildRod(data.rod)
	tool.Parent = backpack
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if wasHolding and humanoid then
		humanoid:EquipTool(tool)
	end
end

local function splash(position: Vector3, size: number)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = position
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(220, 245, 255))
	emitter.LightEmission = 0.4
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5 * size),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new(0.1, 1)
	emitter.Speed = NumberRange.new(6 * size, 12 * size)
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.Acceleration = Vector3.new(0, -40, 0)
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Rate = 0
	emitter.Parent = part
	part.Parent = workspace
	emitter:Emit(math.floor(20 * size))
	Debris:AddItem(part, 2)
end

local function cleanup(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	if session.beam then
		session.beam:Destroy()
	end
	if session.bobber then
		session.bobber:Destroy()
	end
end

local function escape(player: Player, message: string)
	local session = sessions[player]
	if session and session.bobber then
		splash(session.bobber.Position, 0.6)
	end
	cleanup(player)
	Remotes.FishingState:FireClient(player, "escaped", { message = message })
end

local function equippedRod(player: Player): Tool?
	local character = player.Character
	local tool = character and character:FindFirstChild(ROD_NAME)
	if tool and tool:IsA("Tool") then
		return tool
	end
	return nil
end

local function makeBobber(position: Vector3): BasePart
	local bobber = Instance.new("Part")
	bobber.Name = "Bobber"
	bobber.Shape = Enum.PartType.Ball
	bobber.Size = Vector3.new(0.7, 0.7, 0.7)
	bobber.Color = Color3.fromRGB(230, 50, 50)
	bobber.Material = Enum.Material.SmoothPlastic
	bobber.Anchored = true
	bobber.CanCollide = false
	bobber.CanQuery = false
	bobber.Position = position + Vector3.new(0, 0.15, 0)

	local cap = Instance.new("Part")
	cap.Name = "Cap"
	cap.Shape = Enum.PartType.Ball
	cap.Size = Vector3.new(0.5, 0.5, 0.5)
	cap.Color = Color3.fromRGB(245, 245, 245)
	cap.Material = Enum.Material.SmoothPlastic
	cap.Anchored = true
	cap.CanCollide = false
	cap.CanQuery = false
	cap.Position = bobber.Position + Vector3.new(0, 0.3, 0)
	cap.Parent = bobber

	local attachment = Instance.new("Attachment")
	attachment.Name = "LineAttachment"
	attachment.Position = Vector3.new(0, 0.5, 0)
	attachment.Parent = bobber

	bobber.Parent = workspace
	return bobber
end

local function moveBobber(bobber: BasePart, offsetY: number, time: number)
	local info = TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local cap = bobber:FindFirstChild("Cap") :: BasePart?
	local base = bobber:GetAttribute("BaseY") :: number
	TweenService:Create(bobber, info, { Position = Vector3.new(bobber.Position.X, base + offsetY, bobber.Position.Z) }):Play()
	if cap then
		TweenService:Create(cap, info, { Position = Vector3.new(cap.Position.X, base + offsetY + 0.3, cap.Position.Z) }):Play()
	end
end

local function onCast(player: Player, target: any)
	if typeof(target) ~= "Vector3" then
		return
	end
	local now = os.clock()
	if lastCast[player] and now - lastCast[player] < F.CastCooldown then
		return
	end
	lastCast[player] = now

	local tool = equippedRod(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local data = DataService.Get(player)
	if not tool or not root or not data then
		return
	end

	cleanup(player)

	if #data.cooler >= Config.CoolerSlots then
		notify(player, "Your cooler is full. It empties at the end of the day.", "warning")
		Remotes.FishingState:FireClient(player, "reset")
		return
	end

	local rod = Config.Rods[data.rod]
	local flat = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
	if flat.Magnitude > rod.maxCastDistance + 8 then
		Remotes.FishingState:FireClient(player, "reset")
		return
	end

	-- Only water counts. Docks, rocks and sand all block the cast.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = false
	local result = workspace:Raycast(
		Vector3.new(target.X, Config.WaterLevel + 25, target.Z),
		Vector3.new(0, -60, 0),
		params
	)
	if not result or result.Material ~= Enum.Material.Water then
		notify(player, "Cast into open water!", "warning")
		Remotes.FishingState:FireClient(player, "reset")
		return
	end

	tokenCounter += 1
	local token = tokenCounter
	local landing = result.Position
	local habitat = Layout.habitat(landing.X, landing.Z)
	local flight = 0.35 + flat.Magnitude / 75

	local session: Session = {
		token = token,
		state = "flying",
		bobber = nil,
		beam = nil,
		fish = nil,
		habitat = habitat,
		weight = 0,
		value = 0,
		biteDeadline = 0,
		reelStart = 0,
	}
	sessions[player] = session
	-- The client flies a bobber along an arc; the real one lands after it.
	Remotes.FishingState:FireClient(player, "cast", { landing = landing, flight = flight, habitat = habitat })
	task.wait(flight)
	if sessions[player] ~= session then
		return
	end

	local bobber = makeBobber(landing)
	bobber:SetAttribute("BaseY", bobber.Position.Y)
	session.bobber = bobber
	session.state = "waiting"

	local beam = Instance.new("Beam")
	beam.Attachment0 = tool:FindFirstChild("TipAttachment", true) :: Attachment
	beam.Attachment1 = bobber:FindFirstChild("LineAttachment") :: Attachment
	beam.Width0 = 0.04
	beam.Width1 = 0.04
	beam.Color = ColorSequence.new(Color3.fromRGB(240, 240, 240))
	beam.Transparency = NumberSequence.new(0.2)
	beam.FaceCamera = true
	beam.CurveSize0 = 2
	beam.CurveSize1 = -1
	beam.Segments = 20
	beam.Parent = bobber
	session.beam = beam
	splash(landing, 0.5)

	-- Gentle idle bob while waiting.
	task.spawn(function()
		while sessions[player] == session and session.state == "waiting" do
			moveBobber(bobber, -0.08, 0.9)
			task.wait(0.9)
			if sessions[player] ~= session or session.state ~= "waiting" then
				break
			end
			moveBobber(bobber, 0.05, 0.9)
			task.wait(0.9)
		end
	end)

	local delay = rng:NextNumber(F.BiteDelayMin, F.BiteDelayMax)
	task.delay(delay, function()
		if sessions[player] ~= session or session.state ~= "waiting" then
			return
		end
		session.fish = FishData.roll(session.habitat, rod.luck, rng)
		session.state = "bite"
		session.biteDeadline = os.clock() + F.BiteWindow
		moveBobber(bobber, -0.6, 0.12)
		splash(bobber.Position, 0.8)
		Remotes.FishingState:FireClient(player, "bite")

		-- Small grace for network delay.
		task.delay(F.BiteWindow + 0.3, function()
			if sessions[player] == session and session.state == "bite" then
				escape(player, "Too slow! It got away.")
			end
		end)
	end)
end

local function onHook(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	if session.state == "waiting" or session.state == "flying" then
		-- Reeled in before anything bit.
		cleanup(player)
		Remotes.FishingState:FireClient(player, "reset")
		return
	end
	if session.state ~= "bite" then
		return
	end
	if os.clock() > session.biteDeadline + 0.35 then
		escape(player, "Too slow! It got away.")
		return
	end

	local data = DataService.Get(player)
	if not data then
		return
	end
	local rod = Config.Rods[data.rod]
	local fish = session.fish
	local weight, value, sizeT = FishData.rollSize(fish, rng)
	session.weight = weight
	session.value = value
	session.state = "reeling"
	session.reelStart = os.clock()
	if session.bobber then
		moveBobber(session.bobber, -0.35, 0.2)
	end

	local fight = FishData.fight(fish, sizeT)
	Remotes.FishingState:FireClient(player, "reelStart", {
		rarity = fish.rarity,
		habitat = session.habitat,
		big = sizeT > 0.6,
		speed = fight.speed,
		erratic = fight.erratic,
		drain = fight.drain,
		zoneSize = rod.zoneSize,
		reelSpeed = rod.reelSpeed,
		control = rod.control,
	})

	task.delay(F.MaxReelTime, function()
		if sessions[player] == session and session.state == "reeling" then
			escape(player, "The line went slack. It got away.")
		end
	end)
end

local function onReelResult(player: Player, success: any)
	local session = sessions[player]
	if not session or session.state ~= "reeling" then
		return
	end
	local elapsed = os.clock() - session.reelStart
	if success ~= true or elapsed < F.MinReelTime then
		escape(player, "The line snapped! It got away.")
		return
	end

	local fish = session.fish
	local weight, value = session.weight, session.value
	local landing = session.bobber and session.bobber.Position or nil
	local stored = DataService.AddToCooler(player, { id = fish.id, weight = weight, value = value })
	local isNew = DataService.RecordCatch(player, fish.id, weight)
	DataService.RecordDaily(player, fish.name, weight, value)

	if session.bobber then
		splash(session.bobber.Position, 1)
	end
	cleanup(player)
	DataService.Push(player)

	Remotes.FishingState:FireClient(player, "caught", {
		id = fish.id,
		name = fish.name,
		rarity = fish.rarity,
		description = fish.description,
		weight = weight,
		value = value,
		isNew = isNew,
		stored = stored,
		habitat = session.habitat,
		color = fish.color,
		position = landing,
	})
end

function FishingService.Start()
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			cleanup(player)
			task.spawn(giveRod, player)
			character.ChildRemoved:Connect(function(child)
				if child.Name == ROD_NAME then
					cleanup(player)
				end
			end)
		end)
	end)
	for _, player in Players:GetPlayers() do
		if player.Character then
			task.spawn(giveRod, player)
		end
	end

	Players.PlayerRemoving:Connect(function(player)
		cleanup(player)
		lastCast[player] = nil
	end)

	Remotes.CastRequest.OnServerEvent:Connect(onCast)
	Remotes.HookRequest.OnServerEvent:Connect(onHook)
	Remotes.ReelResult.OnServerEvent:Connect(onReelResult)
	Remotes.CancelFishing.OnServerEvent:Connect(cleanup)
end

return FishingService
