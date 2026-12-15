-- Client side of fishing: aim at the cursor, charge and cast with an arcing
-- bobber, react to bites, run the reel minigame, and show the catch.
-- The server makes every real decision.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local FishData = require(Shared.FishData)
local Layout = require(Shared.IslandLayout)
local Remotes = require(Shared.Remotes)
local Sounds = require(Shared.Sounds)

local UI = script.Parent.Parent.UI
local Hud = require(UI.Hud)
local ReelMinigame = require(UI.ReelMinigame)

local FishingController = {}

local ROD_NAME = "Fishing Rod"
local player = Players.LocalPlayer

-- "idle" | "charging" | "flying" | "waiting" | "bite" | "reeling"
local state = "idle"
local equippedTool: Tool? = nil
local chargeStart = 0
local chargeConnection: RBXScriptConnection?
local currentRod = Config.Rods[Config.StartingRod]
local touchAim: Vector2? = nil

local reticle: Part
local reticleLabel: TextLabel
local reticleGui: BillboardGui

local PRESS_INPUTS = {
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.Touch] = true,
}
local PRESS_KEYS = {
	[Enum.KeyCode.ButtonR2] = true,
}

local function isPress(input: InputObject): boolean
	return PRESS_INPUTS[input.UserInputType] == true or PRESS_KEYS[input.KeyCode] == true
end

local function rootPart(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

---------------------------------------------------------------------------
-- Aiming
---------------------------------------------------------------------------

local function buildReticle()
	reticle = Instance.new("Part")
	reticle.Name = "CastReticle"
	reticle.Shape = Enum.PartType.Cylinder
	reticle.Size = Vector3.new(0.1, 3.2, 3.2)
	reticle.Anchored = true
	reticle.CanCollide = false
	reticle.CanQuery = false
	reticle.CanTouch = false
	reticle.CastShadow = false
	reticle.Material = Enum.Material.Neon
	reticle.Transparency = 1
	reticle.Parent = workspace

	reticleGui = Instance.new("BillboardGui")
	reticleGui.Size = UDim2.fromOffset(180, 40)
	reticleGui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	reticleGui.AlwaysOnTop = true
	reticleGui.LightInfluence = 0
	reticleGui.Enabled = false
	reticleGui.Adornee = reticle
	reticleGui.Parent = player:WaitForChild("PlayerGui")
	reticleLabel = Instance.new("TextLabel")
	reticleLabel.Size = UDim2.fromScale(1, 1)
	reticleLabel.BackgroundTransparency = 1
	reticleLabel.TextColor3 = Color3.new(1, 1, 1)
	reticleLabel.TextStrokeTransparency = 0.5
	reticleLabel.TextSize = 15
	reticleLabel.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.SemiBold)
	reticleLabel.Parent = reticleGui
end

-- Direction from the player toward the cursor (or the touch), flat on the water.
local function aimDirection(root: BasePart): Vector3
	local camera = workspace.CurrentCamera
	local screen: Vector2
	if touchAim then
		screen = touchAim
	elseif UserInputService.MouseEnabled then
		screen = UserInputService:GetMouseLocation()
	else
		screen = camera.ViewportSize / 2
	end
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	local dir: Vector3
	if ray.Direction.Y < -0.01 then
		local t = (Config.WaterLevel - ray.Origin.Y) / ray.Direction.Y
		local hit = ray.Origin + ray.Direction * t
		dir = Vector3.new(hit.X - root.Position.X, 0, hit.Z - root.Position.Z)
	else
		dir = Vector3.new(ray.Direction.X, 0, ray.Direction.Z)
	end
	if dir.Magnitude < 0.5 then
		local look = camera.CFrame.LookVector
		dir = Vector3.new(look.X, 0, look.Z)
	end
	return dir.Unit
end

local function surfaceAt(x: number, z: number): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Instance, reticle }
	params.IgnoreWater = false
	local result = workspace:Raycast(Vector3.new(x, 150, z), Vector3.new(0, -260, 0), params)
	if result then
		return result.Position, result.Material == Enum.Material.Water
	end
	return Vector3.new(x, Config.WaterLevel, z), true
end

-- Ping-pong 0 -> 1 -> 0 so timing the release matters.
local function chargeAlpha(): number
	local t = (os.clock() - chargeStart) * 0.85
	local phase = t % 2
	return phase <= 1 and phase or 2 - phase
end

local function castTarget(): (Vector3?, Vector3?)
	local root = rootPart()
	if not root then
		return nil, nil
	end
	local dir = aimDirection(root)
	local minD = Config.Fishing.MinCastDistance
	local distance = minD + chargeAlpha() * (currentRod.maxCastDistance - minD)
	local p = root.Position + dir * distance
	return Vector3.new(p.X, Config.WaterLevel, p.Z), dir
end

local function updateReticle()
	local target = castTarget()
	if not target then
		return
	end
	local surface, isWater = surfaceAt(target.X, target.Z)
	reticle.CFrame = CFrame.new(surface + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local pulse = 0.35 + 0.15 * math.sin(os.clock() * 8)
	reticle.Transparency = pulse
	if isWater then
		local habitat = FishData.Habitats[Layout.habitat(target.X, target.Z)]
		reticle.Color = habitat.color
		reticleLabel.Text = habitat.name
		reticleLabel.TextColor3 = Color3.new(1, 1, 1)
	else
		reticle.Color = Color3.fromRGB(255, 90, 80)
		reticleLabel.Text = "Not water"
		reticleLabel.TextColor3 = Color3.fromRGB(255, 150, 140)
	end
	reticleGui.Enabled = true
end

local function hideReticle()
	reticle.Transparency = 1
	reticleGui.Enabled = false
end

---------------------------------------------------------------------------
-- Rod and arm animation (local: moves the shoulder joint and the rod's welds)
---------------------------------------------------------------------------

type Pose = {
	shoulder: Motor6D?,
	shoulderC0: CFrame?,
	tipWeld: Weld?,
	tipC0: CFrame?,
	crankWeld: Weld?,
	crankC0: CFrame?,
	reelLoop: Sound?,
	dragLoop: Sound?,
}
local pose: Pose = {}
local armAngle = 0 -- current raise of the arm, radians (+ = up)
local armTarget = 0
local tipBend = 0
local crankAngle = 0
local bendToward: Vector3? = nil

local function findShoulder(character: Model): Motor6D?
	local upper = character:FindFirstChild("RightUpperArm")
	local joint = upper and upper:FindFirstChild("RightShoulder")
	if not joint then
		local torso = character:FindFirstChild("Torso")
		joint = torso and torso:FindFirstChild("Right Shoulder")
	end
	if joint and joint:IsA("Motor6D") then
		return joint
	end
	return nil
end

local function loopSound(name: string, parent: Instance, speed: number): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = Sounds.Ids[name]
	sound.Looped = true
	sound.Volume = 0
	sound.PlaybackSpeed = speed
	sound.RollOffMaxDistance = 60
	sound.Parent = parent
	sound:Play()
	return sound
end

local function bindPose(tool: Tool)
	local character = player.Character
	if not character then
		return
	end
	local shoulder = findShoulder(character)
	local tipPart = tool:FindFirstChild("RodTip")
	local tipWeld = tipPart and tipPart:FindFirstChild("TipWeld") :: Weld?
	local crank = tool:FindFirstChild("ReelHandle")
	local crankWeld = crank and crank:FindFirstChild("CrankWeld") :: Weld?
	local handle = tool:FindFirstChild("Handle")
	pose = {
		shoulder = shoulder,
		shoulderC0 = shoulder and shoulder.C0,
		tipWeld = tipWeld,
		tipC0 = tipWeld and tipWeld.C0,
		crankWeld = crankWeld,
		crankC0 = crankWeld and crankWeld.C0,
		reelLoop = handle and loopSound("ReelClick", handle, 2.2),
		dragLoop = handle and loopSound("LineDrag", handle, 0.55),
	}
	armAngle, armTarget, tipBend = 0, 0, 0
end

local function unbindPose()
	if pose.shoulder and pose.shoulderC0 then
		pose.shoulder.C0 = pose.shoulderC0
	end
	if pose.reelLoop then
		pose.reelLoop:Destroy()
	end
	if pose.dragLoop then
		pose.dragLoop:Destroy()
	end
	pose = {}
end

-- Rotates a joint's C0 about a world-space axis.
local function rotateC0(baseC0: CFrame, frame: CFrame, worldAxis: Vector3, angle: number): CFrame
	local localAxis = (frame * baseC0):VectorToObjectSpace(worldAxis)
	if localAxis.Magnitude < 1e-3 then
		return baseC0
	end
	return baseC0 * CFrame.fromAxisAngle(localAxis.Unit, angle)
end

local function updatePose(dt: number)
	local root = rootPart()
	if not root then
		return
	end
	armAngle += (armTarget - armAngle) * math.min(1, dt * 14)
	local shoulder, base = pose.shoulder, pose.shoulderC0
	if shoulder and base and shoulder.Part0 then
		shoulder.C0 = rotateC0(base, shoulder.Part0.CFrame, root.CFrame.RightVector, armAngle)
	end
	local tipWeld, tipBase = pose.tipWeld, pose.tipC0
	if tipWeld and tipBase and tipWeld.Part0 then
		local butt = tipWeld.Part0
		local rodDir = -butt.CFrame.XVector
		local toward = bendToward or Vector3.new(0, -1, 0)
		local axis = rodDir:Cross(toward)
		if axis.Magnitude > 1e-3 then
			local localAxis = butt.CFrame:VectorToObjectSpace(axis.Unit)
			tipWeld.C0 = tipBase * CFrame.fromAxisAngle(localAxis, tipBend)
		end
	end
	local crankWeld, crankBase = pose.crankWeld, pose.crankC0
	if crankWeld and crankBase then
		crankWeld.C0 = crankBase * CFrame.Angles(crankAngle, 0, 0)
	end
end

local function relaxPose()
	armTarget = 0
	tipBend = 0
	bendToward = nil
	if pose.reelLoop then
		pose.reelLoop.Volume = 0
	end
	if pose.dragLoop then
		pose.dragLoop.Volume = 0
	end
end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------

local function idleHint()
	if equippedTool then
		Hud.SetHint(Hud.IsTouch() and "Hold where you want to cast" or "Aim with the cursor. Hold click to charge your cast")
	else
		Hud.SetHint("")
	end
end

local castsThisSession = 0

local function setState(newState: string)
	state = newState
	if newState ~= "charging" then
		hideReticle()
	end
	if newState == "idle" then
		Hud.ShowPower(false)
		relaxPose()
		idleHint()
	elseif newState == "waiting" or newState == "flying" then
		-- A short tip for the first few casts only; after that the bobber says it all.
		Hud.SetHint(castsThisSession <= 3 and "Watch the bobber. Click when it goes under" or "")
	elseif newState == "bite" or newState == "reeling" then
		Hud.SetHint("")
	end
end

local function startCharging()
	setState("charging")
	chargeStart = os.clock()
	Hud.ShowPower(true)
	Hud.SetHint("Release to cast!")
	chargeConnection = RunService.RenderStepped:Connect(function()
		local alpha = chargeAlpha()
		Hud.SetPower(alpha)
		updateReticle()
		armTarget = math.rad(35 + 45 * alpha) -- rod raised back over the shoulder
		tipBend = -0.15 * alpha
	end)
end

local function playCastAnimation()
	-- Whip the rod forward, then settle with the tip pointing at the water.
	local root = rootPart()
	if root then
		Sounds.play("Cast", root, 0.35, 1.25)
	end
	armTarget = math.rad(-30)
	tipBend = 0.35
	task.delay(0.22, function()
		if state == "flying" or state == "waiting" then
			armTarget = math.rad(-8)
			tipBend = 0.08
		end
	end)
end

local function releaseCast()
	if chargeConnection then
		chargeConnection:Disconnect()
		chargeConnection = nil
	end
	Hud.ShowPower(false)
	local root = rootPart()
	local target, dir = castTarget()
	touchAim = nil
	if not root or not equippedTool or not target or not dir then
		setState("idle")
		return
	end
	-- Face the cast.
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	castsThisSession += 1
	setState("flying")
	playCastAnimation()
	Remotes.CastRequest:FireServer(target)
end

local function cancel()
	if chargeConnection then
		chargeConnection:Disconnect()
		chargeConnection = nil
	end
	touchAim = nil
	if state ~= "idle" and state ~= "charging" then
		Remotes.CancelFishing:FireServer()
	end
	ReelMinigame.Stop()
	setState("idle")
end

---------------------------------------------------------------------------
-- Effects
---------------------------------------------------------------------------

local function rodTip(): Vector3?
	local tip = equippedTool and equippedTool:FindFirstChild("TipAttachment", true) :: Attachment?
	return tip and tip.WorldPosition or nil
end

-- A bobber that flies from the rod tip to where the cast lands.
local function flyBobber(landing: Vector3, flight: number)
	local from = rodTip() or (rootPart() and (rootPart() :: BasePart).Position + Vector3.new(0, 4, 0))
	if not from then
		return
	end
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(0.7, 0.7, 0.7)
	ball.Color = Color3.fromRGB(230, 50, 50)
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CastShadow = false
	ball.Parent = workspace
	local trail0 = Instance.new("Attachment")
	trail0.Parent = ball
	local start = os.clock()
	local height = math.max(6, (landing - from).Magnitude * 0.35)
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - start) / flight, 0, 1)
		local p = from:Lerp(landing, t) + Vector3.new(0, math.sin(t * math.pi) * height, 0)
		ball.Position = p
		if t >= 1 then
			connection:Disconnect()
			ball:Destroy()
		end
	end)
end

local function fishModel(color: Color3, size: number): Model
	local model = Instance.new("Model")
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(0.5, 0.7, 1.6) * size
	body.Color = color
	body.Material = Enum.Material.SmoothPlastic
	body.Reflectance = 0.15
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = body
	body.Parent = model
	local tail = Instance.new("WedgePart")
	tail.Name = "Tail"
	tail.Size = Vector3.new(0.1, 0.8, 0.6) * size
	tail.Color = color:Lerp(Color3.new(0, 0, 0), 0.2)
	tail.Anchored = true
	tail.CanCollide = false
	tail.CanQuery = false
	tail.Parent = model
	local belly = Instance.new("Part")
	belly.Name = "Belly"
	belly.Size = Vector3.new(0.42, 0.35, 1.3) * size
	belly.Color = Color3.fromRGB(235, 235, 230)
	belly.Anchored = true
	belly.CanCollide = false
	belly.CanQuery = false
	local bmesh = Instance.new("SpecialMesh")
	bmesh.MeshType = Enum.MeshType.Sphere
	bmesh.Parent = belly
	belly.Parent = model
	model.PrimaryPart = body
	model.Parent = workspace
	return model
end

-- The caught fish leaps out of the water and arcs to the player.
local function fishLeap(info)
	local root = rootPart()
	local from: Vector3? = info.position
	if not root or typeof(from) ~= "Vector3" then
		return
	end
	local size = math.clamp(0.8 + math.log(1 + info.weight) * 0.45, 0.8, 4)
	local model = fishModel(info.color or Color3.fromRGB(160, 170, 180), size)
	local body = model:FindFirstChild("Body") :: BasePart
	local tail = model:FindFirstChild("Tail") :: BasePart
	local belly = model:FindFirstChild("Belly") :: BasePart
	local to = root.Position + root.CFrame.LookVector * 3 + Vector3.new(0, 1.5, 0)
	local start = os.clock()
	local duration = 0.85
	local height = 6 + size * 1.5
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - start) / duration, 0, 1)
		local p = from:Lerp(to, t) + Vector3.new(0, math.sin(t * math.pi) * height, 0)
		local flop = math.sin(os.clock() * 22) * 0.5
		local cf = CFrame.lookAt(p, to + Vector3.new(0, 0.01, 0)) * CFrame.Angles(math.sin(t * math.pi) * -0.8, flop, 0)
		body.CFrame = cf
		belly.CFrame = cf * CFrame.new(0, -0.15 * size, 0)
		tail.CFrame = cf * CFrame.new(0, 0, 0.95 * size) * CFrame.Angles(0, math.rad(90) + flop, 0)
		if t >= 1 then
			connection:Disconnect()
			task.delay(0.4, function()
				model:Destroy()
			end)
		end
	end)
	-- a splash where it left the water
	local splashPart = Instance.new("Part")
	splashPart.Anchored = true
	splashPart.CanCollide = false
	splashPart.Transparency = 1
	splashPart.Position = from
	splashPart.Parent = workspace
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(230, 250, 255))
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	emitter.Speed = NumberRange.new(8, 16)
	emitter.SpreadAngle = Vector2.new(30, 30)
	emitter.Acceleration = Vector3.new(0, -45, 0)
	emitter.Lifetime = NumberRange.new(0.5, 0.9)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Rate = 0
	emitter.Parent = splashPart
	emitter:Emit(math.floor(20 + size * 10))
	Debris:AddItem(splashPart, 2)
end

---------------------------------------------------------------------------
-- Input and server events
---------------------------------------------------------------------------

local function onInputBegan(input: InputObject, processed: boolean)
	if processed or not equippedTool or not isPress(input) then
		return
	end
	if state == "idle" then
		if input.UserInputType == Enum.UserInputType.Touch then
			touchAim = Vector2.new(input.Position.X, input.Position.Y)
		end
		startCharging()
	elseif state == "waiting" or state == "flying" then
		Remotes.HookRequest:FireServer() -- reel in early
	elseif state == "bite" then
		Remotes.HookRequest:FireServer()
		armTarget = math.rad(40) -- strike: snap the rod up to set the hook
	end
end

local function onInputChanged(input: InputObject)
	if state == "charging" and input.UserInputType == Enum.UserInputType.Touch and touchAim then
		touchAim = Vector2.new(input.Position.X, input.Position.Y)
	end
end

local function onInputEnded(input: InputObject)
	if state == "charging" and isPress(input) then
		releaseCast()
	end
end

local function watchCharacter(character: Model)
	equippedTool = nil
	setState("idle")
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and child.Name == ROD_NAME then
			equippedTool = child
			child:WaitForChild("Handle", 5)
			bindPose(child)
			setState("idle")
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if child == equippedTool then
			equippedTool = nil
			cancel()
			unbindPose()
		end
	end)
	local existing = character:FindFirstChild(ROD_NAME)
	if existing and existing:IsA("Tool") then
		equippedTool = existing
		bindPose(existing)
		setState("idle")
	end
end

-- Our bobber (the server's), found by the line that runs to our rod tip.
local function findBobber(): BasePart?
	local tip = equippedTool and equippedTool:FindFirstChild("TipAttachment", true)
	if not tip then
		return nil
	end
	for _, child in workspace:GetChildren() do
		if child.Name == "Bobber" and child:IsA("BasePart") then
			local beam = child:FindFirstChildOfClass("Beam")
			if beam and beam.Attachment0 == tip then
				return child
			end
		end
	end
	return nil
end

local reelBobber: BasePart? = nil
local reelFrom: Vector3? = nil
local lastSplash = 0

local function splashAt(position: Vector3, amount: number)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	part.Position = position
	part.Parent = workspace
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(230, 250, 255))
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	emitter.Speed = NumberRange.new(5, 11)
	emitter.SpreadAngle = Vector2.new(40, 40)
	emitter.Acceleration = Vector3.new(0, -40, 0)
	emitter.Lifetime = NumberRange.new(0.4, 0.7)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Rate = 0
	emitter.Parent = part
	emitter:Emit(amount)
	Debris:AddItem(part, 2)
end

-- Every frame of the fight: arm pumps, rod bends toward the fish, the reel
-- spins and clicks, line screams out when it runs, and the bobber is dragged
-- around and closer as the catch meter fills.
local function onReelTick(t: ReelMinigame.Tick)
	local root = rootPart()
	if not root then
		return
	end
	local dt = 1 / 60
	local strain = t.inZone and 0.4 or 0.9
	armTarget = math.rad((t.holding and 22 or 6) - 14 * t.dart + math.sin(os.clock() * 30) * 2 * strain)
	tipBend = 0.25 + 0.45 * strain + 0.3 * t.dart
	if t.holding then
		crankAngle += dt * 16
	end
	if pose.reelLoop then
		pose.reelLoop.Volume = t.holding and 0.35 or 0
	end
	if pose.dragLoop then
		pose.dragLoop.Volume = math.clamp((t.inZone and 0 or 0.25) + t.dart * 0.5, 0, 0.6)
	end

	if reelBobber and reelBobber.Parent and reelFrom then
		local home = root.Position + root.CFrame.LookVector * 7
		local towardPlayer = Vector3.new(home.X - reelFrom.X, 0, home.Z - reelFrom.Z)
		local side = Vector3.new(-towardPlayer.Z, 0, towardPlayer.X)
		side = side.Magnitude > 0.1 and side.Unit or Vector3.new(1, 0, 0)
		local base = reelFrom:Lerp(Vector3.new(home.X, reelFrom.Y, home.Z), t.progress * 0.7)
		local p = base + side * ((t.fishPos - 0.5) * 8) + Vector3.new(0, -0.35 - 0.3 * t.dart, 0)
		reelBobber.Position = p
		local cap = reelBobber:FindFirstChild("Cap") :: BasePart?
		if cap then
			cap.Position = p + Vector3.new(0, 0.3, 0)
		end
		bendToward = (p - (rodTip() or root.Position)).Unit
		if t.dart > 0.6 and os.clock() - lastSplash > 0.35 then
			lastSplash = os.clock()
			splashAt(Vector3.new(p.X, reelFrom.Y, p.Z), 12)
			Sounds.play("Splash", p, 0.3, 1.3)
		end
	end
end

local function onFishingState(newState: string, info)
	if newState == "cast" then
		if info and typeof(info.landing) == "Vector3" then
			flyBobber(info.landing, info.flight)
		end
	elseif newState == "bite" then
		if state == "waiting" or state == "flying" then
			setState("bite")
			tipBend = 0.3 -- the rod tip dips with the bite
		end
	elseif newState == "nibble" then
		-- a tiny twitch of the rod tip
		tipBend = 0.18
		task.delay(0.15, function()
			if state == "waiting" then
				tipBend = 0.08
			end
		end)
	elseif newState == "reelStart" then
		setState("reeling")
		reelBobber = findBobber()
		reelFrom = reelBobber and Vector3.new(reelBobber.Position.X, reelBobber:GetAttribute("BaseY") or Config.WaterLevel, reelBobber.Position.Z) or nil
		ReelMinigame.Start(info, function(success)
			reelBobber = nil
			Remotes.ReelResult:FireServer(success)
		end, onReelTick)
	elseif newState == "caught" then
		ReelMinigame.Stop()
		setState("idle")
		fishLeap(info)
		Hud.ShowCatch(info)
		if not info.stored then
			Hud.Toast("Your cooler is full. It empties at the end of the day.", "warning")
		end
	elseif newState == "escaped" then
		ReelMinigame.Stop()
		reelBobber = nil
		if info and typeof(info.message) == "string" and string.find(info.message, "snapped") then
			local root = rootPart()
			if root then
				Sounds.play("Snap", root, 0.6, 1)
			end
		end
		setState("idle")
		Hud.Toast(info and info.message or "It got away!", "danger")
	elseif newState == "reset" then
		ReelMinigame.Stop()
		setState("idle")
	end
end

function FishingController.OnData(snapshot)
	if snapshot and Config.Rods[snapshot.rod] then
		currentRod = Config.Rods[snapshot.rod]
	end
end

function FishingController.Start()
	buildReticle()
	UserInputService.InputBegan:Connect(onInputBegan)
	UserInputService.InputChanged:Connect(onInputChanged)
	UserInputService.InputEnded:Connect(onInputEnded)
	Remotes.FishingState.OnClientEvent:Connect(onFishingState)

	RunService.RenderStepped:Connect(function(dt)
		if equippedTool then
			updatePose(dt)
		end
	end)

	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

return FishingController
