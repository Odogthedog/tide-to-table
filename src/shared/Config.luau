-- Game-wide tuning values. Balance the game by editing numbers here, not code.

local Config = {}

Config.DataStoreName = "TideToTable_PlayerData_v1"
Config.AutosaveInterval = 60 -- seconds
Config.StartingMoney = 0
Config.CoolerSlots = 10

-- Rods, from the starter to the best. Bought at the Tackle Shop on the dock.
--   power           1-10. Fish stronger than this are much harder to land
--   zoneSize        fraction of the reel track covered by the catch zone
--   reelSpeed       how fast the catch meter fills while the fish is in the zone
--   control         how quickly the zone responds to you (higher = easier)
--   luck            raises the odds of rarer fish
--   maxCastDistance studs, at full power
Config.Rods = {
	BambooRod = { order = 1, name = "Bamboo Rod", price = 0, power = 3, zoneSize = 0.21, reelSpeed = 1.0, control = 1.0, luck = 1.0, maxCastDistance = 42, color = Color3.fromRGB(214, 190, 120), blurb = "Hand-cut bamboo. It gets the job done." },
	FiberglassRod = { order = 2, name = "Fiberglass Rod", price = 800, power = 4.5, zoneSize = 0.23, reelSpeed = 1.15, control = 1.1, luck = 1.15, maxCastDistance = 52, color = Color3.fromRGB(240, 240, 235), blurb = "Light and forgiving. Casts further." },
	CarbonRod = { order = 3, name = "Carbon Rod", price = 4000, power = 6, zoneSize = 0.25, reelSpeed = 1.3, control = 1.2, luck = 1.3, maxCastDistance = 64, color = Color3.fromRGB(40, 42, 48), blurb = "Stiff and sensitive. Feel every bite." },
	DeepSeaRod = { order = 4, name = "Deep-Sea Rod", price = 20000, power = 8, zoneSize = 0.28, reelSpeed = 1.5, control = 1.3, luck = 1.5, maxCastDistance = 78, color = Color3.fromRGB(30, 80, 150), blurb = "Built for tuna and marlin past the drop-off." },
	LegendRod = { order = 5, name = "Tidecaller", price = 75000, power = 10, zoneSize = 0.32, reelSpeed = 1.75, control = 1.45, luck = 1.8, maxCastDistance = 92, color = Color3.fromRGB(230, 180, 50), blurb = "Gold-wrapped. Legends seem drawn to it." },
}
Config.StartingRod = "BambooRod"

Config.Fishing = {
	MinCastDistance = 8,
	BiteDelayMin = 2.5, -- seconds after the bobber lands
	BiteDelayMax = 7,
	BiteWindow = 1.8, -- seconds the player has to hook after the bobber goes under
	MinReelTime = 2.5, -- a "caught" result faster than this is rejected
	MaxReelTime = 60,
	CastCooldown = 0.75,
}

Config.WaterLevel = 0 -- Y of the sea surface

-- One in-game day = a Catch phase (daylight, fishing) then a Cook phase (night, restaurant).
Config.Day = {
	CatchSeconds = 600, -- 6:00 AM to 6:00 PM
	CookSeconds = 360, -- 6:00 PM to 1:00 AM
	SummarySeconds = 10, -- end-of-day card before the next morning
	CatchStartClock = 6,
	CatchEndClock = 18,
	CookEndClock = 25, -- 1:00 AM the next day
}

Config.TravelCooldown = 5

-- The restaurant: three building tiers and the colours players can pick.
Config.Restaurant = {
	Tiers = {
		{ id = 1, name = "The Salty Shack", short = "Shack", price = 0, blurb = "A hand-built beach shack with a serving window." },
		{ id = 2, name = "Salty's Beach Grill", short = "Beach Grill", price = 15000, blurb = "A real building with a deck, bar and full kitchen." },
		{ id = 3, name = "Salty's Seafood House", short = "Seafood House", price = 120000, blurb = "Glass-front dining room and a pier over the water." },
	},
	Palettes = {
		Walls = {
			{ id = "Driftwood", name = "Driftwood", color = Color3.fromRGB(196, 178, 150) },
			{ id = "Seafoam", name = "Seafoam", color = Color3.fromRGB(150, 205, 190) },
			{ id = "Sky", name = "Sky", color = Color3.fromRGB(150, 195, 230) },
			{ id = "Coral", name = "Coral", color = Color3.fromRGB(235, 150, 130) },
			{ id = "Butter", name = "Butter", color = Color3.fromRGB(240, 220, 150) },
			{ id = "Chalk", name = "Chalk", color = Color3.fromRGB(240, 238, 230) },
			{ id = "Charcoal", name = "Charcoal", color = Color3.fromRGB(70, 74, 80) },
		},
		Trim = {
			{ id = "White", name = "White", color = Color3.fromRGB(245, 245, 240) },
			{ id = "Natural", name = "Natural Wood", color = Color3.fromRGB(160, 115, 75) },
			{ id = "Navy", name = "Navy", color = Color3.fromRGB(40, 60, 95) },
			{ id = "Black", name = "Black", color = Color3.fromRGB(35, 35, 38) },
			{ id = "Teal", name = "Teal", color = Color3.fromRGB(30, 120, 125) },
		},
		Roof = {
			{ id = "RustTin", name = "Rusty Tin", color = Color3.fromRGB(150, 95, 70) },
			{ id = "SilverTin", name = "Silver Tin", color = Color3.fromRGB(170, 175, 180) },
			{ id = "Teal", name = "Teal", color = Color3.fromRGB(45, 125, 130) },
			{ id = "Slate", name = "Slate", color = Color3.fromRGB(75, 80, 90) },
			{ id = "Terracotta", name = "Terracotta", color = Color3.fromRGB(185, 100, 70) },
		},
		Accent = {
			{ id = "Coral", name = "Coral", color = Color3.fromRGB(240, 100, 85) },
			{ id = "Sunshine", name = "Sunshine", color = Color3.fromRGB(250, 200, 60) },
			{ id = "Lagoon", name = "Lagoon", color = Color3.fromRGB(40, 170, 190) },
			{ id = "Palm", name = "Palm", color = Color3.fromRGB(90, 170, 90) },
			{ id = "Hibiscus", name = "Hibiscus", color = Color3.fromRGB(230, 90, 150) },
		},
	},
	DefaultColors = { Walls = "Driftwood", Trim = "White", Roof = "RustTin", Accent = "Coral" },
}

function Config.paletteColor(category: string, id: string): Color3
	local palette = Config.Restaurant.Palettes[category]
	for _, option in palette do
		if option.id == id then
			return option.color
		end
	end
	return palette[1].color
end

return Config
