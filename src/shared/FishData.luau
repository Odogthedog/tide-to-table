-- Every catchable species and the rarity table.
--   basePrice  dollars for an average-weight fish at the market
--   speed      how fast the fish darts in the reel minigame (difficulty)
--   erratic    how often and how unpredictably it changes direction

local FishData = {}

FishData.Rarities = {
	Common = { order = 1, chance = 60, color = Color3.fromRGB(215, 220, 225) },
	Uncommon = { order = 2, chance = 25, color = Color3.fromRGB(95, 210, 120) },
	Rare = { order = 3, chance = 10, color = Color3.fromRGB(80, 150, 255) },
	Epic = { order = 4, chance = 4, color = Color3.fromRGB(190, 100, 255) },
	Legendary = { order = 5, chance = 1, color = Color3.fromRGB(255, 195, 45) },
}

FishData.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }

FishData.Fish = {
	{
		id = "Sardine",
		name = "Sardine",
		rarity = "Common",
		basePrice = 6,
		minWeight = 0.1,
		maxWeight = 0.3,
		speed = 0.8,
		erratic = 0.25,
		description = "Small, silver and everywhere. Great for fish tacos.",
	},
	{
		id = "Mackerel",
		name = "Mackerel",
		rarity = "Common",
		basePrice = 10,
		minWeight = 0.4,
		maxWeight = 1.2,
		speed = 1.0,
		erratic = 0.3,
		description = "Striped and oily. A grill favourite.",
	},
	{
		id = "SeaBass",
		name = "Sea Bass",
		rarity = "Uncommon",
		basePrice = 22,
		minWeight = 1.0,
		maxWeight = 4.0,
		speed = 1.3,
		erratic = 0.4,
		description = "Flaky white fish that customers love.",
	},
	{
		id = "RedSnapper",
		name = "Red Snapper",
		rarity = "Uncommon",
		basePrice = 28,
		minWeight = 1.5,
		maxWeight = 5.0,
		speed = 1.4,
		erratic = 0.5,
		description = "Bright red and sweet. Perfect whole-grilled.",
	},
	{
		id = "Pufferfish",
		name = "Pufferfish",
		rarity = "Rare",
		basePrice = 60,
		minWeight = 0.5,
		maxWeight = 2.0,
		speed = 1.6,
		erratic = 0.9,
		description = "Puffs up when hooked. Darts unpredictably.",
	},
	{
		id = "YellowfinTuna",
		name = "Yellowfin Tuna",
		rarity = "Rare",
		basePrice = 85,
		minWeight = 8,
		maxWeight = 40,
		speed = 1.9,
		erratic = 0.5,
		description = "Powerful and fast. Prized for sashimi.",
	},
	{
		id = "MahiMahi",
		name = "Mahi-Mahi",
		rarity = "Epic",
		basePrice = 180,
		minWeight = 5,
		maxWeight = 20,
		speed = 2.3,
		erratic = 0.7,
		description = "Flashes green and gold as it fights.",
	},
	{
		id = "GoldenMarlin",
		name = "Golden Marlin",
		rarity = "Legendary",
		basePrice = 900,
		minWeight = 80,
		maxWeight = 250,
		speed = 2.8,
		erratic = 0.9,
		description = "A shimmering legend of the open sea.",
	},
}

FishData.ById = {}
FishData.ByRarity = {}
for _, fish in FishData.Fish do
	FishData.ById[fish.id] = fish
	FishData.ByRarity[fish.rarity] = FishData.ByRarity[fish.rarity] or {}
	table.insert(FishData.ByRarity[fish.rarity], fish)
end

-- Picks a fish. Luck multiplies the chance of each rarity above Common.
function FishData.roll(luck: number, rng: Random)
	local total = 0
	local weights = {}
	for _, rarityName in FishData.RarityOrder do
		local rarity = FishData.Rarities[rarityName]
		local pool = FishData.ByRarity[rarityName]
		if pool and #pool > 0 then
			local w = rarity.chance * (luck ^ (rarity.order - 1))
			weights[rarityName] = w
			total += w
		end
	end

	local pick = rng:NextNumber() * total
	local chosen = "Common"
	for _, rarityName in FishData.RarityOrder do
		local w = weights[rarityName]
		if w then
			if pick <= w then
				chosen = rarityName
				break
			end
			pick -= w
		end
	end

	local pool = FishData.ByRarity[chosen]
	return pool[rng:NextInteger(1, #pool)]
end

-- Rolls a weight (bigger fish are rarer) and the market value for it.
function FishData.rollSize(fish, rng: Random): (number, number)
	local t = rng:NextNumber() ^ 1.8
	local weight = fish.minWeight + (fish.maxWeight - fish.minWeight) * t
	weight = math.floor(weight * 100 + 0.5) / 100
	local value = math.max(1, math.floor(fish.basePrice * (0.75 + 0.6 * t) + 0.5))
	return weight, value
end

return FishData
