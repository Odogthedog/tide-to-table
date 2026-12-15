-- Every catchable species, where it lives, and how hard it fights.
--
-- Habitats (decided from where the bobber lands):
--   Pond    freshwater ponds inland
--   Flats   the shallow, sandy eastern lagoon and sandbars
--   Reef    rocky and sandy shallows everywhere else (docks, beaches, coves)
--   Deep    open water past the drop-off (try the north cliffs)
--
--   basePrice  dollars for an average-size fish
--   speed      how fast it darts in the reel minigame
--   erratic    how often and how unpredictably it changes direction

local FishData = {}

FishData.Rarities = {
	Common = { order = 1, chance = 58, color = Color3.fromRGB(215, 220, 225), difficulty = 1.0 },
	Uncommon = { order = 2, chance = 26, color = Color3.fromRGB(95, 210, 120), difficulty = 1.15 },
	Rare = { order = 3, chance = 11, color = Color3.fromRGB(80, 150, 255), difficulty = 1.3 },
	Epic = { order = 4, chance = 4, color = Color3.fromRGB(190, 100, 255), difficulty = 1.5 },
	Legendary = { order = 5, chance = 1, color = Color3.fromRGB(255, 195, 45), difficulty = 1.75 },
}

FishData.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }

FishData.Habitats = {
	Pond = { name = "Freshwater pond", color = Color3.fromRGB(120, 190, 120) },
	Flats = { name = "Lagoon flats", color = Color3.fromRGB(110, 220, 220) },
	Reef = { name = "Reef and coast", color = Color3.fromRGB(100, 170, 255) },
	Deep = { name = "Deep water", color = Color3.fromRGB(70, 110, 230) },
}

local function fish(id, name, habitat, rarity, price, minW, maxW, speed, erratic, color, description)
	return {
		id = id,
		name = name,
		habitat = habitat,
		rarity = rarity,
		basePrice = price,
		minWeight = minW,
		maxWeight = maxW,
		speed = speed,
		erratic = erratic,
		color = color,
		description = description,
	}
end

local rgb = Color3.fromRGB

FishData.Fish = {
	-- Pond
	fish("Bluegill", "Bluegill", "Pond", "Common", 5, 0.1, 0.5, 0.9, 0.35, rgb(90, 120, 150), "A scrappy little sunfish."),
	fish("Tilapia", "Tilapia", "Pond", "Common", 7, 0.3, 1.5, 1.0, 0.3, rgb(150, 160, 150), "Mild and flaky. Fries up well."),
	fish("Bass", "Largemouth Bass", "Pond", "Uncommon", 20, 0.8, 4.5, 1.4, 0.55, rgb(90, 120, 60), "Hits hard and jumps when hooked."),
	fish("Catfish", "Channel Catfish", "Pond", "Uncommon", 18, 1.0, 9.0, 1.1, 0.35, rgb(110, 105, 95), "A bottom-dweller with a heavy pull."),
	fish("Koi", "Koi", "Pond", "Rare", 70, 1.0, 6.0, 1.3, 0.7, rgb(240, 140, 60), "Bright orange and white. Beautiful."),
	fish("PeacockBass", "Peacock Bass", "Pond", "Epic", 160, 2.0, 7.0, 2.0, 0.85, rgb(200, 190, 60), "Explosive strikes and sudden runs."),
	fish("GoldenKoi", "Golden Koi", "Pond", "Legendary", 800, 3.0, 12.0, 2.3, 1.0, rgb(255, 200, 40), "Said to bring luck to whoever lands it."),

	-- Flats
	fish("Mullet", "Striped Mullet", "Flats", "Common", 6, 0.3, 1.5, 1.0, 0.4, rgb(150, 160, 170), "Schools across the sandy shallows."),
	fish("Sardine", "Sardine", "Flats", "Common", 5, 0.05, 0.25, 0.9, 0.35, rgb(170, 185, 200), "Small, silver and everywhere."),
	fish("Bonefish", "Bonefish", "Flats", "Uncommon", 30, 1.0, 5.0, 1.8, 0.6, rgb(200, 205, 210), "The grey ghost of the flats. Very fast."),
	fish("Permit", "Permit", "Flats", "Rare", 75, 3.0, 14.0, 1.9, 0.75, rgb(180, 185, 175), "Wary and strong. A prized catch."),
	fish("Stingray", "Southern Stingray", "Flats", "Rare", 60, 5.0, 40.0, 1.3, 0.5, rgb(120, 105, 85), "Glides along the sand. Heavy and stubborn."),
	fish("Tarpon", "Tarpon", "Flats", "Epic", 220, 20.0, 90.0, 2.2, 0.95, rgb(200, 210, 220), "The silver king. Leaps clear of the water."),
	fish("GiantTrevally", "Giant Trevally", "Flats", "Legendary", 950, 20.0, 60.0, 2.7, 1.0, rgb(140, 150, 160), "A brutal hunter that charges into the shallows."),

	-- Reef
	fish("Mackerel", "Spanish Mackerel", "Reef", "Common", 9, 0.5, 2.5, 1.1, 0.4, rgb(150, 170, 190), "Spotted and quick. A grill favourite."),
	fish("SergeantMajor", "Sergeant Major", "Reef", "Common", 6, 0.1, 0.4, 1.0, 0.5, rgb(220, 220, 90), "Striped like a uniform. Darts around the rocks."),
	fish("RedSnapper", "Red Snapper", "Reef", "Uncommon", 26, 1.0, 8.0, 1.4, 0.5, rgb(220, 90, 80), "Bright red and sweet. Perfect whole-grilled."),
	fish("Hogfish", "Hogfish", "Reef", "Uncommon", 32, 1.0, 6.0, 1.3, 0.55, rgb(230, 170, 150), "Snout like a pig. Tastes amazing."),
	fish("Pufferfish", "Pufferfish", "Reef", "Rare", 55, 0.5, 2.5, 1.5, 1.0, rgb(200, 190, 120), "Puffs up when hooked. Darts unpredictably."),
	fish("Lionfish", "Lionfish", "Reef", "Rare", 65, 0.3, 1.5, 1.4, 0.9, rgb(200, 90, 70), "Venomous spines. Handle with care."),
	fish("Grouper", "Black Grouper", "Reef", "Epic", 200, 10.0, 50.0, 1.8, 0.7, rgb(80, 85, 80), "Dives for the rocks the moment it's hooked."),
	fish("GoliathGrouper", "Goliath Grouper", "Reef", "Legendary", 1100, 100.0, 300.0, 2.2, 0.9, rgb(120, 110, 80), "A reef giant as heavy as a fridge."),

	-- Deep
	fish("Skipjack", "Skipjack Tuna", "Deep", "Common", 12, 2.0, 8.0, 1.4, 0.4, rgb(70, 90, 130), "Small tuna that travel in big schools."),
	fish("Barracuda", "Great Barracuda", "Deep", "Uncommon", 35, 4.0, 20.0, 1.9, 0.6, rgb(160, 170, 175), "Toothy and lightning fast."),
	fish("YellowfinTuna", "Yellowfin Tuna", "Deep", "Rare", 95, 15.0, 90.0, 2.0, 0.55, rgb(60, 80, 140), "Powerful and fast. Prized for sashimi."),
	fish("MahiMahi", "Mahi-Mahi", "Deep", "Rare", 90, 5.0, 25.0, 2.1, 0.8, rgb(80, 180, 90), "Flashes green and gold as it fights."),
	fish("Wahoo", "Wahoo", "Deep", "Epic", 240, 15.0, 50.0, 2.5, 0.75, rgb(60, 110, 160), "One of the fastest fish in the sea."),
	fish("Swordfish", "Swordfish", "Deep", "Epic", 300, 40.0, 200.0, 2.4, 0.85, rgb(90, 80, 110), "Fights for hours in real life. Hold on."),
	fish("BlueMarlin", "Blue Marlin", "Deep", "Legendary", 1500, 150.0, 450.0, 2.9, 1.0, rgb(40, 70, 160), "The ultimate trophy of the open ocean."),
}

FishData.ById = {}
FishData.ByHabitat = {}
for _, f in FishData.Fish do
	FishData.ById[f.id] = f
	FishData.ByHabitat[f.habitat] = FishData.ByHabitat[f.habitat] or {}
	local byRarity = FishData.ByHabitat[f.habitat]
	byRarity[f.rarity] = byRarity[f.rarity] or {}
	table.insert(byRarity[f.rarity], f)
end

-- Picks a fish for a habitat. Luck multiplies the odds of each rarity above Common.
function FishData.roll(habitat: string, luck: number, rng: Random)
	local pools = FishData.ByHabitat[habitat] or FishData.ByHabitat.Reef
	local total = 0
	local weights = {}
	for _, rarityName in FishData.RarityOrder do
		local pool = pools[rarityName]
		if pool and #pool > 0 then
			local rarity = FishData.Rarities[rarityName]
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

	local pool = pools[chosen]
	return pool[rng:NextInteger(1, #pool)]
end

-- Rolls a weight (big fish are rarer), its market value, and how big it is
-- for its species (0 = smallest, 1 = biggest), which makes it fight harder.
function FishData.rollSize(f, rng: Random): (number, number, number)
	local t = rng:NextNumber() ^ 2
	local weight = f.minWeight + (f.maxWeight - f.minWeight) * t
	weight = math.floor(weight * 100 + 0.5) / 100
	local value = math.max(1, math.floor(f.basePrice * (0.7 + 0.8 * t) + 0.5))
	return weight, value, t
end

-- Minigame difficulty for one hooked fish.
function FishData.fight(f, sizeT: number)
	local rarity = FishData.Rarities[f.rarity]
	local k = rarity.difficulty * (1 + 0.35 * sizeT)
	return {
		speed = math.min(4, f.speed * k),
		erratic = math.min(1.4, f.erratic * (0.85 + 0.3 * sizeT) * rarity.difficulty),
		drain = 0.16 + 0.05 * (rarity.order - 1) + 0.06 * sizeT, -- how fast the meter empties
	}
end

return FishData
