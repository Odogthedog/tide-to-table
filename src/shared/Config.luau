-- Game-wide tuning values. Balance the game by editing numbers here, not code.

local Config = {}

Config.DataStoreName = "TideToTable_PlayerData_v1"
Config.AutosaveInterval = 60 -- seconds
Config.StartingMoney = 0
Config.CoolerSlots = 10

-- Rods. Only the Bamboo Rod is sold in Phase 1; the rest arrive with the shop in Phase 4.
--   zoneSize        fraction of the reel track covered by the green catch zone
--   reelSpeed       how fast the catch meter fills while the fish is in the zone
--   luck            raises the odds of rarer fish
--   maxCastDistance studs, at full power
Config.Rods = {
	BambooRod = { name = "Bamboo Rod", price = 0, zoneSize = 0.28, reelSpeed = 1.0, luck = 1.0, maxCastDistance = 45 },
	FiberglassRod = { name = "Fiberglass Rod", price = 800, zoneSize = 0.32, reelSpeed = 1.15, luck = 1.2, maxCastDistance = 55 },
	CarbonRod = { name = "Carbon Rod", price = 4000, zoneSize = 0.36, reelSpeed = 1.3, luck = 1.45, maxCastDistance = 65 },
	DeepSeaRod = { name = "Deep-Sea Rod", price = 20000, zoneSize = 0.4, reelSpeed = 1.5, luck = 1.8, maxCastDistance = 80 },
}
Config.StartingRod = "BambooRod"

Config.Fishing = {
	MinCastDistance = 8,
	BiteDelayMin = 2.5, -- seconds after the bobber lands
	BiteDelayMax = 7,
	BiteWindow = 1.4, -- seconds the player has to hook after a bite
	MinReelTime = 1.5, -- a "caught" result faster than this is rejected
	MaxReelTime = 60,
	CastCooldown = 0.75,
}

Config.WaterLevel = 0 -- Y of the sea surface

return Config
