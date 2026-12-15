-- Small helpers for building detailed models out of parts.

local CollectionService = game:GetService("CollectionService")

local Builder = {}

-- Creates an anchored part. `props` can hold any Part property plus:
--   Parent (defaults to the model passed in), Tag (adds a CollectionService tag).
function Builder.part(parent: Instance, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material?, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props and props.Shape then
		p.Shape = props.Shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if props then
		for key, value in props do
			if key == "Tag" then
				CollectionService:AddTag(p, value)
			elseif key ~= "Shape" then
				(p :: any)[key] = value
			end
		end
	end
	p.Parent = parent
	return p
end

-- A cylinder whose length runs along the CFrame's look (Z) axis... Roblox
-- cylinders run along X, so this rotates for you. `cf` is the centre.
function Builder.cylinderZ(parent: Instance, cf: CFrame, length: number, diameter: number, color: Color3, material: Enum.Material?, props: { [string]: any }?): Part
	local p = props or {}
	p.Shape = Enum.PartType.Cylinder
	return Builder.part(parent, cf * CFrame.Angles(0, math.rad(90), 0), Vector3.new(length, diameter, diameter), color, material, p)
end

-- A vertical cylinder centred at `cf`.
function Builder.cylinderY(parent: Instance, cf: CFrame, height: number, diameter: number, color: Color3, material: Enum.Material?, props: { [string]: any }?): Part
	local p = props or {}
	p.Shape = Enum.PartType.Cylinder
	return Builder.part(parent, cf * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(height, diameter, diameter), color, material, p)
end

-- A beam-like part stretched between two points.
function Builder.between(parent: Instance, a: Vector3, b: Vector3, thickness: number, color: Color3, material: Enum.Material?, props: { [string]: any }?): Part
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	return Builder.part(parent, CFrame.lookAt(mid, b), Vector3.new(thickness, thickness, len), color, material, props)
end

function Builder.wedge(parent: Instance, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material?): WedgePart
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = material or Enum.Material.SmoothPlastic
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = parent
	return w
end

function Builder.model(name: string, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- A wall in the local XY plane (width along X, height along Y), centred on
-- `cf` at its base, with rectangular openings cut out.
-- openings: { { x0, x1, y0, y1 } } in wall-local studs (x from -w/2 to w/2, y from 0).
function Builder.wall(parent: Instance, cf: CFrame, width: number, height: number, thickness: number, color: Color3, material: Enum.Material?, openings: { { number } }?)
	local holes: { { number } } = openings or {}
	table.sort(holes, function(a, b)
		return a[1] < b[1]
	end)
	local pieces = {}
	local function rect(x0: number, x1: number, y0: number, y1: number)
		if x1 - x0 > 0.01 and y1 - y0 > 0.01 then
			local p = Builder.part(
				parent,
				cf * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0),
				Vector3.new(x1 - x0, y1 - y0, thickness),
				color,
				material
			)
			table.insert(pieces, p)
		end
	end
	local cursor = -width / 2
	for _, o in holes do
		rect(cursor, o[1], 0, height) -- solid column before the opening
		rect(o[1], o[2], 0, o[3]) -- below
		rect(o[1], o[2], o[4], height) -- above
		cursor = o[2]
	end
	rect(cursor, width / 2, 0, height)
	return pieces
end

-- A framed window with glass and a cross mullion, set into an opening.
function Builder.window(parent: Instance, cf: CFrame, width: number, height: number, frameColor: Color3, mullions: boolean?)
	local f = 0.35
	Builder.part(parent, cf * CFrame.new(0, height / 2, 0), Vector3.new(width, height, 0.12), Color3.fromRGB(170, 210, 230), Enum.Material.Glass, { Transparency = 0.55, CastShadow = false })
	Builder.part(parent, cf * CFrame.new(0, f / 2, 0), Vector3.new(width + f * 2, f, 0.7), frameColor, Enum.Material.Wood)
	Builder.part(parent, cf * CFrame.new(0, height - f / 2, 0), Vector3.new(width + f * 2, f, 0.7), frameColor, Enum.Material.Wood)
	Builder.part(parent, cf * CFrame.new(-width / 2 - f / 2, height / 2, 0), Vector3.new(f, height, 0.7), frameColor, Enum.Material.Wood)
	Builder.part(parent, cf * CFrame.new(width / 2 + f / 2, height / 2, 0), Vector3.new(f, height, 0.7), frameColor, Enum.Material.Wood)
	-- sill
	Builder.part(parent, cf * CFrame.new(0, -0.1, -0.35), Vector3.new(width + 1, 0.3, 0.8), frameColor, Enum.Material.Wood)
	if mullions ~= false then
		Builder.part(parent, cf * CFrame.new(0, height / 2, 0), Vector3.new(0.2, height, 0.3), frameColor, Enum.Material.Wood)
		Builder.part(parent, cf * CFrame.new(0, height * 0.55, 0), Vector3.new(width, 0.2, 0.3), frameColor, Enum.Material.Wood)
	end
end

-- Text on a part face.
function Builder.sign(part: BasePart, text: string, textColor: Color3, face: Enum.NormalId?, font: Font?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.6
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.92, 0.84)
	label.Position = UDim2.fromScale(0.04, 0.08)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.FontFace = font or Font.new("rbxasset://fonts/families/FredokaOne.json")
	label.TextColor3 = textColor
	label.Parent = gui
	return label
end

-- A light that only switches on at night (handled by DayCycleService).
function Builder.nightLight(part: BasePart, color: Color3, range: number, brightness: number?, kind: string?)
	local light
	if kind == "Spot" then
		light = Instance.new("SpotLight")
		light.Angle = 70
		light.Face = Enum.NormalId.Bottom
	else
		light = Instance.new("PointLight")
	end
	light.Color = color
	light.Range = range
	light.Brightness = brightness or 1
	light.Shadows = false
	light.Enabled = false
	light.Parent = part
	part:SetAttribute("OnColor", part.Color)
	part:SetAttribute("OnMaterial", part.Material.Name)
	CollectionService:AddTag(part, "NightLight")
	return light
end

return Builder
