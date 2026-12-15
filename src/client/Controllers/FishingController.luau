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
-- State
---------------------------------------------------------------------------

local function idleHint()
	if equippedTool then
		Hud.SetHint(Hud.IsTouch() and "Hold where you want to cast" or "Aim with the cursor. Hold click to charge your cast")
	else
		Hud.SetHint("")
	end
end

local function setState(newState: string)
	state = newState
	if newState ~= "charging" then
		hideReticle()
	end
	if newState == "idle" then
		Hud.ShowBite(false)
		Hud.ShowPower(false)
		idleHint()
	elseif newState == "waiting" or newState == "flying" then
		Hud.ShowBite(false)
		Hud.SetHint("Wait for a bite... (click to reel in)")
	elseif newState == "bite" then
		Hud.ShowBite(true)
		Hud.SetHint("")
	elseif newState == "reeling" then
		Hud.ShowBite(false)
		Hud.SetHint("")
	end
end

local function startCharging()
	setState("charging")
	chargeStart = os.clock()
	Hud.ShowPower(true)
	Hud.SetHint("Release to cast!")
	chargeConnection = RunService.RenderStepped:Connect(function()
		Hud.SetPower(chargeAlpha())
		updateReticle()
	end)
end

local function playCastAnimation()
	-- The default Animate script plays a swing when a tool gets this value.
	if equippedTool then
		local anim = Instance.new("StringValue")
		anim.Name = "toolanim"
		anim.Value = "Slash"
		anim.Parent = equippedTool
	end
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
	playCastAnimation()
	setState("flying")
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
		Hud.ShowBite(false)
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
			setState("idle")
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if child == equippedTool then
			equippedTool = nil
			cancel()
		end
	end)
	local existing = character:FindFirstChild(ROD_NAME)
	if existing and existing:IsA("Tool") then
		equippedTool = existing
		setState("idle")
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
		end
	elseif newState == "reelStart" then
		setState("reeling")
		ReelMinigame.Start(info, function(success)
			Remotes.ReelResult:FireServer(success)
		end)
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

	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

return FishingController
