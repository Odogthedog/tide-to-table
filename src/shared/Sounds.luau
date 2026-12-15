-- Every sound in the game, in one place. These use sounds that ship with
-- Roblox so they always load. To use better ones, upload or pick sounds in
-- the Creator Store and paste their "rbxassetid://123..." ids here.

local Debris = game:GetService("Debris")

local Sounds = {}

Sounds.Ids = {
	Splash = "rbxasset://sounds/impact_water.mp3", -- bobber landing, fish jumping
	Bite = "rbxasset://sounds/impact_water.mp3", -- the bobber getting pulled under (played higher)
	Bubbles = "rbxasset://sounds/action_swim.mp3", -- nibbles and bubbles
	Cast = "rbxasset://sounds/swordslash.wav", -- the rod whipping forward
	ReelClick = "rbxasset://sounds/clickfast.wav", -- the reel ratchet while you crank
	LineDrag = "rbxasset://sounds/action_swim.mp3", -- line pulled out when the fish runs (played low)
	Snap = "rbxasset://sounds/snap.wav", -- the line breaking
}

-- Plays a sound at a position or inside an instance and cleans it up.
function Sounds.play(name: string, at: Vector3 | Instance, volume: number?, speed: number?): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = Sounds.Ids[name] or name
	sound.Volume = volume or 0.5
	sound.PlaybackSpeed = speed or 1
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = 120
	local holder: Instance
	if typeof(at) == "Vector3" then
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = Vector3.one
		part.Position = at
		part.Parent = workspace
		holder = part
		Debris:AddItem(part, 6)
	else
		holder = at
	end
	sound.Parent = holder
	sound:Play()
	Debris:AddItem(sound, 6)
	return sound
end

return Sounds
