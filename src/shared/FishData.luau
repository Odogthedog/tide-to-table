-- Every catchable species: where and when it bites, how hard it fights,
-- and what it is worth.
--
-- Habitats (decided from where the bobber lands):
--   Pond    freshwater ponds inland
--   Flats   the shallow, sandy eastern lagoon and sandbars
--   Reef    rocky and coral shallows everywhere else (beaches, coves)
--   Deep    open water past the drop-off, the north cliffs, and the blue
--           hole at the end of the dock
--
-- Times of day (the `times` letters):
--   D dawn 5-9 AM   M midday 9 AM-4 PM   K dusk 4-7:30 PM   N night
--
--   power   1-10, how strong the fish is. A rod weaker than the fish makes
--           the fight much harder (see FishData.fight and each rod's power).
--   speed   how fast it darts around the reel bar
--   erratic how often and how unpredictably it changes direction
--   price   dollars for an average-size fish

local FishData = {}

FishData.Rarities = {
	Common = { order = 1, chance = 58, color = Color3.fromRGB(215, 220, 225) },
	Uncommon = { order = 2, chance = 26, color = Color3.fromRGB(95, 210, 120) },
	Rare = { order = 3, chance = 11, color = Color3.fromRGB(80, 150, 255) },
	Epic = { order = 4, chance = 4, color = Color3.fromRGB(190, 100, 255) },
	Legendary = { order = 5, chance = 1, color = Color3.fromRGB(255, 195, 45) },
}

FishData.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }

FishData.Habitats = {
	Pond = { name = "Freshwater pond", short = "Pond", color = Color3.fromRGB(120, 190, 120) },
	Flats = { name = "Lagoon flats", short = "Flats", color = Color3.fromRGB(110, 220, 220) },
	Reef = { name = "Reef and coast", short = "Reef", color = Color3.fromRGB(100, 170, 255) },
	Deep = { name = "Deep water", short = "Deep", color = Color3.fromRGB(70, 110, 230) },
}
FishData.HabitatOrder = { "Pond", "Flats", "Reef", "Deep" }

FishData.Times = {
	D = "Dawn",
	M = "Midday",
	K = "Dusk",
	N = "Night",
}

-- Which time letter a clock time (0-24) falls in.
function FishData.period(clock: number): string
	clock = clock % 24
	if clock >= 5 and clock < 9 then
		return "D"
	elseif clock >= 9 and clock < 16 then
		return "M"
	elseif clock >= 16 and clock < 19.5 then
		return "K"
	end
	return "N"
end

-- "Dawn, Dusk" style text for a fish's times.
function FishData.timesText(times: string): string
	if #times >= 4 then
		return "Any time"
	end
	local out = {}
	for _, letter in { "D", "M", "K", "N" } do
		if string.find(times, letter, 1, true) then
			table.insert(out, FishData.Times[letter])
		end
	end
	return table.concat(out, ", ")
end

local rgb = Color3.fromRGB
local ALL = "DMKN"

local function fish(id, name, habitats, rarity, price, minW, maxW, power, speed, erratic, times, color, description)
	local list = string.split(habitats, ",")
	return {
		id = id,
		name = name,
		habitats = list,
		habitat = list[1],
		rarity = rarity,
		basePrice = price,
		minWeight = minW,
		maxWeight = maxW,
		power = power,
		speed = speed,
		erratic = erratic,
		times = times,
		color = color,
		description = description,
	}
end

-- id, name, habitats, rarity, price, min kg, max kg, power, speed, erratic, times, colour, note
FishData.Fish = {
	-- Pond ---------------------------------------------------------------
	fish("Bluegill", "Bluegill", "Pond", "Common", 5, 0.1, 0.5, 1, 0.8, 0.35, ALL, rgb(90, 120, 150), "A scrappy little sunfish. Bites all day."),
	fish("Tilapia", "Tilapia", "Pond", "Common", 7, 0.3, 1.5, 1.5, 0.9, 0.3, "DMK", rgb(150, 160, 150), "Mild and flaky. Feeds in the warm daylight."),
	fish("Crappie", "Black Crappie", "Pond", "Common", 8, 0.2, 1.2, 1.5, 0.9, 0.4, "DKN", rgb(120, 125, 110), "Schools near the reeds at dawn and dusk."),
	fish("Perch", "Yellow Perch", "Pond", "Uncommon", 14, 0.2, 1.4, 2, 1.1, 0.45, "DM", rgb(200, 180, 80), "Striped and hungry in the morning."),
	fish("Bass", "Largemouth Bass", "Pond", "Uncommon", 22, 0.8, 4.5, 3, 1.4, 0.55, "DK", rgb(90, 120, 60), "Ambushes at first and last light. Jumps when hooked."),
	fish("Catfish", "Channel Catfish", "Pond", "Uncommon", 18, 1, 9, 3.5, 1, 0.3, "KN", rgb(110, 105, 95), "A night feeder with a heavy, steady pull."),
	fish("Carp", "Common Carp", "Pond", "Uncommon", 16, 2, 14, 3.5, 0.9, 0.25, "DMK", rgb(170, 140, 80), "Slow but strong. Hard to turn once it runs."),
	fish("Snakehead", "Northern Snakehead", "Pond", "Rare", 55, 1, 7, 4.5, 1.6, 0.8, "MK", rgb(100, 90, 60), "An aggressive invader. Thrashes wildly."),
	fish("Koi", "Koi", "Pond", "Rare", 70, 1, 6, 3, 1.2, 0.6, "M", rgb(240, 140, 60), "Bright orange and white. Basks at midday."),
	fish("PeacockBass", "Peacock Bass", "Pond", "Epic", 170, 2, 7, 5, 2, 0.85, "M", rgb(200, 190, 60), "Explosive strikes in the midday heat."),
	fish("Gar", "Alligator Gar", "Pond", "Epic", 260, 10, 60, 6.5, 1.8, 0.6, "KN", rgb(110, 115, 80), "Prehistoric jaws. Hunts after dark."),
	fish("GoldenKoi", "Golden Koi", "Pond", "Legendary", 900, 3, 12, 6, 2.3, 1, "D", rgb(255, 200, 40), "Seen only at sunrise. Said to bring luck."),

	-- Flats --------------------------------------------------------------
	fish("Sardine", "Sardine", "Flats", "Common", 5, 0.05, 0.25, 1, 0.9, 0.35, ALL, rgb(170, 185, 200), "Small, silver and everywhere."),
	fish("Mullet", "Striped Mullet", "Flats", "Common", 6, 0.3, 1.5, 1.5, 1, 0.45, "DMK", rgb(150, 160, 170), "Schools across the sandy shallows, jumping as it goes."),
	fish("Pompano", "Florida Pompano", "Flats", "Uncommon", 26, 0.5, 3, 2.5, 1.4, 0.5, "DM", rgb(210, 200, 150), "Rides the surf line in the morning. Prized eating."),
	fish("Ladyfish", "Ladyfish", "Flats", "Uncommon", 12, 0.5, 2.5, 3, 1.7, 0.9, "DMK", rgb(200, 210, 215), "The poor man's tarpon. All jumps and runs."),
	fish("Redfish", "Redfish", "Flats", "Uncommon", 30, 1.5, 12, 3.5, 1.2, 0.4, "DK", rgb(190, 120, 70), "Tails in the shallows at dawn and dusk."),
	fish("Bonefish", "Bonefish", "Flats", "Rare", 60, 1, 5, 4.5, 2.2, 0.6, "DM", rgb(200, 205, 210), "The grey ghost of the flats. Blistering first run."),
	fish("Snook", "Common Snook", "Flats,Reef", "Rare", 65, 2, 15, 4.5, 1.7, 0.65, "DKN", rgb(190, 190, 160), "Hides by the dock posts at night."),
	fish("Stingray", "Southern Stingray", "Flats", "Rare", 50, 5, 40, 5, 1, 0.35, ALL, rgb(120, 105, 85), "Glides along the sand. Heavy and stubborn."),
	fish("Permit", "Permit", "Flats", "Epic", 180, 3, 14, 6, 1.9, 0.7, "M", rgb(180, 185, 175), "Wary and strong. The hardest fish on the flats to fool."),
	fish("LemonShark", "Lemon Shark", "Flats", "Epic", 220, 20, 90, 7, 1.6, 0.5, "KN", rgb(200, 180, 110), "Cruises the lagoon after sunset."),
	fish("Tarpon", "Tarpon", "Flats,Deep", "Epic", 260, 20, 90, 7.5, 2.2, 0.95, "DK", rgb(200, 210, 220), "The silver king. Leaps clear of the water."),
	fish("GiantTrevally", "Giant Trevally", "Flats,Reef", "Legendary", 1000, 20, 60, 8.5, 2.7, 1, "DK", rgb(140, 150, 160), "A brutal hunter that charges into the shallows."),

	-- Reef ---------------------------------------------------------------
	fish("SergeantMajor", "Sergeant Major", "Reef", "Common", 6, 0.1, 0.4, 1, 1, 0.5, "DMK", rgb(220, 220, 90), "Striped like a uniform. Darts around the coral."),
	fish("BlueTang", "Blue Tang", "Reef", "Common", 9, 0.1, 0.6, 1.5, 1.1, 0.55, "M", rgb(60, 120, 220), "Grazes the reef in bright daylight."),
	fish("Yellowtail", "Yellowtail Snapper", "Reef", "Common", 10, 0.3, 2, 2, 1.2, 0.45, ALL, rgb(220, 190, 120), "Always around, always hungry."),
	fish("Mackerel", "Spanish Mackerel", "Reef,Deep", "Common", 11, 0.5, 2.5, 2.5, 1.5, 0.4, "DM", rgb(150, 170, 190), "Spotted and quick. Shows up in the morning."),
	fish("RedSnapper", "Red Snapper", "Reef", "Uncommon", 28, 1, 8, 3, 1.3, 0.45, "DKN", rgb(220, 90, 80), "Bright red and sweet. Perfect whole-grilled."),
	fish("Hogfish", "Hogfish", "Reef", "Uncommon", 32, 1, 6, 3, 1.2, 0.5, "M", rgb(230, 170, 150), "Snout like a pig. Tastes amazing."),
	fish("Triggerfish", "Queen Triggerfish", "Reef", "Uncommon", 24, 0.5, 4, 3.5, 1.4, 0.7, "M", rgb(120, 160, 140), "Tough jaws and a habit of stealing bait."),
	fish("Parrotfish", "Stoplight Parrotfish", "Reef", "Uncommon", 20, 1, 4, 3, 1.2, 0.5, "M", rgb(90, 190, 140), "Crunches coral all day. Sleeps in a bubble at night."),
	fish("Squirrelfish", "Squirrelfish", "Reef", "Common", 7, 0.1, 0.6, 1.5, 1.2, 0.6, "KN", rgb(220, 80, 70), "Big-eyed and red. Leaves its crevice after sunset."),
	fish("Pufferfish", "Pufferfish", "Reef", "Rare", 55, 0.5, 2.5, 3, 1.4, 1, "DMK", rgb(200, 190, 120), "Puffs up when hooked. Darts unpredictably."),
	fish("Lionfish", "Lionfish", "Reef", "Rare", 65, 0.3, 1.5, 3, 1.3, 0.9, "KN", rgb(200, 90, 70), "Venomous spines. Hunts at dusk."),
	fish("Moray", "Green Moray", "Reef", "Rare", 70, 3, 25, 5, 1.4, 0.8, "N", rgb(80, 120, 60), "Comes out of its hole at night. Pulls back hard."),
	fish("Cubera", "Cubera Snapper", "Reef,Deep", "Epic", 240, 10, 55, 6.5, 1.8, 0.6, "KN", rgb(160, 80, 70), "The biggest snapper. Feeds after dark."),
	fish("Grouper", "Black Grouper", "Reef", "Epic", 200, 10, 50, 6, 1.7, 0.6, "DK", rgb(80, 85, 80), "Dives for the rocks the moment it's hooked."),
	fish("EagleRay", "Spotted Eagle Ray", "Reef,Flats", "Epic", 210, 15, 120, 6.5, 1.5, 0.5, "M", rgb(60, 70, 90), "Flies over the sand in daylight."),
	fish("GoliathGrouper", "Goliath Grouper", "Reef,Deep", "Legendary", 1200, 100, 300, 9, 2, 0.8, "DKN", rgb(120, 110, 80), "A reef giant as heavy as a fridge."),

	-- Deep ---------------------------------------------------------------
	fish("Skipjack", "Skipjack Tuna", "Deep", "Common", 14, 2, 8, 3, 1.5, 0.4, ALL, rgb(70, 90, 130), "Small tuna that travel in big schools."),
	fish("LittleTunny", "Little Tunny", "Deep", "Common", 12, 2, 7, 3, 1.6, 0.45, "DM", rgb(80, 100, 120), "Bonito-style speedster. Fun on light tackle."),
	fish("Blackfin", "Blackfin Tuna", "Deep", "Uncommon", 40, 4, 20, 4.5, 1.8, 0.5, "DK", rgb(40, 50, 80), "Small for a tuna, but it fights like a big one."),
	fish("Barracuda", "Great Barracuda", "Deep,Reef", "Uncommon", 35, 4, 20, 5, 2, 0.6, "MK", rgb(160, 170, 175), "Toothy and lightning fast."),
	fish("KingMackerel", "King Mackerel", "Deep", "Uncommon", 38, 5, 30, 5, 2.1, 0.55, "DK", rgb(130, 140, 150), "Smokes line off the reel on its first run."),
	fish("Amberjack", "Greater Amberjack", "Deep", "Rare", 90, 10, 60, 6.5, 1.8, 0.5, "DMK", rgb(170, 150, 100), "The reef donkey. Pulls down, and down, and down."),
	fish("MahiMahi", "Mahi-Mahi", "Deep", "Rare", 95, 5, 25, 6, 2.2, 0.8, "M", rgb(80, 180, 90), "Flashes green and gold under the midday sun."),
	fish("YellowfinTuna", "Yellowfin Tuna", "Deep", "Rare", 140, 15, 90, 7.5, 2.1, 0.55, "DK", rgb(60, 80, 140), "Powerful and fast. Bring a strong rod."),
	fish("Bigeye", "Bigeye Tuna", "Deep", "Rare", 150, 20, 110, 7.5, 2, 0.5, "KN", rgb(45, 60, 110), "Big eyes for hunting in the dark. Bites at dusk and night."),
	fish("Wahoo", "Wahoo", "Deep", "Epic", 260, 15, 50, 7.5, 2.6, 0.75, "D", rgb(60, 110, 160), "One of the fastest fish in the sea. Early riser."),
	fish("Sailfish", "Sailfish", "Deep", "Epic", 320, 25, 70, 8, 2.6, 0.9, "M", rgb(50, 80, 150), "Raises its sail and tail-walks across the surface."),
	fish("Swordfish", "Swordfish", "Deep", "Epic", 380, 40, 200, 8.5, 2.3, 0.8, "N", rgb(90, 80, 110), "Rises from the depths at night. Fights for hours."),
	fish("Mako", "Shortfin Mako", "Deep", "Legendary", 1300, 60, 300, 9.5, 2.9, 1, "DMK", rgb(70, 90, 140), "The fastest shark. Leaps clean out of the water."),
	fish("BluefinTuna", "Bluefin Tuna", "Deep", "Legendary", 1600, 100, 450, 10, 2.6, 0.6, "D", rgb(30, 50, 100), "A torpedo of pure muscle. Nearly impossible on a light rod."),
	fish("BlueMarlin", "Blue Marlin", "Deep", "Legendary", 1800, 150, 450, 10, 2.9, 1, "M", rgb(40, 70, 160), "The ultimate trophy of the open ocean."),
}

FishData.ById = {}
for _, f in FishData.Fish do
	FishData.ById[f.id] = f
end

-- Picks a fish for a habitat and time of day. Luck multiplies the odds of
-- each rarity above Common. Rarities with nothing biting right now are skipped.
function FishData.roll(habitat: string, luck: number, rng: Random, clock: number?)
	local period = FishData.period(clock or 12)
	local pools = {}
	for _, f in FishData.Fish do
		if table.find(f.habitats, habitat) and string.find(f.times, period, 1, true) then
			pools[f.rarity] = pools[f.rarity] or {}
			table.insert(pools[f.rarity], f)
		end
	end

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
	if total <= 0 then
		return FishData.ById.Sardine
	end

	local pick = rng:NextNumber() * total
	local chosen = nil
	for _, rarityName in FishData.RarityOrder do
		local w = weights[rarityName]
		if w then
			chosen = rarityName
			if pick <= w then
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

-- How hard one hooked fish is to land with a rod of `rodPower`.
-- A fish stronger than the rod moves faster, empties the meter quicker and
-- squeezes the catch zone: a big tuna on the bamboo rod is close to hopeless.
function FishData.fight(f, sizeT: number, rodPower: number)
	local strength = f.power * (0.8 + 0.4 * sizeT)
	local over = math.max(0, strength - rodPower)
	return {
		strength = strength,
		over = over,
		speed = math.min(4.5, f.speed * (0.9 + 0.25 * sizeT) * (1 + 0.07 * over)),
		erratic = math.min(1.4, f.erratic * (0.9 + 0.2 * sizeT)),
		drain = 0.08 + 0.022 * f.power + 0.04 * sizeT + 0.09 * over, -- how fast the meter empties
		gain = 1 / (0.75 + 0.06 * f.power + 0.25 * sizeT), -- big, strong fish take longer to bring in
		zoneScale = 1 - math.min(0.4, 0.045 * over),
	}
end

-- A 1-5 star difficulty for the field guide and catch feed.
function FishData.stars(f): number
	return math.clamp(math.floor(f.power / 2 + 0.5), 1, 5)
end

return FishData
