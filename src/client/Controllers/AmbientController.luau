-- Small things that make the island feel alive: the lighthouse beam at
-- night, seagulls circling the coast, and sprinting with Shift.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local AmbientController = {}

local player = Players.LocalPlayer

local function isNight(): boolean
	local c = Lighting.ClockTime
	return c >= 18.4 or c < 5.9
end

local function buildGull(): Model
	local gull = Instance.new("Model")
	gull.Name = "Seagull"
	local function part(name: string, size: Vector3, color: Color3)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = gull
		return p
	end
	part("Body", Vector3.new(0.6, 0.5, 1.7), Color3.fromRGB(245, 245, 245))
	part("Head", Vector3.new(0.45, 0.45, 0.5), Color3.fromRGB(250, 250, 250))
	part("Beak", Vector3.new(0.12, 0.12, 0.35), Color3.fromRGB(245, 190, 60))
	part("WingL", Vector3.new(2.4, 0.08, 0.8), Color3.fromRGB(200, 205, 210))
	part("WingR", Vector3.new(2.4, 0.08, 0.8), Color3.fromRGB(200, 205, 210))
	gull.Parent = workspace
	return gull
end

local function placeGull(gull: Model, cf: CFrame, flap: number)
	(gull:FindFirstChild("Body") :: BasePart).CFrame = cf
	;(gull:FindFirstChild("Head") :: BasePart).CFrame = cf * CFrame.new(0, 0.2, -1)
	;(gull:FindFirstChild("Beak") :: BasePart).CFrame = cf * CFrame.new(0, 0.15, -1.4)
	;(gull:FindFirstChild("WingL") :: BasePart).CFrame = cf * CFrame.new(-0.3, 0.1, 0) * CFrame.Angles(0, 0, flap) * CFrame.new(-1.2, 0, 0)
	;(gull:FindFirstChild("WingR") :: BasePart).CFrame = cf * CFrame.new(0.3, 0.1, 0) * CFrame.Angles(0, 0, -flap) * CFrame.new(1.2, 0, 0)
end

function AmbientController.Start()
	-- Seagulls circle the restaurant beach and the dock.
	local gulls = {}
	task.spawn(function()
		local restaurant = ReplicatedStorage:GetAttribute("RestaurantPosition")
		local dock = ReplicatedStorage:GetAttribute("DockPosition")
		while typeof(restaurant) ~= "Vector3" or typeof(dock) ~= "Vector3" do
			task.wait(1)
			restaurant = ReplicatedStorage:GetAttribute("RestaurantPosition")
			dock = ReplicatedStorage:GetAttribute("DockPosition")
		end
		local centres = { restaurant + Vector3.new(0, 0, 0), dock, restaurant:Lerp(dock, 0.5) }
		for i = 1, 5 do
			table.insert(gulls, {
				model = buildGull(),
				centre = centres[(i % #centres) + 1],
				radius = 30 + i * 9,
				height = 28 + i * 4,
				speed = 0.18 + i * 0.03,
				phase = i * 1.7,
			})
		end
	end)

	local beams: { BasePart } = {}
	local function track(pivot: Instance)
		if pivot:IsA("BasePart") then
			table.insert(beams, pivot)
		end
	end
	CollectionService:GetInstanceAddedSignal("LighthouseBeam"):Connect(track)
	for _, pivot in CollectionService:GetTagged("LighthouseBeam") do
		track(pivot)
	end

	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, g in gulls do
			local a = t * g.speed + g.phase
			local pos = g.centre + Vector3.new(math.cos(a) * g.radius, g.height + math.sin(t * 0.7 + g.phase) * 3, math.sin(a) * g.radius)
			local ahead = g.centre + Vector3.new(math.cos(a + 0.1) * g.radius, g.height, math.sin(a + 0.1) * g.radius)
			local flap = math.sin(t * 6 + g.phase) * 0.45
			placeGull(g.model, CFrame.lookAt(pos, ahead) * CFrame.Angles(0, 0, -0.25), flap)
		end

		local night = isNight()
		for i = #beams, 1, -1 do
			local pivot = beams[i]
			if not pivot.Parent then
				table.remove(beams, i)
			else
				pivot.CFrame = CFrame.new(pivot.Position) * CFrame.Angles(0, t * 0.8, 0)
				for _, beam in pivot.Parent:GetChildren() do
					if beam.Name == "Beam" and beam:IsA("BasePart") then
						beam.Transparency = night and 0.88 or 1
					end
				end
			end
		end
	end)

	-- Sprint with Shift (or the left stick button on a controller).
	local sprinting = false
	local function apply()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = sprinting and 26 or 16
		end
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
			sprinting = true
			apply()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
			sprinting = false
			apply()
		end
	end)
end

return AmbientController
