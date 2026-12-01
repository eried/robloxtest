-- Headless playtest of Catch an Egg!: the real server and client scripts with bot players.
-- Run from the zoo folder: lune run tests/zoo.spec.luau
local process = require("@lune/process")
local Engine = require("./engine")
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3

Engine.serverPath = "src/server/Main.server.luau"
Engine.clientPath = "src/client/Main.client.luau"
Engine.build()
Engine.patch = function(name: string, module: any)
	if name == "Config" then
		module.Sounds.SfxId = 99
		module.Sounds.MusicId = 98
		module.Sounds.PartyId = 97
		module.Sounds.BeachId = 96
		module.Sounds.SnowId = 95
		module.Sounds.CandyId = 94
		module.Sounds.AmbienceId = 93
		-- Shared moments come quickly in the test
		module.Show = {
			{ at = 400, kind = "weather", weather = "sun", length = 20 },
			{ at = 430, kind = "bigegg" },
			{ at = 500, kind = "pianka" },
		}
		module.RunawayEvery = 12
		-- Bots teleport around; the speed check gets its own test at the end
		module.SpeedCheck = false
	end
end
Engine.startServer()
local workspace = Engine.workspace
local game = Engine.game
local Config = Engine.server.modules[game:GetService("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("Config")]
local HttpService = game:GetService("HttpService")
local DT = 1 / 20
local function run(seconds: number)
	for _ = 1, math.ceil(seconds / DT) do
		Engine.step(DT)
	end
end

local failures = 0
local function check(ok: boolean, message: string)
	if not ok then
		failures += 1
		print("FAIL: " .. message)
	end
end

local function root(player: any): any
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end
local function teleport(player: any, pos: any)
	local r = root(player)
	if r then
		r.CFrame = Engine.CFrame.new(pos + Vector3.new(0, 3, 0))
	end
end
local function carry(player: any): number
	local text = player:GetAttribute("Carry") or ""
	local n = 0
	for _ in string.gmatch(text, "[^,]+") do
		n += 1
	end
	return n
end
local function plotOf(player: any): any
	return workspace.World.Plots:FindFirstChild("Plot" .. tostring(player:GetAttribute("Plot")))
end
local function plotCf(player: any): any
	return plotOf(player).Floor.CFrame * Engine.CFrame.new(0, -0.2, 0)
end
local function spot(player: any, name: string): any
	return (plotCf(player) * Engine.CFrame.new(Config.Spots[name])).Position
end
local function fxOf(player: any): any
	for _, f in workspace:GetChildren() do
		if f.Name == "ClientFx" and f:GetAttribute("Owner") == player.UserId then
			return f
		end
	end
	return nil
end
-- Landing spots of my eggs, from the glowing rings my game draws
local function eggSpots(player: any): { any }
	local list = {}
	local fx = fxOf(player)
	for _, p in (if fx then fx:GetChildren() else {}) do
		if p.Name == "Spot" then
			table.insert(list, p.Position)
		end
	end
	return list
end
local function nestList(player: any): { any }
	return HttpService:JSONDecode(plotOf(player):GetAttribute("Nest") or "[]")
end
local function zooList(player: any): { any }
	return HttpService:JSONDecode(plotOf(player):GetAttribute("Zoo") or "[]")
end
local function tap(ctx: any)
	Engine.asClient(ctx, function()
		game:GetService("ReplicatedStorage"):FindFirstChild("ZooEvent"):FireServer("tap")
	end)
end

-- A new player gets a zoo, three eggs outside and a guide
local ana, anaCtx = Engine.addPlayer("Ana", 501)
run(3)
check(ana:GetAttribute("Plot") ~= nil, "no zoo plot for the player")
check(plotOf(ana) and plotOf(ana):GetAttribute("Owner") == ana.UserId, "the plot does not know its owner")
check(root(ana) and (root(ana).Position - spot(ana, "spawn")).Magnitude < 8, "the player does not start in their zoo")
check(ana.PlayerGui:FindFirstChild("Zoo") ~= nil, "no screen for the player")
check(ana:FindFirstChild("leaderstats") ~= nil, "no player list stats")
local starters = eggSpots(ana)
check(#starters == Config.StarterEggs, "expected 3 starter eggs, got " .. #starters)
check(ana:GetAttribute("TutorialStep") == 1, "the guide did not start for a new player")

-- Catch them, they stack up
for _, p in starters do
	teleport(ana, p)
	run(0.3)
end
check(carry(ana) == 3, "carrying " .. carry(ana) .. " eggs instead of 3")
check(#eggSpots(ana) == 0, "caught eggs are still on the ground")

-- Into the nest: the first one hatches fast and is a Chick
teleport(ana, spot(ana, "nest"))
run(0.3)
check(carry(ana) == 0, "eggs did not go into the nest")
check(#nestList(ana) == 3, "the nest should hold 3 eggs")
run(Config.FirstHatchTime + 0.3)
check(ana:GetAttribute("Hatched") == 1, "the first egg did not hatch quickly")
local zoo = zooList(ana)
check(#zoo == 1 and zoo[1].id == "Chick", "the first animal is not a Chick")
-- Taps crack the next egg much sooner, but an autoclicker is no faster than steady taps
local before = ana:GetAttribute("Hatched")
local tapTime = 0
while ana:GetAttribute("Hatched") == before and tapTime < 4 do
	tap(anaCtx)
	run(0.2)
	tapTime += 0.2
end
check(ana:GetAttribute("Hatched") == before + 1 and tapTime < Config.Upgrades.nest.values[1] * 0.6, "tapping did not hatch the egg sooner: " .. tapTime .. " s")
local mashed = ana:GetAttribute("Hatched")
for _ = 1, 16 do
	tap(anaCtx)
	run(0.05)
end
check(ana:GetAttribute("Hatched") == mashed, "mashing taps hatched a fresh egg in under a second")
run(Config.Upgrades.nest.values[1] + 0.5)
check(ana:GetAttribute("Hatched") == 3, "the last egg did not hatch by itself")
check(ana:GetAttribute("Income") > 0, "animals earn nothing")

-- The pot fills, stepping on it gives the coins
run(10)
local pot = plotOf(ana):GetAttribute("Pot")
check(pot >= Config.StarterCoins, "the pot did not fill: " .. tostring(pot))
teleport(ana, spot(ana, "pot"))
run(0.3)
check(ana:GetAttribute("Coins") >= Config.StarterCoins and plotOf(ana):GetAttribute("Pot") == 0, "stepping on the pot gave no coins")

-- Buy a bigger basket on its pad
local waited = 0
while ana:GetAttribute("Coins") < Config.Upgrades.basket.prices[1] and waited < 60 do
	run(5)
	waited += 5
	teleport(ana, spot(ana, "pot"))
	run(0.3)
end
local coins = ana:GetAttribute("Coins")
teleport(ana, spot(ana, "basket"))
run(Config.PadHold + 0.4)
check(ana:GetAttribute("Basket") == 2, "standing on the basket pad did not buy it")
check(ana:GetAttribute("Coins") == coins - Config.Upgrades.basket.prices[1], "the basket cost the wrong amount")
run(1.5)
check(ana:GetAttribute("Basket") == 2, "standing longer bought it twice")
-- Not enough coins: nothing bought
teleport(ana, spot(ana, "shoes"))
run(Config.PadHold + 0.4)
check(ana:GetAttribute("Shoes") == 1, "shoes were bought without enough coins")

-- The egg pad sells an egg of your best ring, again and again while you stand on it
while ana:GetAttribute("Coins") < ana:GetAttribute("EggPrice") * 2 do
	run(5)
	teleport(ana, spot(ana, "pot"))
	run(0.3)
end
local nestBefore = #nestList(ana)
teleport(ana, spot(ana, "eggPad"))
run(Config.PadHold * 2 + 0.6)
check(#nestList(ana) >= nestBefore + 1, "the egg pad did not put an egg in the nest")
teleport(ana, spot(ana, "spawn"))
run(Config.Upgrades.nest.values[1] * 3)

-- Eggs fall on the island; gates open after enough hatches
check(ana:GetAttribute("Rings") == 1, "only the Meadow should be open")
local fx = fxOf(ana)
local bars = 0
for _, p in fx:GetChildren() do
	if p.Name == "LockedGate" then
		bars += 1
	end
end
check(bars == 12, "expected 12 locked gate bars, got " .. bars)
local rounds = 0
while ana:GetAttribute("Hatched") < Config.Rings[2].gate and rounds < 40 do
	rounds += 1
	teleport(ana, Vector3.new(0, 0, 0) + (spot(ana, "nest") - Vector3.new(0, 0, 0)).Unit * 160)
	run(Config.EggFallTime + 1)
	for _, p in eggSpots(ana) do
		if carry(ana) < Config.Upgrades.basket.values[ana:GetAttribute("Basket")] then
			teleport(ana, p)
			run(0.2)
		end
	end
	teleport(ana, spot(ana, "nest"))
	run(0.3)
	for _ = 1, 12 do
		tap(anaCtx)
		run(0.15)
	end
	run(3)
end
check(ana:GetAttribute("Hatched") >= Config.Rings[2].gate, "could not hatch enough eggs on the island: " .. tostring(ana:GetAttribute("Hatched")))
run(15)
check(ana:GetAttribute("Rings") == 2, "the Beach gate did not open")
bars = 0
for _, p in fx:GetChildren() do
	if p.Name == "LockedGate" then
		bars += 1
	end
end
check(bars == 8, "the Beach gate bars are still there: " .. bars)
check(#zooList(ana) >= 2, "no new animals in the zoo")

-- A second player joins: the Big Egg needs stomps, more players make it better
local bo, boCtx = Engine.addPlayer("Bo", 502)
run(3)
check(bo:GetAttribute("Plot") ~= ana:GetAttribute("Plot"), "two players share a plot")
local start = workspace:GetAttribute("ShowStart")
local nowT = workspace:GetServerTimeNow()
local cycle = (nowT - start) % Config.ShowCycle
run((430 - cycle) % Config.ShowCycle + 4.5)
local bigPos = workspace:GetAttribute("BigEgg")
check(bigPos ~= nil, "the Big Egg did not come")
if bigPos then
	local anaNest = #nestList(ana)
	local boNest = #nestList(bo)
	-- Too far away, a bounce does not count
	teleport(ana, bigPos + Vector3.new(30, 0, 0))
	Engine.asClient(anaCtx, function()
		game:GetService("ReplicatedStorage"):FindFirstChild("ZooEvent"):FireServer("bounce")
	end)
	run(0.7)
	check((workspace:GetAttribute("BigEggStomps") or 0) == 0, "a bounce far from the Big Egg counted")
	for _, p in { ana, bo } do
		teleport(p, bigPos + Vector3.new(0, 4, 0))
	end
	for _ = 1, 30 do
		if not workspace:GetAttribute("BigEgg") then
			break
		end
		for _, c in { anaCtx, boCtx } do
			Engine.asClient(c, function()
				game:GetService("ReplicatedStorage"):FindFirstChild("ZooEvent"):FireServer("bounce")
			end)
		end
		run(0.7)
	end
	check(workspace:GetAttribute("BigEgg") == nil, "stomping did not crack the Big Egg")
	run(0.5)
	local found = false
	for _, e in nestList(ana) do
		if e.k == "big2" then
			found = true
		end
	end
	check(found, "two stompers did not get the better Big Egg prize")
	check(#nestList(bo) > boNest or #nestList(bo) > 0, "Bo did not get a Big Egg prize")
	local _ = anaNest
end

-- Pianka runs by: touch her for the secret egg
nowT = workspace:GetServerTimeNow()
cycle = (nowT - start) % Config.ShowCycle
run((500 - cycle) % Config.ShowCycle + 1)
local info = workspace:GetAttribute("Pianka")
check(info ~= nil, "Pianka did not show up")
if info then
	local t = workspace:GetServerTimeNow() - workspace:GetAttribute("PiankaStart")
	local at = Config.piankaAt(info.X, info.Y, info.Z, t + 0.1)
	teleport(bo, at)
	run(0.2)
	local got = false
	for _, e in nestList(bo) do
		if e.k == "pianka" then
			got = true
		end
	end
	check(got, "touching Pianka did not give her egg")
end

-- The runaway golden egg hops around out on the island
teleport(ana, (spot(ana, "nest") - Vector3.new(0, 0, 0)).Unit * 170)
local caught = false
for _ = 1, 30 do
	run(1)
	for _, m in fx:GetChildren() do
		if m.Name == "Egg" and m:FindFirstChild("Leg") then
			local before2 = carry(ana)
			teleport(ana, m:GetPivot().Position - Vector3.new(0, 1, 0))
			run(0.15)
			if carry(ana) > before2 then
				caught = true
			end
		end
	end
	if caught then
		break
	end
end
check(caught, "could not catch the runaway egg")

-- A player who jumps across the island much faster than they can run catches nothing for a moment
Config.SpeedCheck = true
run(1)
local far = nil
for _, p in eggSpots(ana) do
	if root(ana) and (p - root(ana).Position).Magnitude > 80 then
		far = p
	end
end
if far then
	local before3 = carry(ana)
	teleport(ana, far)
	run(0.3)
	check(carry(ana) == before3, "a teleport straight onto an egg caught it")
end
Config.SpeedCheck = false
run(2.5)

-- Saving: leave and come back, the zoo is still there
local hatched = ana:GetAttribute("Hatched")
local zooCount = #zooList(ana)
Engine.removePlayer(ana)
run(1)
local saved = Engine.stores[Config.StoreName] and Engine.stores[Config.StoreName]["u501"]
check(saved ~= nil and saved.hatched == hatched, "the zoo was not saved when leaving")
check(saved ~= nil and saved.lock == nil, "the save lock was not released")
local ana2 = Engine.addPlayer("Ana", 501)
run(3)
check(ana2:GetAttribute("Hatched") == hatched, "the hatch count did not load")
check(#zooList(ana2) == zooCount, "the zoo animals did not load")
check(ana2:GetAttribute("Rings") == 2, "open gates did not load")

-- Roblox saves are down: play anyway, but never overwrite the real save
Engine.storeFail = true
local cy = Engine.addPlayer("Cy", 503)
run(20)
check(cy:GetAttribute("Ready") == true, "a player could not play while saves were down")
Engine.removePlayer(cy)
run(1)
Engine.storeFail = false
check((Engine.stores[Config.StoreName] or {})["u503"] == nil, "a failed load was saved over")

-- Slow saves: an autosave is running when the player leaves, the newest coins still win
Engine.storeDelay = 2
local dan = Engine.addPlayer("Dan", 504)
run(8)
run(Config.AutosaveEvery - 3)
-- The autosave starts now and takes 2 s; meanwhile Dan collects coins and leaves
run(3.2)
teleport(dan, spot(dan, "pot"))
run(0.3)
local danCoins = dan:GetAttribute("Coins")
Engine.removePlayer(dan)
-- A quick rejoin waits for the leave save
local dan2 = Engine.addPlayer("Dan", 504)
run(12)
local danSaved = Engine.stores[Config.StoreName]["u504"]
check(dan2:GetAttribute("Coins") == danCoins, "a quick rejoin loaded old coins: " .. tostring(dan2:GetAttribute("Coins")) .. " vs " .. tostring(danCoins))
check(danSaved ~= nil and danSaved.lock ~= nil, "the rejoined session does not hold the lock")
Engine.removePlayer(dan2)
run(6)
check(Engine.stores[Config.StoreName]["u504"].lock == nil, "the lock was not released after a slow save")
check(Engine.stores[Config.StoreName]["u504"].coins == danCoins, "the slow final save lost coins")
-- Shutdown waits for saves still running
local eve = Engine.addPlayer("Eve", 505)
run(8)
Engine.removePlayer(eve)
local closing = true
Engine.spawn(function()
	Engine.onClose()
	closing = false
end)
run(1)
check(closing == true, "the server closed while a save was still running")
run(5)
check(closing == false, "the server never finished closing")
Engine.storeDelay = 0

for _, e in Engine.errors do
	failures += 1
	print(string.format("SCRIPT ERROR x%d: %s", e.count, e.msg))
	print(e.trace)
end
local parts = 0
for _, d in workspace.World:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
	end
end
print(string.format("Catch an Egg playtest: %d world parts, %d hatched, %d animal kinds", parts, hatched, zooCount))
if failures > 0 then
	print(string.format("%d checks FAILED", failures))
	process.exit(1)
end
print("All checks passed")
