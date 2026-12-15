-- Client side of fishing: charge and cast, react to bites, run the reel
-- minigame, and show the results. The server makes every real decision.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local UI = script.Parent.Parent.UI
local Hud = require(UI.Hud)
local ReelMinigame = require(UI.ReelMinigame)

local FishingController = {}

local ROD_NAME = "Fishing Rod"
local player = Players.LocalPlayer

-- "idle" | "charging" | "waiting" | "bite" | "reeling"
local state = "idle"
local equippedTool: Tool? = nil
local chargeStart = 0
local chargeConnection: RBXScriptConnection?
local currentRod = Config.Rods[Config.StartingRod]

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

local function idleHint()
	if equippedTool then
		Hud.SetHint(Hud.IsTouch() and "Hold the screen to charge your cast" or "Hold click to charge your cast")
	else
		Hud.SetHint("")
	end
end

local function setState(newState: string)
	state = newState
	if newState == "idle" then
		Hud.ShowBite(false)
		Hud.ShowPower(false)
		idleHint()
	elseif newState == "waiting" then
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

-- Ping-pong 0 -> 1 -> 0 so timing the release matters.
local function chargeAlpha(): number
	local t = (os.clock() - chargeStart) * 0.9
	local phase = t % 2
	return phase <= 1 and phase or 2 - phase
end

local function startCharging()
	setState("charging")
	chargeStart = os.clock()
	Hud.ShowPower(true)
	Hud.SetHint("Release to cast!")
	chargeConnection = RunService.RenderStepped:Connect(function()
		Hud.SetPower(chargeAlpha())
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

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not equippedTool then
		setState("idle")
		return
	end

	local power = chargeAlpha()
	local minD = Config.Fishing.MinCastDistance
	local distance = minD + power * (currentRod.maxCastDistance - minD)
	-- Cast where the camera is looking, so players aim by turning the camera.
	local camera = workspace.CurrentCamera
	local look = camera and camera.CFrame.LookVector or root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(0, 0, -1)
	end
	local target = root.Position + flat.Unit * distance
	target = Vector3.new(target.X, Config.WaterLevel, target.Z)

	playCastAnimation()
	setState("waiting")
	Remotes.CastRequest:FireServer(target)
end

local function cancel()
	if chargeConnection then
		chargeConnection:Disconnect()
		chargeConnection = nil
	end
	if state == "waiting" or state == "bite" or state == "reeling" then
		Remotes.CancelFishing:FireServer()
	end
	ReelMinigame.Stop()
	setState("idle")
end

local function onInputBegan(input: InputObject, processed: boolean)
	if processed or not equippedTool or not isPress(input) then
		return
	end
	if state == "idle" then
		startCharging()
	elseif state == "waiting" then
		-- Reel in early.
		Remotes.HookRequest:FireServer()
	elseif state == "bite" then
		Remotes.HookRequest:FireServer()
		Hud.ShowBite(false)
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
	if newState == "bite" then
		if state == "waiting" then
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
	UserInputService.InputBegan:Connect(onInputBegan)
	UserInputService.InputEnded:Connect(onInputEnded)
	Remotes.FishingState.OnClientEvent:Connect(onFishingState)

	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

return FishingController
