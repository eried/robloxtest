-- Catch an Egg! settings
local Config = {}

Config.GameName = "Catch an Egg!"

-- Sounds, set by CI when uploaded
Config.Sounds = {
	SfxId = 117929863939735,
	MusicId = 111411134718428,
	PartyId = 92145547676000,
}

Config.Sfx = {
	Pop = { 0.0, 0.09 },
	Drop = { 0.34, 0.07 },
	Tink = { 0.66, 0.25 },
	Crack = { 1.16, 0.18 },
	Coin = { 1.59, 0.47 },
	Shower = { 2.31, 1.029 },
	Nope = { 3.589, 0.32 },
	Full = { 4.159, 0.3 },
	Poof = { 4.709, 0.3 },
	Boing = { 5.259, 0.45 },
	Whoosh = { 5.959, 1.1 },
	Whistle = { 7.309, 2.2 },
	Boom = { 9.759, 0.9 },
	Hop = { 10.909, 0.08 },
	Squeak = { 11.239, 0.12 },
	Heart = { 11.609, 0.1 },
	Click = { 11.959, 0.05 },
	Rain = { 12.259, 2.5 },
	Gate = { 15.009, 1.996 },
	Buy = { 17.255, 1.24 },
	Hatch1 = { 18.745, 0.974 },
	Hatch2 = { 19.97, 1.164 },
	Hatch3 = { 21.384, 2.655 },
	Hatch4 = { 24.29, 3.371 },
	Hatch5 = { 27.911, 4.066 },
	BigEgg = { 32.227, 3.518 },
	Party = { 35.995, 3.088 },
	Sun = { 39.333, 2.294 },
	Snow = { 41.877, 2.016 },
	Mushroom = { 44.143, 1.465 },
	Rainbow = { 45.857, 2.381 },
	Gift = { 48.488, 1.184 },
	Sparkle = { 49.922, 1.904 },
	Star = { 52.076, 4.11 },
	V_Chick = { 56.436, 0.22 },
	V_Bunny = { 56.906, 0.32 },
	V_Piglet = { 57.476, 0.36 },
	V_Lamb = { 58.086, 0.6 },
	V_Crab = { 58.936, 0.31 },
	V_Turtle = { 59.496, 0.42 },
	V_Seal = { 60.166, 0.33 },
	V_Flamingo = { 60.746, 0.44 },
	V_Penguin = { 61.436, 0.25 },
	V_PolarCub = { 61.936, 0.45 },
	V_Fox = { 62.636, 0.32 },
	V_Owl = { 63.206, 0.52 },
	V_Parrot = { 63.976, 0.5 },
	V_Unicorn = { 64.726, 1.0 },
	V_Dragon = { 65.976, 0.48 },
	V_CloudSheep = { 66.706, 1.5 },
	V_Pianka = { 68.456, 2.05 },
}

-- The island: zoos around the hub, then rings. Radii in studs from the center
Config.HubRadius = 34
Config.PlotRing = 92
Config.HomeRadius = 132
Config.PlotSize = 44
Config.MaxPlayers = 8

export type Ring = { name: string, inner: number, outer: number, ground: Color3, gate: number, income: number, egg: { Color3 } }
Config.Rings = {
	{ name = "Meadow", inner = 132, outer = 240, ground = Color3.fromRGB(120, 200, 90), gate = 0, income = 1, egg = { Color3.fromRGB(255, 252, 240), Color3.fromRGB(255, 150, 60) } },
	{ name = "Beach", inner = 240, outer = 340, ground = Color3.fromRGB(242, 220, 160), gate = 8, income = 5, egg = { Color3.fromRGB(255, 120, 90), Color3.fromRGB(255, 240, 200) } },
	{ name = "Snow", inner = 340, outer = 440, ground = Color3.fromRGB(235, 245, 255), gate = 25, income = 22, egg = { Color3.fromRGB(150, 110, 255), Color3.fromRGB(230, 220, 255) } },
	{ name = "Candy", inner = 440, outer = 540, ground = Color3.fromRGB(255, 190, 220), gate = 60, income = 90, egg = { Color3.fromRGB(90, 230, 180), Color3.fromRGB(255, 255, 255) } },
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
