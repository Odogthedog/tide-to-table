-- Server entry point: builds the world, then starts every service.

local WorldBuilder = require(script.World.WorldBuilder)
local DataService = require(script.Services.DataService)
local FishingService = require(script.Services.FishingService)
local ShopService = require(script.Services.ShopService)

local world = WorldBuilder.Build()

DataService.Start()
FishingService.Start()
ShopService.Start(world)

print("[Tide to Table] Server ready")
