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
		-- Shared moments come quickly in the test
		module.Show = {
			{ at = 400, kind = "weather", weather = "sun", length = 20 },
			{ at = 430, kind = "bigegg" },
			{ at = 500, kind = "pianka" },
		}
		module.RunawayEvery = 12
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
-- Taps crack the next egg much sooner
local before = ana:GetAttribute("Hatched")
for _ = 1, Config.TapsToHatch do
	tap(anaCtx)
	run(0.12)
end
run(0.1)
check(ana:GetAttribute("Hatched") == before + 1, "tapping did not hatch the egg")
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
	for i = 1, 30 do
		if not workspace:GetAttribute("BigEgg") then
			break
		end
		for _, p in { ana, bo } do
			teleport(p, bigPos + Vector3.new(0, 25, 0))
		end
		run(0.4)
		for _, p in { ana, bo } do
			teleport(p, bigPos + Vector3.new(0, 9 + 0.5 - 3, 0))
		end
		run(0.4)
		local _ = i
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
