-- Catch an Egg! settings
local Config = {}

Config.GameName = "Catch an Egg!"

-- Sounds, set by CI when uploaded
Config.Sounds = {
	SfxId = 125601847892321,
	MusicId = 96309394700968,
	PartyId = 92347893482166,
	BeachId = 107057272659490,
	SnowId = 100424874823955,
	CandyId = 137836607803444,
}

Config.Sfx = {
	Pop = { 0.0, 0.09 },
	Drop = { 0.34, 0.12 },
	Tok = { 0.71, 0.05 },
	Land = { 1.01, 0.12 },
	Tink = { 1.38, 0.25 },
	Crack = { 1.88, 0.18 },
	Coin = { 2.31, 0.47 },
	Shower = { 3.03, 1.033 },
	Nope = { 4.313, 0.32 },
	Full = { 4.883, 0.3 },
	Poof = { 5.433, 0.3 },
	Boing = { 5.983, 0.45 },
	Whoosh = { 6.683, 1.1 },
	Whistle = { 8.033, 3.0 },
	Boom = { 11.283, 0.9 },
	Hop = { 12.433, 0.08 },
	Squeak = { 12.763, 0.12 },
	Heart = { 13.133, 0.1 },
	Click = { 13.483, 0.05 },
	Rain = { 13.783, 2.5 },
	Gate = { 16.533, 2.072 },
	Buy = { 18.855, 1.24 },
	Hatch1 = { 20.345, 0.912 },
	Hatch1b = { 21.507, 0.675 },
	Hatch1c = { 22.433, 0.845 },
	Hatch2 = { 23.528, 1.209 },
	Hatch3 = { 24.987, 2.655 },
	Hatch4 = { 27.892, 3.426 },
	Hatch5 = { 31.568, 4.098 },
	BigEgg = { 35.916, 3.518 },
	Party = { 39.684, 3.088 },
	Sun = { 43.022, 2.294 },
	Snow = { 45.566, 2.016 },
	Mushroom = { 47.831, 1.465 },
	Rainbow = { 49.546, 2.381 },
	Gift = { 52.176, 1.184 },
	Sparkle = { 53.611, 1.904 },
	Star = { 55.765, 4.391 },
	V_Chick = { 60.406, 0.22 },
	V_Bunny = { 60.876, 0.32 },
	V_Piglet = { 61.446, 0.36 },
	V_Lamb = { 62.056, 0.6 },
	V_Crab = { 62.906, 0.31 },
	V_Turtle = { 63.466, 0.42 },
	V_Seal = { 64.136, 0.33 },
	V_Flamingo = { 64.716, 0.44 },
	V_Penguin = { 65.406, 0.25 },
	V_PolarCub = { 65.906, 0.45 },
	V_Fox = { 66.606, 0.32 },
	V_Owl = { 67.176, 0.52 },
	V_Parrot = { 67.946, 0.5 },
	V_Unicorn = { 68.696, 1.0 },
	V_Dragon = { 69.946, 0.48 },
	V_CloudSheep = { 70.676, 1.5 },
	V_Pianka = { 72.426, 2.05 },
}

-- The island: zoos around the hub, then rings. Radii in studs from the center
Config.HubRadius = 34
Config.PlotRing = 92
Config.HomeRadius = 132
Config.PlotSize = 44
Config.MaxPlayers = 8

export type Ring = { name: string, inner: number, outer: number, ground: Color3, accent: Color3, gate: number, income: number, egg: { Color3 } }
Config.Rings = {
	{ name = "Meadow", inner = 132, outer = 240, ground = Color3.fromRGB(120, 200, 90), accent = Color3.fromRGB(255, 150, 60), gate = 0, income = 1, egg = { Color3.fromRGB(255, 252, 240), Color3.fromRGB(255, 150, 60) } },
	{ name = "Beach", inner = 240, outer = 340, ground = Color3.fromRGB(242, 220, 160), accent = Color3.fromRGB(255, 190, 60), gate = 8, income = 5, egg = { Color3.fromRGB(255, 120, 90), Color3.fromRGB(255, 240, 200) } },
	{ name = "Snow", inner = 340, outer = 440, ground = Color3.fromRGB(225, 238, 252), accent = Color3.fromRGB(70, 200, 255), gate = 25, income = 22, egg = { Color3.fromRGB(150, 110, 255), Color3.fromRGB(230, 220, 255) } },
	{ name = "Candy", inner = 440, outer = 540, ground = Color3.fromRGB(255, 190, 220), accent = Color3.fromRGB(255, 90, 170), gate = 60, income = 90, egg = { Color3.fromRGB(90, 230, 180), Color3.fromRGB(255, 255, 255) } },
} :: { Ring }

-- Rarity: color and how much an animal earns. Odds per ring egg
Config.Rarity = {
	{ color = Color3.fromRGB(200, 200, 210), mult = 1, odds = 55 },
	{ color = Color3.fromRGB(110, 220, 110), mult = 1.6, odds = 28 },
	{ color = Color3.fromRGB(80, 160, 255), mult = 2.6, odds = 13 },
	{ color = Color3.fromRGB(190, 100, 255), mult = 4.5, odds = 4 },
	{ color = Color3.fromRGB(255, 200, 60), mult = 8, odds = 0 },
}

-- Animals: 4 per ring by rarity, then the secret one
export type Animal = { id: string, ring: number, rarity: number, voice: string }
Config.Animals = {
	{ id = "Chick", ring = 1, rarity = 1 },
	{ id = "Bunny", ring = 1, rarity = 2 },
	{ id = "Piglet", ring = 1, rarity = 3 },
	{ id = "Lamb", ring = 1, rarity = 4 },
	{ id = "Crab", ring = 2, rarity = 1 },
	{ id = "Turtle", ring = 2, rarity = 2 },
	{ id = "Seal", ring = 2, rarity = 3 },
	{ id = "Flamingo", ring = 2, rarity = 4 },
	{ id = "Penguin", ring = 3, rarity = 1 },
	{ id = "Fox", ring = 3, rarity = 2 },
	{ id = "Owl", ring = 3, rarity = 3 },
	{ id = "PolarCub", ring = 3, rarity = 4 },
	{ id = "CloudSheep", ring = 4, rarity = 1 },
	{ id = "Parrot", ring = 4, rarity = 2 },
	{ id = "Unicorn", ring = 4, rarity = 3 },
	{ id = "Dragon", ring = 4, rarity = 4 },
	{ id = "Pianka", ring = 4, rarity = 5 },
} :: { any }
Config.AnimalById = {} :: { [string]: any }
for i, a in Config.Animals do
	a.index = i
	a.voice = "V_" .. a.id
	Config.AnimalById[a.id] = a
end

-- Mutations: 0 none, 1 golden, 2 rainbow
Config.Mutation = {
	[0] = { mult = 1 },
	[1] = { mult = 2, color = Color3.fromRGB(255, 205, 50) },
	[2] = { mult = 5 },
}
Config.WeatherMutationChance = 0.25
Config.AirCatchGoldenChance = 0.08

-- Coins per second for one animal
function Config.income(id: string, level: number, mutation: number): number
	local a = Config.AnimalById[id]
	if not a then
		return 0
	end
	local ring = Config.Rings[a.ring]
	return ring.income * Config.Rarity[a.rarity].mult * (1 + 0.5 * (level - 1)) * Config.Mutation[mutation].mult
end

-- Upgrades: price for the next level and what each level gives
Config.Upgrades = {
	basket = { prices = { 50, 220, 900, 3200, 11000, 36000 }, values = { 3, 5, 8, 12, 16, 20, 25 } },
	shoes = { prices = { 90, 400, 1600, 6000, 20000 }, values = { 18, 21, 24, 27, 30, 34 } },
	nest = { prices = { 120, 600, 2500, 9000 }, values = { 5, 3.5, 2.5, 1.6, 1 } },
}
Config.PadHold = 0.8
-- Ignore catches for a moment after a player moves faster than they can run
Config.SpeedCheck = true
-- The egg pad sells an egg of your best ring for this many seconds of that ring's income
Config.EggPrice = 40

-- Eggs
Config.EggFallTime = 2.6
Config.EggFallHeight = 70
Config.EggReach = 4.2
Config.AirCatchWindow = 0.45
Config.EggsAlive = 9
Config.EggSpawnEvery = 2.2
Config.EggLife = 40
Config.StarterEggs = 3
Config.TapsToHatch = 5
Config.TapCooldown = 0.15
-- Taps fill hatch progress from a small bucket that refills this fast each second
Config.TapPerSecond = 0.45
Config.TapBucket = 0.4
Config.FirstHatchTime = 1.5
Config.StarterCoins = 30

-- Zoo pot
Config.PotReach = 6
Config.OfflineHours = 4

-- Show clock: a 10 minute cycle of shared moments, times in seconds
Config.ShowCycle = 600
Config.Show = {
	{ at = 30, kind = "weather", weather = "sun", length = 70 },
	{ at = 150, kind = "bigegg" },
	{ at = 300, kind = "weather", weather = "rainbow", length = 70 },
	{ at = 420, kind = "pianka" },
	{ at = 480, kind = "bigegg" },
}
Config.BigEggTime = 40
Config.BigEggStompGap = 0.6
-- Bounces to crack the Big Egg: more players need a few more, and get a better prize
Config.BigEggGoal = 12
Config.BigEggGoalPerPlayer = 4
Config.PiankaTime = 45
Config.RunawayEvery = 90
Config.RunawayTime = 25

-- Spots in a zoo plot, in its own space where -Z points out to the island
Config.Spots = {
	spawn = Vector3.new(0, 0, 8),
	nest = Vector3.new(0, 0, -9),
	pot = Vector3.new(13, 0, -14),
	basket = Vector3.new(-15, 0, -12),
	shoes = Vector3.new(-15, 0, -2),
	nestUp = Vector3.new(-15, 0, 8),
	eggPad = Vector3.new(-15, 0, 18),
}

-- Where Pianka runs t seconds after she shows up
function Config.piankaAt(r: number, a: number, dir: number, t: number): Vector3
	local ang = a + dir * t * 13 / r
	local rr = r + math.sin(t * 0.9) * 8
	return Vector3.new(math.cos(ang) * rr, 0, math.sin(ang) * rr)
end

-- Saves
Config.StoreName = "CatchAnEgg1"
Config.AutosaveEvery = 90
Config.LockStale = 180

return Config
