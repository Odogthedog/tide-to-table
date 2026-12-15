-- Custom 3D assets (trees, plants, rocks, roof panels) from the imported
-- asset pack, assets/TideToTable_Assets.obj. Import it once in Studio and
-- put the imported model in ServerStorage named "TideAssets" (README:
-- "Import the 3D assets"). Until then, everything falls back to the
-- part-built versions, so the game works either way.
--
-- The pack's objects are named "<Variant>_<Piece>", e.g. PalmA_Trunk.

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = {}

type Piece = { part: BasePart, kind: string, offset: CFrame }
type Variant = { pieces: { Piece }, height: number }

local variants: { [string]: Variant }? = nil

local function load(): { [string]: Variant }
	if variants then
		return variants
	end
	local found: { [string]: Variant } = {}
	local folder = ServerStorage:FindFirstChild("TideAssets") or ReplicatedStorage:FindFirstChild("TideAssets")
	if folder then
		-- group the mesh pieces by variant
		local groups: { [string]: { BasePart } } = {}
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") then
				local variant, kind = string.match(d.Name, "^(%w+)_(%w+)$")
				if variant and kind then
					groups[variant] = groups[variant] or {}
					table.insert(groups[variant], d)
				end
			end
		end
		-- each variant's base: the bottom-centre of all its pieces together
		for name, parts in groups do
			local minV = Vector3.new(math.huge, math.huge, math.huge)
			local maxV = -minV
			for _, p in parts do
				local half = p.Size / 2
				minV = minV:Min(p.Position - half)
				maxV = maxV:Max(p.Position + half)
			end
			local base = CFrame.new((minV.X + maxV.X) / 2, minV.Y, (minV.Z + maxV.Z) / 2)
			local pieces = {}
			for _, p in parts do
				local _, kind = string.match(p.Name, "^(%w+)_(%w+)$")
				table.insert(pieces, { part = p, kind = kind :: string, offset = base:ToObjectSpace(p.CFrame) })
			end
			found[name] = { pieces = pieces, height = maxV.Y - minV.Y }
		end
	end
	variants = found
	return found
end

function Assets.has(variant: string): boolean
	return load()[variant] ~= nil
end

-- Names of the variants starting with `prefix` ("Palm" -> PalmA, PalmB...).
function Assets.list(prefix: string): { string }
	local out = {}
	for name in load() do
		if string.sub(name, 1, #prefix) == prefix then
			table.insert(out, name)
		end
	end
	table.sort(out)
	return out
end

-- Places a copy of a variant standing on `ground`, scaled, and coloured per
-- piece: style[kind] = { color = Color3, material = Enum.Material, collide = bool }.
function Assets.place(variant: string, parent: Instance, ground: CFrame, scale: number, style: { [string]: any }): Model?
	local v = load()[variant]
	if not v then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = variant
	for _, piece in v.pieces do
		local part = piece.part:Clone()
		part.Anchored = true
		local look = style[piece.kind] or {}
		if look.color then
			part.Color = look.color
		end
		if look.material then
			part.Material = look.material
		end
		part.CanCollide = look.collide == true
		part.CanQuery = look.collide == true
		part.CanTouch = false
		part.CastShadow = true
		part.Size = piece.part.Size * scale
		local o = piece.offset
		part.CFrame = ground * (CFrame.new(o.Position * scale) * o.Rotation)
		part.Parent = model
	end
	model.WorldPivot = ground
	model.Parent = parent
	return model
end

-- A mesh panel stretched to `size` (roofs). Returns nil if the pack isn't imported.
function Assets.panel(variant: string, parent: Instance, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material): BasePart?
	local v = load()[variant]
	if not v or not v.pieces[1] then
		return nil
	end
	local part = v.pieces[1].part:Clone()
	part.Anchored = true
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material
	part.Parent = parent
	return part
end

-- Forget what was loaded (after importing the pack while Studio is open).
function Assets.reload()
	variants = nil
end

return Assets
