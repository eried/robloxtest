-- Catch an Egg! The island, the eggs, the zoos and the saves
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Animals = require(Shared:WaitForChild("Animals"))

local event = Instance.new("RemoteEvent")
event.Name = "ZooEvent"
event.Parent = ReplicatedStorage

local rng = Random.new()
local function now(): number
	return workspace:GetServerTimeNow()
end

local JOB = "studio"
pcall(function()
	if game.JobId ~= nil and game.JobId ~= "" then
		JOB = game.JobId
	end
end)

workspace:SetAttribute("GameName", Config.GameName)

-- World
local world = Instance.new("Folder")
world.Name = "World"
world.Parent = workspace

local function part(props: { [string]: any }): BasePart
	local class = props.Class or "Part"
	local p = Instance.new(class) :: BasePart
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		if k ~= "Class" and k ~= "Parent" and k ~= "Shape" then
			(p :: any)[k] = v
		end
	end
	if props.Shape then
		(p :: any).Shape = props.Shape
	end
	p.Parent = props.Parent or world
	return p
end

local function folder(name: string, parent: Instance?): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent or world
	return f
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Ground discs: the farthest ring first, each nearer one sits a bit higher
local GROUND_Y = { 1.6, 1.2, 0.8, 0.4, 0 }
local function groundY(r: number): number
	if r < Config.HomeRadius then
		return GROUND_Y[1]
	end
	for i, ring in Config.Rings do
		if r < ring.outer then
			return GROUND_Y[i + 1]
		end
	end
	return 0
end

local function disc(name: string, radius: number, top: number, color: Color3, material: Enum.Material?)
	part({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(4, radius * 2, radius * 2),
		CFrame = CFrame.new(0, top - 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material or Enum.Material.Grass,
	})
end

part({ Name = "Sea", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 2048, 2048), CFrame = CFrame.new(0, -1.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(70, 170, 230), Material = Enum.Material.Glass, Transparency = 0.15, CanCollide = false })
for i = #Config.Rings, 1, -1 do
	local ring = Config.Rings[i]
	local mat = ({ Enum.Material.Grass, Enum.Material.Sand, Enum.Material.Snow, Enum.Material.SmoothPlastic })[i]
	disc(ring.name .. "Ground", ring.outer, GROUND_Y[i + 1], ring.ground, mat)
end
disc("HomeGround", Config.HomeRadius, GROUND_Y[1], Color3.fromRGB(150, 215, 110), Enum.Material.Grass)
disc("Plaza", Config.HubRadius, GROUND_Y[1] + 0.1, Color3.fromRGB(240, 230, 210), Enum.Material.SmoothPlastic)

local spawn = Instance.new("SpawnLocation")
spawn.Name = "Spawn"
spawn.Anchored = true
spawn.Size = Vector3.new(8, 0.4, 8)
spawn.CFrame = CFrame.new(0, 0.45, 0)
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = world

-- A flower: a stem, five flat petals and a yellow middle
local function flower(at: Vector3, color: Color3, parent: Instance, size: number)
	local s = size
	part({ Name = "Stem", Size = Vector3.new(0.2 * s, 1.2 * s, 0.2 * s), CFrame = CFrame.new(at - Vector3.new(0, 0.6 * s, 0)), Color = Color3.fromRGB(70, 160, 60), CanCollide = false, CastShadow = false, Parent = parent })
	part({ Name = "Petals", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25 * s, 1.5 * s, 1.5 * s), CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), Color = color, CanCollide = false, CastShadow = false, Parent = parent })
	part({ Name = "FlowerMiddle", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.55 * s, CFrame = CFrame.new(at + Vector3.new(0, 0.12 * s, 0)), Color = Color3.fromRGB(255, 220, 60), CanCollide = false, CastShadow = false, Parent = parent })
end

local PLOT_COLORS_HUB = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 220, 70), Color3.fromRGB(100, 210, 100),
	Color3.fromRGB(70, 190, 230), Color3.fromRGB(90, 120, 255), Color3.fromRGB(180, 110, 255), Color3.fromRGB(255, 120, 200),
}
-- The hub: a fountain with a giant golden egg on top
part({ Name = "Fountain", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 22, 22), CFrame = CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(230, 225, 215) })
part({ Name = "Water", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 19, 19), CFrame = CFrame.new(0, 2.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 190, 240), Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false })
part({ Name = "Pedestal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 8, 8), CFrame = CFrame.new(0, 3.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 255, 255) })
local statue = part({ Name = "GoldenEgg", Size = Vector3.new(14, 18, 14), CFrame = CFrame.new(0, 14, 0), Color = Color3.fromRGB(255, 205, 60), Material = Enum.Material.Metal })
local statueMesh = Instance.new("SpecialMesh")
statueMesh.MeshType = Enum.MeshType.Sphere
statueMesh.Parent = statue
-- Paths from the plaza to every zoo, with flower beds between them
for i = 1, Config.MaxPlayers do
	local a = (i - 1) / Config.MaxPlayers * 2 * math.pi
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	local from, to = dir * (Config.HubRadius - 2), dir * (Config.PlotRing - Config.PlotSize / 2)
	part({ Name = "Path", Size = Vector3.new(10, 0.2, (to - from).Magnitude), CFrame = CFrame.lookAt((from + to) / 2 + Vector3.new(0, GROUND_Y[1] + 0.12, 0), to + Vector3.new(0, GROUND_Y[1] + 0.12, 0)), Color = Color3.fromRGB(235, 215, 175), CanCollide = false })
	local b = a + math.pi / Config.MaxPlayers
	local bed = Vector3.new(math.cos(b), 0, math.sin(b)) * (Config.HubRadius + 9)
	local hedge = part({ Name = "Hedge", Size = Vector3.new(9, 2, 9), CFrame = CFrame.new(bed + Vector3.new(0, GROUND_Y[1] + 0.9, 0)), Color = Color3.fromRGB(90, 175, 75), Material = Enum.Material.Grass, CanCollide = false })
	local hm = Instance.new("SpecialMesh")
	hm.MeshType = Enum.MeshType.Sphere
	hm.Parent = hedge
	for k = 0, 4 do
		local fa = k / 5 * 2 * math.pi
		flower(bed + Vector3.new(math.cos(fa) * 2.4, GROUND_Y[1] + 1.6, math.sin(fa) * 2.4), PLOT_COLORS_HUB[(i + k) % 8 + 1], world, 1.2)
	end
end

-- Fences between rings with four gates each, and a bounce pad home outside every gate
local GATE_ANGLES = { math.rad(22.5), math.rad(112.5), math.rad(202.5), math.rad(292.5) }
local GATE_WIDTH = 18
local FENCE_H = 10
local gates = folder("Gates")
local pads = folder("BouncePads")
local fenceStyle = {
	{ Color3.fromRGB(110, 200, 90), Enum.Material.Grass },
	{ Color3.fromRGB(240, 205, 150), Enum.Material.Wood },
	{ Color3.fromRGB(150, 220, 255), Enum.Material.Ice },
	{ Color3.fromRGB(255, 120, 170), Enum.Material.SmoothPlastic },
}
-- Each ring's accent color for its gate
local ACCENT = {}
for i, ring in Config.Rings do
	ACCENT[i] = ring.accent
end
local function angleGap(a: number, b: number): number
	local d = (a - b) % (2 * math.pi)
	return math.min(d, 2 * math.pi - d)
end
local function fenceRing(r: number, style: { any }, withGates: boolean, height: number, invisible: boolean?)
	local seg = 20
	local count = math.ceil(2 * math.pi * r / seg)
	local half = (GATE_WIDTH / 2 + seg / 2) / r
	for k = 0, count - 1 do
		local a = (k + 0.5) / count * 2 * math.pi
		local open = false
		if withGates then
			for _, g in GATE_ANGLES do
				if angleGap(a, g) < half then
					open = true
				end
			end
		end
		if not open then
			local width = 2 * math.pi * r / count + 0.6
			local base = groundY(r - 1)
			local pos = Vector3.new(math.cos(a) * r, base, math.sin(a) * r)
			local cf = CFrame.lookAt(pos, Vector3.new(0, base, 0))
			if not invisible then
				-- What you see: a low fence, so the next ring shows over it
				part({ Name = "Fence", Size = Vector3.new(width, 4, 1.6), CFrame = cf * CFrame.new(0, 2, 0), Color = style[1], Material = style[2], Parent = gates })
			end
		end
	end
	-- What stops you: a tall wall nobody sees, in pieces three times longer
	local wallCount = math.ceil(count / 3)
	local wallHalf = (GATE_WIDTH / 2 + seg * 1.5) / r
	for k = 0, wallCount - 1 do
		local a = (k + 0.5) / wallCount * 2 * math.pi
		local open = false
		if withGates then
			for _, g in GATE_ANGLES do
				if angleGap(a, g) < wallHalf then
					open = true
				end
			end
		end
		if not open then
			local width = 2 * math.pi * r / wallCount + 0.6
			local base = groundY(r - 1)
			local pos = Vector3.new(math.cos(a) * r, base, math.sin(a) * r)
			part({ Name = "FenceWall", Size = Vector3.new(width, height, 1.4), CFrame = CFrame.lookAt(pos, Vector3.new(0, base, 0)) * CFrame.new(0, height / 2, 0), Transparency = 1, Parent = gates })
		end
	end
	-- Close the small gaps the long walls leave beside each gate
	if withGates then
		for _, g in GATE_ANGLES do
			for _, side in { -1, 1 } do
				local a = g + side * (GATE_WIDTH / 2 + 6) / r
				local pos = Vector3.new(math.cos(a) * r, groundY(r - 1), math.sin(a) * r)
				part({ Name = "FenceWall", Size = Vector3.new(12, height, 1.4), CFrame = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)) * CFrame.new(0, height / 2, 0), Transparency = 1, Parent = gates })
			end
		end
	end
end
for i = 1, #Config.Rings - 1 do
	local r = Config.Rings[i].outer
	fenceRing(r, fenceStyle[i], true, FENCE_H)
	for g, a in GATE_ANGLES do
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local at = dir * r
		-- The gate arch; the locked bar is made by each player's own game
		local cf = CFrame.lookAt(at + Vector3.new(0, FENCE_H / 2, 0), at + dir + Vector3.new(0, FENCE_H / 2, 0))
		local accent = ACCENT[i + 1]
		for _, x in { -GATE_WIDTH / 2 - 1, GATE_WIDTH / 2 + 1 } do
			-- Striped posts in the ring's color and white
			for k = 0, 3 do
				part({ Name = "Post", Size = Vector3.new(2.6, (FENCE_H + 4) / 4, 2.6), CFrame = cf * CFrame.new(x, -FENCE_H / 2 + (k + 0.5) * (FENCE_H + 4) / 4, 0), Color = if k % 2 == 0 then accent else Color3.fromRGB(255, 255, 255), Parent = gates })
			end
		end
		local sign = part({ Name = "GateSign", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 6, 6), CFrame = cf * CFrame.new(0, FENCE_H / 2 - 0.6, -1.6) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(255, 255, 255), CanCollide = false, Parent = gates })
		sign:SetAttribute("Icon", Config.Rings[i + 1].icon)
		local gate = part({ Name = "GateTop", Size = Vector3.new(GATE_WIDTH + 4.8, 2.4, 2.6), CFrame = cf * CFrame.new(0, FENCE_H / 2 + 3, 0), Color = accent, Parent = gates })
		gate:SetAttribute("Ring", i + 1)
		gate:SetAttribute("Gate", g)
		-- An egg of the next ring sits on top, so you know what is behind
		local topEgg = Animals.egg(i + 1, 0, 5.5)
		topEgg.Name = "GateEgg"
		topEgg:PivotTo(cf * CFrame.new(0, FENCE_H / 2 + 4.2, 0))
		topEgg.Parent = gates
		-- Bounce pad home, beside the gate on the far side
		local tangent = Vector3.new(-dir.Z, 0, dir.X)
		local padPos = at + dir * 8 + tangent * (GATE_WIDTH / 2 + 7)
		local pad = part({ Name = "BouncePad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 7, 7), CFrame = CFrame.new(padPos + Vector3.new(0, groundY(r + 8) + 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 90, 160), Material = Enum.Material.Neon, CanCollide = false, Parent = pads })
		pad:SetAttribute("Ring", i + 1)
	end
end
-- The edge of the island
fenceRing(Config.Rings[#Config.Rings].outer, fenceStyle[4], false, 4)
fenceRing(Config.Rings[#Config.Rings].outer + 3, fenceStyle[4], false, 60, true)

-- Props: trees, palms, snowmen and lollipops. Eggs never land on them
local props = folder("Props")
local blocked: { { pos: Vector3, r: number } } = {}
local propRng = Random.new(42)
local function blob(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance, material: Enum.Material?): BasePart
	local p = part({ Name = name, Size = size, CFrame = cf, Color = color, Material = material or Enum.Material.SmoothPlastic, CanCollide = false, Parent = parent })
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end
local PROP: { (Vector3, Instance) -> number } = {
	function(at, parent) -- Meadow: round trees and bushes
		if propRng:NextNumber() < 0.35 then
			blob("Bush", Vector3.new(6, 4, 6), CFrame.new(at + Vector3.new(0, 1.6, 0)), Color3.fromRGB(70, 170, 70), parent, Enum.Material.Grass)
			blob("Bush", Vector3.new(4, 3, 4), CFrame.new(at + Vector3.new(2, 1.2, 1.5)), Color3.fromRGB(90, 190, 80), parent, Enum.Material.Grass)
			return 3.2
		end
		local h = propRng:NextNumber(6, 9)
		part({ Name = "Trunk", Size = Vector3.new(1.6, h, 1.6), CFrame = CFrame.new(at + Vector3.new(0, h / 2, 0)), Color = Color3.fromRGB(140, 95, 60), Material = Enum.Material.Wood, Parent = parent })
		blob("Leaves", Vector3.new(9, 8, 9), CFrame.new(at + Vector3.new(0, h + 2.5, 0)), Color3.fromRGB(80, 180, 70), parent, Enum.Material.Grass)
		blob("Leaves", Vector3.new(6, 5, 6), CFrame.new(at + Vector3.new(2, h + 5, 1)), Color3.fromRGB(100, 200, 80), parent, Enum.Material.Grass)
		return 3
	end,
	function(at, parent) -- Beach: palms and umbrellas
		if propRng:NextNumber() < 0.6 then
			local h = propRng:NextNumber(10, 14)
			part({ Name = "Trunk", Size = Vector3.new(1.4, h, 1.4), CFrame = CFrame.new(at + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(6)), Color = Color3.fromRGB(170, 130, 80), Material = Enum.Material.Wood, Parent = parent })
			for k = 0, 4 do
				local a = k * math.pi * 2 / 5
				blob("Leaf", Vector3.new(8, 0.8, 2.4), CFrame.new(at + Vector3.new(math.cos(a) * 3.5 - 0.6, h + 0.2, math.sin(a) * 3.5)) * CFrame.Angles(0, -a, math.rad(-18)), Color3.fromRGB(60, 170, 80), parent)
			end
			return 2.5
		end
		local colors = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 220, 80), Color3.fromRGB(80, 170, 255) }
		part({ Name = "Pole", Size = Vector3.new(0.4, 7, 0.4), CFrame = CFrame.new(at + Vector3.new(0, 3.5, 0)), Color = Color3.fromRGB(240, 240, 240), Parent = parent })
		local uc = colors[propRng:NextInteger(1, 3)]
		part({ Name = "Umbrella", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 9, 9), CFrame = CFrame.new(at + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = uc, CanCollide = false, Parent = parent })
		blob("UmbrellaTop", Vector3.new(6, 2, 6), CFrame.new(at + Vector3.new(0, 7.4, 0)), uc, parent)
		return 2
	end,
	function(at, parent) -- Snow: pines and snowmen
		if propRng:NextNumber() < 0.65 then
			local h = propRng:NextNumber(10, 15)
			part({ Name = "Trunk", Size = Vector3.new(1.4, 3, 1.4), CFrame = CFrame.new(at + Vector3.new(0, 1.5, 0)), Color = Color3.fromRGB(120, 85, 55), Parent = parent })
			for k = 0, 2 do
				local w = 8 - k * 2.2
				part({ Class = "Part", Name = "Pine", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h / 3, w, w), CFrame = CFrame.new(at + Vector3.new(0, 3 + k * h / 4 + h / 6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(40, 120 + k * 15, 80), Parent = parent })
				blob("SnowCap", Vector3.new(w * 0.9, 1, w * 0.9), CFrame.new(at + Vector3.new(0, 3 + k * h / 4 + h / 3, 0)), Color3.fromRGB(250, 252, 255), parent, Enum.Material.Snow)
			end
			return 3
		end
		blob("Snowball", Vector3.new(5, 4.6, 5), CFrame.new(at + Vector3.new(0, 2.2, 0)), Color3.fromRGB(250, 252, 255), parent, Enum.Material.Snow)
		blob("Snowball", Vector3.new(3.6, 3.4, 3.6), CFrame.new(at + Vector3.new(0, 5.6, 0)), Color3.fromRGB(250, 252, 255), parent, Enum.Material.Snow)
		blob("Snowhead", Vector3.new(2.6, 2.6, 2.6), CFrame.new(at + Vector3.new(0, 8.2, 0)), Color3.fromRGB(250, 252, 255), parent, Enum.Material.Snow)
		blob("Carrot", Vector3.new(0.5, 0.5, 1.6), CFrame.new(at + Vector3.new(0, 8.2, -1.6)), Color3.fromRGB(255, 140, 40), parent)
		blob("Scarf", Vector3.new(3.2, 0.8, 3.2), CFrame.new(at + Vector3.new(0, 7, 0)), Color3.fromRGB(230, 60, 70), parent)
		return 2.5
	end,
	function(at, parent) -- Candy: lollipops and candy canes
		local colors = { Color3.fromRGB(255, 100, 160), Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 210, 90), Color3.fromRGB(170, 120, 255) }
		local h = propRng:NextNumber(8, 12)
		part({ Name = "Stick", Size = Vector3.new(0.8, h, 0.8), CFrame = CFrame.new(at + Vector3.new(0, h / 2, 0)), Color = Color3.fromRGB(255, 250, 245), Parent = parent })
		local pop = part({ Name = "Lollipop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 7, 7), CFrame = CFrame.new(at + Vector3.new(0, h + 2.5, 0)), Color = colors[propRng:NextInteger(1, 4)], CanCollide = false, Parent = parent })
		pop:SetAttribute("Spin", true)
		part({ Name = "Swirl", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.3, 4, 4), CFrame = CFrame.new(at + Vector3.new(0, h + 2.5, 0)), Color = Color3.fromRGB(255, 255, 255), CanCollide = false, Parent = parent })
		return 2
	end,
}
for i, ring in Config.Rings do
	local f = folder(ring.name, props)
	local count = math.floor((ring.outer ^ 2 - ring.inner ^ 2) / (if i == 1 then 350 else 550))
	for _ = 1, count do
		local a = propRng:NextNumber(0, 2 * math.pi)
		local r = propRng:NextNumber(ring.inner + 12, ring.outer - 12)
		local at = Vector3.new(math.cos(a) * r, groundY(r), math.sin(a) * r)
		local nearGate = false
		for _, g in GATE_ANGLES do
			if angleGap(a, g) < 0.12 then
				nearGate = true
			end
		end
		if not nearGate then
			local radius = PROP[i](at, f)
			table.insert(blocked, { pos = flat(at), r = radius + 2.5 })
		end
	end
end

-- Little things on the ground that never block eggs: flowers, pools, crystals, gumdrops
local CLUTTER = {
	{ { Color3.fromRGB(255, 90, 140), Color3.fromRGB(255, 200, 40), Color3.fromRGB(170, 100, 255), Color3.fromRGB(255, 130, 50) }, Vector3.new(1.4, 1.2, 1.4), Enum.Material.SmoothPlastic },
	{ { Color3.fromRGB(90, 200, 240) }, Vector3.new(7, 0.3, 7), Enum.Material.Glass },
	{ { Color3.fromRGB(150, 220, 255), Color3.fromRGB(200, 240, 255) }, Vector3.new(1.4, 3.2, 1.4), Enum.Material.Neon },
	{ { Color3.fromRGB(255, 110, 150), Color3.fromRGB(120, 220, 160), Color3.fromRGB(255, 210, 80), Color3.fromRGB(150, 130, 255) }, Vector3.new(4.5, 3.6, 4.5), Enum.Material.SmoothPlastic },
}
local clusterA, clusterR = 0, 0
for i, ring in Config.Rings do
	local f = folder(ring.name .. "Bits", props)
	local style = CLUTTER[i]
	local count = math.floor((ring.outer ^ 2 - ring.inner ^ 2) / 2400)
	local per = if i == 2 then 1 else 6
	for n = 1, count * per do
		-- Little groups: a new spot every few, the rest close by
		if n % per == 1 or per == 1 then
			clusterA = propRng:NextNumber(0, 2 * math.pi)
			clusterR = propRng:NextNumber(ring.inner + 6, ring.outer - 6)
		end
		local a = clusterA + propRng:NextNumber(-3, 3) / clusterR
		local r = clusterR + propRng:NextNumber(-3, 3)
		local at = Vector3.new(math.cos(a) * r, groundY(r), math.sin(a) * r)
		local color = style[1][propRng:NextInteger(1, #style[1])]
		local size = style[2]
		if i == 1 then
			flower(at + Vector3.new(0, 1.6, 0), color, f, 1.8)
		elseif i == 2 then
			part({ Name = "Pool", Shape = Enum.PartType.Cylinder, Size = Vector3.new(size.Y, size.X, size.Z), CFrame = CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = style[3], Transparency = 0.25, CanCollide = false, Parent = f })
		elseif i == 3 then
			part({ Name = "Crystal", Size = size, CFrame = CFrame.new(at + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, a, math.rad(12)), Color = color, Material = style[3], CanCollide = false, Parent = f })
		else
			blob("Gumdrop", size, CFrame.new(at + Vector3.new(0, size.Y / 2 - 0.2, 0)), color, f)
		end
	end
end

-- Patches of a lighter and darker shade so the ground is not one flat color
local TINTS = {
	{ Color3.fromRGB(105, 190, 80), Color3.fromRGB(150, 220, 105) },
	{ Color3.fromRGB(215, 190, 130), Color3.fromRGB(250, 232, 180) },
	{ Color3.fromRGB(210, 228, 248), Color3.fromRGB(240, 248, 255) },
	{ Color3.fromRGB(255, 170, 210), Color3.fromRGB(255, 215, 235) },
}
for i, ring in Config.Rings do
	local placed: { { pos: Vector3, r: number } } = {}
	for k = 1, 40 do
		local a, rad, r, at
		for _ = 1, 10 do
			a = propRng:NextNumber(0, 2 * math.pi)
			rad = propRng:NextNumber(6, 14)
			r = propRng:NextNumber(ring.inner + rad + 2, ring.outer - rad - 2)
			at = Vector3.new(math.cos(a) * r, groundY(r), math.sin(a) * r)
			local clear = true
			for _, other in placed do
				if (flat(other.pos) - flat(at)).Magnitude < other.r + rad + 1 then
					clear = false
					break
				end
			end
			if clear then
				break
			end
		end
		table.insert(placed, { pos = at, r = rad })
		part({ Name = "Tint", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, rad * 2, rad * 2), CFrame = CFrame.new(at + Vector3.new(0, 0.03 + (k % 3) * 0.005, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = TINTS[i][k % 2 + 1], Material = ({ Enum.Material.Grass, Enum.Material.Sand, Enum.Material.Snow, Enum.Material.SmoothPlastic })[i], CanCollide = false, CastShadow = false, Parent = props })
	end
end

for _ = 1, 10 do
	local ring = Config.Rings[3]
	local a = propRng:NextNumber(0, 2 * math.pi)
	local r = propRng:NextNumber(ring.inner + 15, ring.outer - 15)
	local at = Vector3.new(math.cos(a) * r, groundY(r), math.sin(a) * r)
	part({ Name = "IcePond", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 14, 14), CFrame = CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(150, 210, 255), Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false, Parent = props })
end

-- Candy clouds: step on one and it throws you up into the falling eggs
local clouds = folder("Clouds", props)
for k = 1, 28 do
	local ring = Config.Rings[4]
	local a = k / 28 * 2 * math.pi + 0.2
	local r = (ring.inner + ring.outer) / 2 + (if k % 2 == 0 then 22 else -22)
	local at = Vector3.new(math.cos(a) * r, groundY(r), math.sin(a) * r)
	local c = blob("BounceCloud", Vector3.new(9, 2.4, 9), CFrame.new(at + Vector3.new(0, 0.9, 0)), Color3.fromRGB(255, 240, 250), clouds)
	c.CanCollide = false
	blob("CloudPuff", Vector3.new(5, 2.6, 5), CFrame.new(at + Vector3.new(2, 1.6, 1)), Color3.fromRGB(255, 225, 245), clouds).CanCollide = false
	table.insert(blocked, { pos = flat(at), r = 7 })
end

local cloudList: { BasePart } = {}
for _, c in clouds:GetChildren() do
	if c.Name == "BounceCloud" and c:IsA("BasePart") then
		table.insert(cloudList, c)
	end
end

-- One big landmark in each ring, twice: a barn, a sandcastle, an igloo, a cupcake
local function landmark(i: number, at: Vector3, parent: Instance)
	local face = CFrame.lookAt(at, Vector3.new(0, at.Y, 0))
	if i == 1 then
		part({ Name = "Barn", Size = Vector3.new(16, 11, 12), CFrame = face * CFrame.new(0, 5.5, 0), Color = Color3.fromRGB(220, 70, 60), Material = Enum.Material.WoodPlanks, Parent = parent })
		-- The gable faces the door
		part({ Class = "WedgePart", Name = "Roof", Size = Vector3.new(12.6, 6, 8.4), CFrame = face * CFrame.new(-4.1, 14, 0) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(250, 245, 235), Parent = parent })
		part({ Class = "WedgePart", Name = "Roof", Size = Vector3.new(12.6, 6, 8.4), CFrame = face * CFrame.new(4.1, 14, 0) * CFrame.Angles(0, math.rad(-90), 0), Color = Color3.fromRGB(250, 245, 235), Parent = parent })
		part({ Name = "Door", Size = Vector3.new(6, 7, 0.4), CFrame = face * CFrame.new(0, 3.5, -6.1), Color = Color3.fromRGB(255, 255, 255), Parent = parent })
	elseif i == 2 then
		for k, t in { { 14, 6 }, { 10, 5 }, { 6, 4 } } do
			part({ Name = "Castle", Size = Vector3.new(t[1], t[2], t[1]), CFrame = CFrame.new(at + Vector3.new(0, (k - 1) * 5 + t[2] / 2, 0)), Color = Color3.fromRGB(235, 200, 130), Material = Enum.Material.Sand, Parent = parent })
		end
		for _, off in { Vector3.new(7, 0, 7), Vector3.new(-7, 0, 7), Vector3.new(7, 0, -7), Vector3.new(-7, 0, -7) } do
			part({ Name = "Tower", Shape = Enum.PartType.Cylinder, Size = Vector3.new(9, 4, 4), CFrame = CFrame.new(at + off + Vector3.new(0, 4.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(240, 210, 145), Material = Enum.Material.Sand, Parent = parent })
		end
		part({ Name = "Flag", Size = Vector3.new(0.3, 4, 3), CFrame = CFrame.new(at + Vector3.new(0, 17, 1.5)), Color = Color3.fromRGB(255, 90, 90), Parent = parent })
	elseif i == 3 then
		blob("Igloo", Vector3.new(18, 14, 18), CFrame.new(at), Color3.fromRGB(245, 250, 255), parent, Enum.Material.Ice)
		blob("IglooTunnel", Vector3.new(7, 6, 6), face * CFrame.new(0, 2.4, -8.6), Color3.fromRGB(250, 252, 255), parent, Enum.Material.Ice)
		part({ Name = "IglooDoor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 4.2, 4.2), CFrame = face * CFrame.new(0, 2.2, -11.6) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(45, 65, 105), Parent = parent })
	else
		part({ Name = "Cupcake", Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 16, 16), CFrame = CFrame.new(at + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(240, 170, 110), Parent = parent })
		blob("Frosting", Vector3.new(18, 10, 18), CFrame.new(at + Vector3.new(0, 10, 0)), Color3.fromRGB(255, 160, 210), parent)
		part({ Name = "Cherry", Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), CFrame = CFrame.new(at + Vector3.new(0, 16.5, 0)), Color = Color3.fromRGB(230, 40, 60), Parent = parent })
	end
	table.insert(blocked, { pos = flat(at), r = 13 })
end
for i, ring in Config.Rings do
	for k = 0, 1 do
		local a = math.rad(67.5 + 180 * k + i * 30)
		local r = (ring.inner + ring.outer) / 2
		landmark(i, Vector3.new(math.cos(a) * r, groundY(r), math.sin(a) * r), props)
	end
end

-- Pads in a plot: the spot name and what it sells
local function padKind(name: string): string
	return if name == "nestUp" then "nest" elseif name == "eggPad" then "egg" elseif name == "decoPad" then "deco" else name
end

-- Zoo plots around the hub
local plotsFolder = folder("Plots")
local PLOT_COLORS = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 220, 70), Color3.fromRGB(100, 210, 100),
	Color3.fromRGB(70, 190, 230), Color3.fromRGB(90, 120, 255), Color3.fromRGB(180, 110, 255), Color3.fromRGB(255, 120, 200),
}
local SPOT = Config.Spots
type Plot = { index: number, cf: CFrame, model: Model, owner: Player? }
local plots: { Plot } = {}
for i = 1, Config.MaxPlayers do
	local a = (i - 1) / Config.MaxPlayers * 2 * math.pi
	local center = Vector3.new(math.cos(a), 0, math.sin(a)) * Config.PlotRing
	local cf = CFrame.lookAt(center + Vector3.new(0, GROUND_Y[1], 0), center * 2 + Vector3.new(0, GROUND_Y[1], 0))
	local model = Instance.new("Model")
	model.Name = "Plot" .. i
	model:SetAttribute("Index", i)
	model:SetAttribute("Color", PLOT_COLORS[i])
	model:SetAttribute("Owner", 0)
	model:SetAttribute("Zoo", "[]")
	model:SetAttribute("Nest", "[]")
	model:SetAttribute("NestProgress", 0)
	model:SetAttribute("Pot", 0)
	local half = Config.PlotSize / 2
	local floor = part({ Name = "Floor", Size = Vector3.new(Config.PlotSize, 0.4, Config.PlotSize), CFrame = cf * CFrame.new(0, 0.2, 0), Color = Color3.fromRGB(255, 250, 240):Lerp(PLOT_COLORS[i], 0.25), Parent = model })
	part({ Name = "Trim", Size = Vector3.new(Config.PlotSize + 2, 0.3, Config.PlotSize + 2), CFrame = cf * CFrame.new(0, 0.12, 0), Color = PLOT_COLORS[i], Parent = model })
	model.PrimaryPart = floor
	-- A low fence with a wide way in at the front and the back
	for _, side in { { Vector3.new(-half, 0, 0), Vector3.new(0.8, 2, Config.PlotSize) }, { Vector3.new(half, 0, 0), Vector3.new(0.8, 2, Config.PlotSize) } } do
		part({ Name = "Rail", Size = side[2], CFrame = cf * CFrame.new(side[1] + Vector3.new(0, 1.4, 0)), Color = PLOT_COLORS[i], Parent = model })
	end
	for _, z in { -half, half } do
		for _, x in { -half + 7, half - 7 } do
			part({ Name = "Rail", Size = Vector3.new(14, 2, 0.8), CFrame = cf * CFrame.new(x, 1.4, z), Color = PLOT_COLORS[i], Parent = model })
		end
	end
	-- The nest
	local nestCf = cf * CFrame.new(SPOT.nest)
	part({ Name = "NestBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 10, 10), CFrame = nestCf * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(220, 180, 90), Material = Enum.Material.Fabric, CanCollide = false, Parent = model })
	for k = 0, 11 do
		local ang = k / 12 * 2 * math.pi
		part({ Name = "Straw", Size = Vector3.new(2.6, 1.4, 1.2), CFrame = nestCf * CFrame.Angles(0, ang, 0) * CFrame.new(0, 1.2, -4.6) * CFrame.Angles(math.rad(-15), 0, 0), Color = Color3.fromRGB(235, 195, 100), Material = Enum.Material.Fabric, CanCollide = false, Parent = model })
	end
	-- The coin pot
	local potCf = cf * CFrame.new(SPOT.pot)
	part({ Name = "Pot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.4, 6, 6), CFrame = potCf * CFrame.new(0, 1.9, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(230, 160, 40), Material = Enum.Material.Metal, CanCollide = false, Parent = model })
	part({ Name = "PotRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 6.6, 6.6), CFrame = potCf * CFrame.new(0, 3.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 200, 70), Material = Enum.Material.Metal, CanCollide = false, Parent = model })
	part({ Name = "PotCoins", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 5.2, 5.2), CFrame = potCf * CFrame.new(0, 3.75, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 210, 60), Material = Enum.Material.Metal, CanCollide = false, Parent = model })
	part({ Name = "PotPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 11, 11), CFrame = potCf * CFrame.new(0, 0.35, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 225, 120), CanCollide = false, Parent = model })
	-- Upgrade pads
	local PAD_RIM = { basket = Color3.fromRGB(255, 190, 50), shoes = Color3.fromRGB(90, 170, 255), nestUp = Color3.fromRGB(255, 140, 180), eggPad = Color3.fromRGB(150, 110, 255), decoPad = Color3.fromRGB(110, 210, 130) }
	for _, name in { "basket", "shoes", "nestUp", "eggPad", "decoPad" } do
		local at = cf * CFrame.new(SPOT[name])
		part({ Name = "PadRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 7, 7), CFrame = at * CFrame.new(0, 0.42, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = PAD_RIM[name], CanCollide = false, Parent = model })
		local pad = part({ Name = "Pad_" .. name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 5.8, 5.8), CFrame = at * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 255, 255), CanCollide = false, Parent = model })
		pad:SetAttribute("Upgrade", padKind(name))
	end
	-- Four pens, one per ring, in that ring's colors, and a gold pedestal for the secret one
	for r, penCenter in SPOT.pens do
		local ring = Config.Rings[r]
		local penCf = cf * CFrame.new(penCenter)
		local w, d = Config.PenSize.X, Config.PenSize.Y
		part({ Name = "PenFloor", Size = Vector3.new(w, 0.2, d), CFrame = penCf * CFrame.new(0, 0.48, 0), Color = ring.ground, Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = model })
		for _, side in { { Vector3.new(0, 0, -d / 2), Vector3.new(w, 1.2, 0.3) }, { Vector3.new(0, 0, d / 2), Vector3.new(w, 1.2, 0.3) }, { Vector3.new(-w / 2, 0, 0), Vector3.new(0.3, 1.2, d) }, { Vector3.new(w / 2, 0, 0), Vector3.new(0.3, 1.2, d) } } do
			part({ Name = "PenFence", Size = side[2], CFrame = penCf * CFrame.new(side[1] + Vector3.new(0, 1.0, 0)), Color = ring.accent, CanCollide = false, Parent = model })
		end
	end
	part({ Name = "Pedestal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 4, 4), CFrame = cf * CFrame.new(SPOT.pedestal + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 205, 60), Material = Enum.Material.Metal, CanCollide = false, Parent = model })
	-- A big balloon in the zoo color and a sign for the name
	local balloon = part({ Name = "Balloon", Size = Vector3.new(9, 10.5, 9), CFrame = cf * CFrame.new(-20, 26, 20), Color = PLOT_COLORS[i], CanCollide = false, Parent = model })
	local bm = Instance.new("SpecialMesh")
	bm.MeshType = Enum.MeshType.Sphere
	bm.Parent = balloon
	part({ Name = "String", Size = Vector3.new(0.2, 21, 0.2), CFrame = cf * CFrame.new(-20, 10.5, 20), Color = Color3.fromRGB(255, 255, 255), CanCollide = false, Parent = model })
	-- The name sign is an arch high over the way in
	local sign = part({ Name = "Sign", Size = Vector3.new(19, 3.4, 0.8), CFrame = cf * CFrame.new(0, 11.5, -half), Color = Color3.fromRGB(255, 255, 255), CanCollide = false, Parent = model })
	for _, x in { -8.8, 8.8 } do
		part({ Name = "SignPost", Size = Vector3.new(1, 13, 1), CFrame = cf * CFrame.new(x, 6.5, -half), Color = Color3.fromRGB(255, 255, 255), Parent = model })
	end
	sign.Color = PLOT_COLORS[i]
	model.Parent = plotsFolder
	plots[i] = { index = i, cf = cf, model = model, owner = nil }
end

-- Saves
type Carried = { r: number, m: number, k: string }
type Profile = {
	v: number,
	coins: number,
	pot: number,
	hatched: number,
	up: { basket: number, shoes: number, nest: number },
	zoo: { [string]: { c: number, m: number } },
	nest: { Carried },
	day: number,
	streak: number,
	savedAt: number,
	deco: number?,
	lock: any?,
}
local function newProfile(): Profile
	return {
		v = 1,
		coins = 0,
		pot = Config.StarterCoins,
		hatched = 0,
		up = { basket = 1, shoes = 1, nest = 1 },
		zoo = {},
		nest = {},
		day = 0,
		streak = 0,
		savedAt = 0,
	}
end

local store: any = nil
pcall(function()
	store = DataStoreService:GetDataStore(Config.StoreName)
end)

type Egg = { id: number, r: number, m: number, k: string, pos: Vector3, land: number, die: number, fall: number }
type State = {
	player: Player,
	plot: Plot,
	profile: Profile,
	loaded: boolean,
	eggs: { Egg },
	carry: { Carried },
	progress: number,
	hatchTime: number,
	lastTap: number,
	pad: string?,
	padSince: number,
	padDone: boolean,
	income: number,
	nextEgg: number,
	runaway: { points: { Vector3 }, start: number, step: number, r: number }?,
	nextRunaway: number,
	onEgg: boolean,
	lastStomp: number,
	lastFull: number,
	lastPot: number,
	saving: boolean,
	lastSave: number,
	session: string,
	again: boolean,
	releaseAfter: boolean,
	lastHome: number,
	flyUntil: number,
	suspectUntil: number,
	lastPos: Vector3?,
	lastPosAt: number,
	tapWindow: number,
	tapSpent: number,
	catchOffUntil: number,
	highAt: number,
	cloudAt: number,
}
local states: { [Player]: State } = {}

local function profileKey(player: Player): string
	return "u" .. player.UserId
end

-- Saves still running, so the server waits for them before it shuts down
local pendingSaves = 0
-- Players whose leave save is still running: a quick rejoin waits for it
local leaving: { [number]: boolean } = {}

local function loadProfile(player: Player, session: string): (Profile?, boolean)
	if not store then
		return newProfile(), false
	end
	local errors = 0
	for attempt = 1, 10 do
		local seen: any = nil
		local ok = pcall(function()
			store:UpdateAsync(profileKey(player), function(old: any)
				local p = old or newProfile()
				local lock = old and old.lock
				-- Someone else holds a fresh lock: wait for their save, take it over only on the last try
				if lock and lock.id ~= session and os.time() - (lock.t or 0) < Config.LockStale and attempt < 10 then
					seen = false
					return nil
				end
				p.lock = { job = JOB, id = session, t = os.time() }
				seen = p
				return p
			end)
		end)
		if ok and seen then
			return seen, true
		end
		if not player.Parent then
			return nil, false
		end
		if not ok then
			errors += 1
			if errors >= 4 then
				break
			end
		end
		task.wait(if ok then 3 else errors)
	end
	return nil, false
end

local function deepCopy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local c = {}
	for k, v in t do
		c[k] = deepCopy(v)
	end
	return c
end

local function snapshot(s: State): Profile
	local copy = deepCopy(s.profile)
	-- Eggs being carried go into the nest, nothing is lost when leaving
	for _, c in s.carry do
		table.insert(copy.nest, deepCopy(c))
	end
	copy.savedAt = os.time()
	return copy
end

local function saveProfile(s: State, release: boolean)
	if not s.loaded or not store then
		return
	end
	if s.saving then
		-- A save is running: save again right after it, with the newest data
		s.again = true
		s.releaseAfter = s.releaseAfter or release
		return
	end
	s.saving = true
	pendingSaves += 1
	local data = snapshot(s)
	for attempt = 1, 3 do
		local ok = pcall(function()
			store:UpdateAsync(profileKey(s.player), function(old: any)
				-- Only the session that holds the lock may write
				if old and old.lock and old.lock.id ~= s.session then
					return nil
				end
				data.lock = if release then nil else { job = JOB, id = s.session, t = os.time() }
				return data
			end)
		end)
		if ok then
			break
		end
		task.wait(attempt * 2)
	end
	s.lastSave = os.clock()
	s.saving = false
	pendingSaves -= 1
	if s.again then
		s.again = false
		local rel = s.releaseAfter
		s.releaseAfter = false
		saveProfile(s, rel)
	end
end

-- Player state on the screen
local function levelOf(entry: { c: number, m: number }): number
	return math.min(entry.c, 10)
end

local function updateZoo(s: State)
	local list = {}
	local income = 0
	for _, a in Config.Animals do
		local entry = s.profile.zoo[a.id]
		if entry then
			table.insert(list, { id = a.id, l = levelOf(entry), m = entry.m })
			income += Config.income(a.id, levelOf(entry), entry.m)
		end
	end
	s.income = income
	s.plot.model:SetAttribute("Zoo", HttpService:JSONEncode(list))
	s.player:SetAttribute("Income", income)
end

local function carryText(list: { Carried }): string
	local parts = {}
	for _, c in list do
		table.insert(parts, c.r .. ":" .. c.m .. ":" .. c.k)
	end
	return table.concat(parts, ",")
end

local function updateCarry(s: State)
	s.player:SetAttribute("Carry", carryText(s.carry))
end

local function updateNest(s: State)
	local list = {}
	for _, c in s.profile.nest do
		table.insert(list, { r = c.r, m = c.m, k = c.k })
	end
	s.plot.model:SetAttribute("Nest", HttpService:JSONEncode(list))
	s.plot.model:SetAttribute("NestProgress", s.progress)
	s.plot.model:SetAttribute("NestTime", s.hatchTime)
	s.plot.model:SetAttribute("NestAt", now())
end

local function ringsOpen(p: Profile): number
	local open = 1
	for i, ring in Config.Rings do
		if p.hatched >= ring.gate then
			open = math.max(open, i)
		end
	end
	return open
end

-- Recent egg pad buys make the next one dearer; the extra fades over a minute
local eggBuys: { [number]: { n: number, at: number } } = {}
-- Zoo decorations, one more for each level of the 🎪 pad
local DECO_SPOTS = { Vector3.new(-19, 0, -8), Vector3.new(19, 0, -19), Vector3.new(-19, 0, 13), Vector3.new(20, 0, 20), Vector3.new(-9.5, 0, 20),
	Vector3.new(6, 0, -18), Vector3.new(19, 0, -8), Vector3.new(-19, 0, 3), Vector3.new(6, 0, 20.5), Vector3.new(-6, 0, -18) }
local function buildDeco(plot: Plot, level: number)
	local old = plot.model:FindFirstChild("Deco")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "Deco"
	f.Parent = plot.model
	local colors = { Color3.fromRGB(255, 120, 160), Color3.fromRGB(255, 210, 70), Color3.fromRGB(110, 200, 255), Color3.fromRGB(150, 230, 120), Color3.fromRGB(190, 140, 255) }
	for i = 1, math.min(level, #DECO_SPOTS) do
		local at = plot.cf * CFrame.new(DECO_SPOTS[i])
		local c = colors[(i - 1) % #colors + 1]
		local kind = (i - 1) % 5
		if kind == 0 then
			-- A round tree with fruit
			part({ Name = "DecoTrunk", Size = Vector3.new(1.2, 5, 1.2), CFrame = at * CFrame.new(0, 2.5, 0), Color = Color3.fromRGB(140, 95, 60), Parent = f })
			blob("DecoLeaves", Vector3.new(5.5, 5, 5.5), at * CFrame.new(0, 6.5, 0), Color3.fromRGB(90, 190, 80), f, Enum.Material.Grass)
			for k = 0, 4 do
				part({ Name = "Fruit", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.8, CFrame = at * CFrame.new(math.cos(k * 1.3) * 2.4, 6 + (k % 2), math.sin(k * 1.3) * 2.4), Color = c, CanCollide = false, Parent = f })
			end
		elseif kind == 1 then
			-- A little fountain
			part({ Name = "DecoBowl", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 5, 5), CFrame = at * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(235, 235, 245), Parent = f })
			part({ Name = "DecoWater", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 4.2, 4.2), CFrame = at * CFrame.new(0, 1.35, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 190, 240), Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false, Parent = f })
			blob("DecoTop", Vector3.new(1.6, 2.4, 1.6), at * CFrame.new(0, 2.6, 0), c, f)
		elseif kind == 2 then
			-- A slide
			part({ Name = "DecoLadder", Size = Vector3.new(2, 5, 0.4), CFrame = at * CFrame.new(0, 2.5, 1.5), Color = c, Parent = f })
			part({ Class = "WedgePart", Name = "DecoSlide", Size = Vector3.new(2, 5, 5), CFrame = at * CFrame.new(0, 2.5, -1) * CFrame.Angles(0, math.pi, 0), Color = Color3.fromRGB(255, 220, 80), Parent = f })
		elseif kind == 3 then
			-- A balloon bunch
			for k = 0, 4 do
				local b = blob("DecoBalloon", Vector3.new(1.8, 2.2, 1.8), at * CFrame.new(math.cos(k * 1.26) * 1.2, 7 + (k % 2), math.sin(k * 1.26) * 1.2), colors[k + 1], f)
				b.CanCollide = false
			end
			part({ Name = "DecoString", Size = Vector3.new(0.15, 6.5, 0.15), CFrame = at * CFrame.new(0, 3.2, 0), Color = Color3.fromRGB(255, 255, 255), CanCollide = false, Parent = f })
		else
			-- A golden egg statue
			part({ Name = "DecoBase", Size = Vector3.new(3, 1, 3), CFrame = at * CFrame.new(0, 0.5, 0), Color = Color3.fromRGB(255, 255, 255), Parent = f })
			blob("DecoEgg", Vector3.new(2.6, 3.4, 2.6), at * CFrame.new(0, 2.7, 0), Color3.fromRGB(255, 205, 60), f, Enum.Material.Metal)
		end
	end
end

local function decoPrice(p: Profile): number?
	return Config.DecoPrices[(p.deco or 0) + 1]
end

local function eggPrice(p: Profile, player: Player?): number
	local base = Config.Rings[ringsOpen(p)].income * Config.EggPrice
	local b = player and eggBuys[player.UserId]
	if not b then
		return base
	end
	local n = math.max(0, b.n - (os.clock() - b.at) / 60)
	return math.floor(base * 1.5 ^ n)
end

local function updateStats(s: State)
	local p = s.profile
	local player = s.player
	player:SetAttribute("Coins", math.floor(p.coins))
	player:SetAttribute("Hatched", p.hatched)
	player:SetAttribute("Basket", p.up.basket)
	player:SetAttribute("Shoes", p.up.shoes)
	player:SetAttribute("NestLevel", p.up.nest)
	player:SetAttribute("Rings", ringsOpen(p))
	player:SetAttribute("EggPrice", eggPrice(p, player))
	player:SetAttribute("DecoPrice", decoPrice(p) or 0)
	player:SetAttribute("Streak", p.streak)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local coins = stats:FindFirstChild("💰") :: IntValue?
		local hatched = stats:FindFirstChild("🐣") :: IntValue?
		if coins then
			coins.Value = math.floor(p.coins)
		end
		if hatched then
			hatched.Value = p.hatched
		end
	end
end

local function basketSize(p: Profile): number
	return Config.Upgrades.basket.values[p.up.basket]
end

local function walkSpeed(p: Profile): number
	return Config.Upgrades.shoes.values[p.up.shoes]
end

local function hatchSeconds(p: Profile): number
	return Config.Upgrades.nest.values[p.up.nest]
end

local function applySpeed(s: State)
	local character = s.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = walkSpeed(s.profile)
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Eggs
local nextEggId = 0
local function eggMessage(e: Egg)
	return { id = e.id, r = e.r, m = e.m, k = e.k, x = e.pos.X, y = e.pos.Y, z = e.pos.Z, land = e.land, die = e.die, fall = e.fall }
end

local function freeSpot(ringIndex: number, near: Vector3?, margin: number?): Vector3?
	local ring = Config.Rings[ringIndex]
	for _ = 1, 30 do
		local r, a
		if near and rng:NextNumber() < 0.75 then
			-- Close to the player so they see eggs falling around them
			local ang = rng:NextNumber(0, 2 * math.pi)
			local dist = rng:NextNumber(10, 40)
			local p = flat(near) + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist)
			r = p.Magnitude
			a = math.atan2(p.Z, p.X)
		else
			r = rng:NextNumber(ring.inner + 6, ring.outer - 6)
			a = rng:NextNumber(0, 2 * math.pi)
		end
		if r > ring.inner + 5 and r < ring.outer - 5 then
			local pos = Vector3.new(math.cos(a) * r, groundY(r), math.sin(a) * r)
			local ok = true
			for _, b in blocked do
				if (b.pos - flat(pos)).Magnitude < b.r then
					ok = false
					break
				end
			end
			for _, g in GATE_ANGLES do
				local dir = Vector3.new(math.cos(g), 0, math.sin(g))
				if (dir * ring.outer - flat(pos)).Magnitude < 18 or (dir * ring.inner - flat(pos)).Magnitude < 18 then
					ok = false
				end
			end
			for _, pad in pads:GetChildren() do
				if (flat((pad :: BasePart).Position) - flat(pos)).Magnitude < 10 then
					ok = false
				end
			end
			if margin and (r < ring.inner + margin or r > ring.outer - margin) then
				ok = false
			end
			if ok then
				return pos
			end
		end
	end
	return nil
end

local function weatherMutation(): number
	local w = workspace:GetAttribute("Weather")
	if w and rng:NextNumber() < Config.WeatherMutationChance then
		return if w == "rainbow" then 2 else 1
	end
	return 0
end

local function addEgg(s: State, ringIndex: number, pos: Vector3, fall: number, kind: string?, mutation: number?)
	nextEggId += 1
	local t = now()
	local e: Egg = { id = nextEggId, r = ringIndex, m = mutation or weatherMutation(), k = kind or "egg", pos = pos, land = t + fall, die = t + fall + Config.EggLife, fall = fall }
	table.insert(s.eggs, e)
	event:FireClient(s.player, "egg", eggMessage(e))
end

local function spawnEgg(s: State)
	local open = ringsOpen(s.profile)
	-- The newest ring gets the most eggs, older rings still get some
	local ringIndex = open
	if open > 1 and rng:NextNumber() > 0.45 then
		ringIndex = rng:NextInteger(1, open - 1)
	end
	local root = rootOf(s.player)
	local near: Vector3? = nil
	if root and flat(root.Position).Magnitude < Config.Rings[1].inner then
		-- At home: eggs fall on the meadow just outside your own zoo
		local out = flat(s.plot.cf.Position).Unit
		near = out * (Config.Rings[1].inner + 25)
		ringIndex = if rng:NextNumber() < 0.7 then 1 else ringIndex
	end
	if root then
		local r = flat(root.Position).Magnitude
		for i, ring in Config.Rings do
			if r >= ring.inner and r < ring.outer and i <= open then
				ringIndex = i
				near = root.Position
			end
		end
	end
	local pos = freeSpot(ringIndex, near)
	if pos then
		addEgg(s, ringIndex, pos, Config.EggFallTime + rng:NextNumber(0, 0.6))
	end
end

local function removeEgg(s: State, index: number, how: string)
	local e = table.remove(s.eggs, index)
	if e then
		event:FireClient(s.player, "gone", e.id, how)
	end
end

-- Hatching
local function pickAnimal(ringIndex: number, minRarity: number): string
	local total = 0
	local pool = {}
	for _, a in Config.Animals do
		if a.ring == ringIndex and a.rarity <= 4 and a.rarity >= minRarity then
			local w = Config.Rarity[a.rarity].odds
			total += w
			table.insert(pool, { a = a, w = w })
		end
	end
	local roll = rng:NextNumber(0, total)
	for _, it in pool do
		roll -= it.w
		if roll <= 0 then
			return it.a.id
		end
	end
	return pool[#pool].a.id
end

-- An animal from the open rings the player does not have yet, or nil
local function missingAnimal(p: Profile): string?
	local open = ringsOpen(p)
	for _, a in Config.Animals do
		if a.ring <= open and a.rarity <= 4 and not p.zoo[a.id] then
			return a.id
		end
	end
	return nil
end

local function broadcastRare(s: State, id: string, mutation: number)
	local a = Config.AnimalById[id]
	if a.rarity >= 4 or mutation == 2 then
		event:FireAllClients("rare", s.player.UserId, s.player.DisplayName, id, mutation)
	end
end

local function hatch(s: State)
	local p = s.profile
	local egg = table.remove(p.nest, 1)
	if not egg then
		return
	end
	local id
	if egg.k == "pianka" then
		id = "Pianka"
	elseif p.hatched == 0 then
		id = "Chick"
	elseif (egg.k == "gift" or egg.k == "gift7") and missingAnimal(p) then
		id = missingAnimal(p) :: string
	elseif egg.k == "big3" or egg.k == "big2" or egg.k == "gift7" then
		id = pickAnimal(egg.r, 4)
	elseif egg.k == "big1" then
		id = pickAnimal(egg.r, 3)
	else
		id = pickAnimal(egg.r, 1)
	end
	local entry = p.zoo[id]
	local isNew = entry == nil
	if not entry then
		entry = { c = 0, m = 0 }
		p.zoo[id] = entry
	end
	entry.c += 1
	entry.m = math.max(entry.m, egg.m)
	local before = ringsOpen(p)
	p.hatched += 1
	s.progress = 0
	s.hatchTime = hatchSeconds(p)
	updateZoo(s)
	updateNest(s)
	updateStats(s)
	event:FireAllClients("hatch", s.plot.index, id, egg.m, levelOf(entry), isNew)
	broadcastRare(s, id, egg.m)
	local after = ringsOpen(p)
	if after > before then
		event:FireClient(s.player, "gate", after)
	end
end

local function toNest(s: State, eggs: { Carried })
	if #eggs == 0 then
		return
	end
	local wasEmpty = #s.profile.nest == 0
	for _, c in eggs do
		table.insert(s.profile.nest, c)
	end
	if wasEmpty then
		s.progress = 0
		s.hatchTime = if s.profile.hatched == 0 then Config.FirstHatchTime else hatchSeconds(s.profile)
	end
	updateNest(s)
end

-- Weather and the show clock
local showStart = now()
workspace:SetAttribute("ShowStart", showStart)
workspace:SetAttribute("ShowCycle", Config.ShowCycle)

local function setWeather(kind: string?, length: number)
	workspace:SetAttribute("Weather", kind)
	workspace:SetAttribute("WeatherUntil", if kind then now() + length else 0)
	if kind then
		task.delay(length, function()
			if workspace:GetAttribute("Weather") == kind then
				workspace:SetAttribute("Weather", nil)
			end
		end)
	end
end

-- Big Egg: it falls, lands, and players stomp it open together
type Big = { pos: Vector3, ring: number, land: number, ends: number, stomps: number, who: { [Player]: number } }
local big: Big? = nil
local stomp: (s: any) -> ()

local function lowestOpenRing(): number
	local low = #Config.Rings
	local any = false
	for _, s in states do
		if s.loaded or not store then
			low = math.min(low, ringsOpen(s.profile))
			any = true
		end
	end
	return if any then low else 1
end

local function finishBig()
	local b = big
	if not b then
		return
	end
	big = nil
	local count = 0
	for _ in b.who do
		count += 1
	end
	local tier = math.min(count, 3)
	workspace:SetAttribute("BigEgg", nil)
	event:FireAllClients("bigcrack", b.pos, tier)
	for player, s in states do
		local root = rootOf(player)
		local near = root ~= nil and (flat(root.Position) - flat(b.pos)).Magnitude < 40
		if b.who[player] then
			toNest(s, { { r = ringsOpen(s.profile), m = if tier >= 3 then 1 else 0, k = "big" .. tier } })
			event:FireClient(player, "bigprize", tier, b.ring)
		elseif near then
			toNest(s, { { r = ringsOpen(s.profile), m = 0, k = "big1" } })
			event:FireClient(player, "bigprize", 1, b.ring)
		elseif tier > 0 then
			toNest(s, { { r = ringsOpen(s.profile), m = 0, k = "egg" } })
			event:FireClient(player, "bigprize", 0, b.ring)
		end
	end
end

local function startBig()
	if big then
		return
	end
	local ring = lowestOpenRing()
	local pos: Vector3? = nil
	for _ = 1, 10 do
		pos = freeSpot(ring, nil, 30)
		if pos then
			break
		end
	end
	if not pos then
		return
	end
	local t = now()
	big = { pos = pos, ring = ring, land = t + 3, ends = t + 3 + Config.BigEggTime, stomps = 0, who = {} }
	workspace:SetAttribute("BigEgg", pos)
	workspace:SetAttribute("BigEggLand", t + 3)
	workspace:SetAttribute("BigEggEnds", t + 3 + Config.BigEggTime)
	workspace:SetAttribute("BigEggStomps", 0)
	workspace:SetAttribute("BigEggPlayers", 0)
	workspace:SetAttribute("BigEggGoal", Config.BigEggGoal)
	workspace:SetAttribute("BigEggRing", ring)
	task.delay(3 + Config.BigEggTime, finishBig)
end

-- Pianka runs around a ring, leaving paw prints. Touch her for the secret egg
local pianka: { start: number, r: number, a: number, dir: number, caught: { [Player]: boolean } }? = nil

local function startPianka()
	local ring = Config.Rings[lowestOpenRing()]
	local r = (ring.inner + ring.outer) / 2
	-- Start near whoever is out on the island so she is easy to find
	local a = rng:NextNumber(0, 2 * math.pi)
	for _, s in states do
		local root = rootOf(s.player)
		if root and flat(root.Position).Magnitude > Config.HomeRadius then
			a = math.atan2(root.Position.Z, root.Position.X) + 0.4
			break
		end
	end
	local dir = if rng:NextNumber() < 0.5 then 1 else -1
	pianka = { start = now(), r = r, a = a, dir = dir, caught = {} }
	workspace:SetAttribute("Pianka", Vector3.new(r, a, dir))
	workspace:SetAttribute("PiankaStart", now())
	task.delay(Config.PiankaTime, function()
		pianka = nil
		workspace:SetAttribute("Pianka", nil)
	end)
end

task.spawn(function()
	local last = 0
	while true do
		task.wait(1)
		local t = (now() - showStart) % Config.ShowCycle
		for _, show in Config.Show do
			local crossed = if t >= last then (show.at > last and show.at <= t) else (show.at > last or show.at <= t)
			if crossed then
				if show.kind == "weather" then
					setWeather(show.weather, show.length)
				elseif show.kind == "bigegg" then
					startBig()
				elseif show.kind == "pianka" then
					startPianka()
				end
			end
		end
		last = t
	end
end)

-- Runaway golden egg: it hops away from you, catch it for a sure golden egg
local function startRunaway(s: State, root: BasePart)
	local open = ringsOpen(s.profile)
	local maxR = Config.Rings[open].outer - 8
	local minR = Config.Rings[1].inner + 8
	local here = flat(root.Position)
	local dir = rng:NextUnitVector()
	dir = Vector3.new(dir.X, 0, dir.Z)
	if dir.Magnitude < 0.1 then
		dir = Vector3.new(1, 0, 0)
	end
	dir = dir.Unit
	local p = here + dir * 22
	local points = {}
	local speed = walkSpeed(s.profile) * 0.7
	local step = 1
	for _ = 1, math.ceil(Config.RunawayTime / step) + 1 do
		local r = p.Magnitude
		if r > maxR or r < minR then
			p = p.Unit * math.clamp(r, minR, maxR)
		end
		table.insert(points, Vector3.new(p.X, groundY(p.Magnitude), p.Z))
		local away = (p - here)
		away = if away.Magnitude > 0.1 then away.Unit else dir
		local turn = rng:NextNumber(-0.9, 0.9)
		local c, sn = math.cos(turn), math.sin(turn)
		local d = Vector3.new(away.X * c - away.Z * sn, 0, away.X * sn + away.Z * c)
		p += d * speed * step
	end
	s.runaway = { points = points, start = now(), step = step, r = 0 }
	local list = {}
	for _, v in points do
		table.insert(list, { v.X, v.Y, v.Z })
	end
	event:FireClient(s.player, "runaway", list, now(), step)
end

local function runawayAt(rw: { points: { Vector3 }, start: number, step: number }, t: number): Vector3?
	local k = (t - rw.start) / rw.step
	if k < 0 or k >= #rw.points - 1 then
		return nil
	end
	local i = math.floor(k)
	local f = k - i
	return rw.points[i + 1]:Lerp(rw.points[i + 2], f)
end

-- Players
local retryLoad: (s: any) -> ()
local function freePlot(): Plot?
	for _, p in plots do
		if not p.owner then
			return p
		end
	end
	return nil
end

local function dailyGift(s: State)
	local today = os.time() // 86400
	local p = s.profile
	if p.day == today then
		return
	end
	p.streak = if p.day == today - 1 then p.streak + 1 else 1
	p.day = today
	local seventh = p.streak % 7 == 0
	toNest(s, { { r = ringsOpen(p), m = 0, k = if seventh then "gift7" else "gift" } })
	event:FireClient(s.player, "daily", p.streak)
end

local function dropStarters(s: State)
	for i, x in { -5, 0, 5 } do
		local at = s.plot.cf * CFrame.new(x, 0, -Config.PlotSize / 2 - 9 - (if i == 2 then 4 else 0))
		addEgg(s, 1, Vector3.new(at.X, GROUND_Y[1], at.Z), 0, "egg", 0)
	end
end

local function sendHome(s: State)
	s.flyUntil = os.clock() + 2
	local character = s.player.Character
	if character then
		local cf = s.plot.cf * CFrame.new(SPOT.spawn + Vector3.new(0, 3.5, 0))
		character:PivotTo(CFrame.lookAt(cf.Position, (s.plot.cf * CFrame.new(SPOT.spawn + Vector3.new(0, 3.5, -10))).Position))
	end
end

local function onCharacter(s: State, character: Model)
	task.defer(function()
		if states[s.player] ~= s then
			return
		end
		sendHome(s)
		applySpeed(s)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.JumpPower = 50
			humanoid.UseJumpPower = true
		end
	end)
end

-- Saves were down at join: try again every minute, then add what was done meanwhile
retryLoad = function(s: State)
	event:FireClient(s.player, "nosave")
	while states[s.player] == s and not s.loaded do
		task.wait(60)
		if states[s.player] ~= s then
			return
		end
		local stored, ok = loadProfile(s.player, s.session)
		if ok and stored and states[s.player] ~= s then
			-- Left while we loaded: give the lock back
			pcall(function()
				store:UpdateAsync(profileKey(s.player), function(old: any)
					if old and old.lock and old.lock.id == s.session then
						old.lock = nil
						return old
					end
					return nil
				end)
			end)
			return
		elseif ok and stored then
			local temp = s.profile
			stored.coins += temp.coins
			stored.deco = math.max(stored.deco or 0, temp.deco or 0)
			stored.pot += temp.pot
			stored.hatched += temp.hatched
			for k, v in temp.up do
				(stored.up :: any)[k] = math.max((stored.up :: any)[k] or 1, v)
			end
			for id, e in temp.zoo do
				local have = stored.zoo[id]
				stored.zoo[id] = if have then { c = have.c + e.c, m = math.max(have.m, e.m) } else e
			end
			for _, c in temp.nest do
				table.insert(stored.nest, c)
			end
			s.profile = stored
			s.loaded = true
			buildDeco(s.plot, stored.deco or 0)
			updateZoo(s)
			updateNest(s)
			updateStats(s)
			applySpeed(s)
			event:FireClient(s.player, "saved")
		end
	end
end

local function onPlayer(player: Player)
	local plot = freePlot()
	local waited = 0
	while not plot and waited < 10 and player.Parent do
		task.wait(0.5)
		waited += 0.5
		plot = freePlot()
	end
	if not player.Parent then
		return
	end
	if not plot then
		player:Kick("This island is full, please try another one")
		return
	end
	if states[player] then
		return
	end
	plot.owner = player
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "💰"
	coins.Parent = stats
	local hatched = Instance.new("IntValue")
	hatched.Name = "🐣"
	hatched.Parent = stats
	stats.Parent = player
	local s: State = {
		player = player,
		plot = plot,
		profile = newProfile(),
		loaded = false,
		eggs = {},
		carry = {},
		progress = 0,
		hatchTime = Config.FirstHatchTime,
		lastTap = 0,
		pad = nil,
		padSince = 0,
		padDone = false,
		income = 0,
		nextEgg = 0,
		runaway = nil,
		nextRunaway = os.clock() + Config.RunawayEvery,
		onEgg = false,
		lastStomp = 0,
		lastFull = 0,
		lastPot = 0,
		saving = false,
		lastSave = os.clock(),
		session = HttpService:GenerateGUID(false),
		again = false,
		releaseAfter = false,
		lastHome = 0,
		flyUntil = os.clock() + 5,
		suspectUntil = 0,
		lastPos = nil,
		lastPosAt = 0,
		tapWindow = os.clock(),
		tapSpent = Config.TapBucket,
		catchOffUntil = 0,
		highAt = 0,
		cloudAt = -10,
	}
	states[player] = s
	player:SetAttribute("Plot", plot.index)
	plot.model:SetAttribute("Owner", player.UserId)
	plot.model:SetAttribute("OwnerName", player.DisplayName)
	player.CharacterAdded:Connect(function(character)
		onCharacter(s, character)
	end)
	if player.Character then
		onCharacter(s, player.Character)
	end
	local start = os.clock()
	while leaving[player.UserId] and os.clock() - start < 15 do
		task.wait(0.25)
	end
	local profile, ok = loadProfile(player, s.session)
	if states[player] ~= s then
		-- Left while loading: give the lock back
		if ok and store then
			pcall(function()
				store:UpdateAsync(profileKey(player), function(old: any)
					if old and old.lock and old.lock.id == s.session then
						old.lock = nil
						return old
					end
					return nil
				end)
			end)
		end
		return
	end
	s.profile = profile or newProfile()
	s.loaded = ok
	if not ok and store then
		task.spawn(retryLoad, s)
	end
	local p = s.profile
	p.up = p.up or { basket = 1, shoes = 1, nest = 1 }
	p.zoo = p.zoo or {}
	p.nest = p.nest or {}
	-- Coins earned while away, up to a few hours
	updateZoo(s)
	if p.savedAt and p.savedAt > 0 then
		local away = math.clamp(os.time() - p.savedAt, 0, Config.OfflineHours * 3600)
		if away > 60 and s.income > 0 then
			p.pot += s.income * away
			event:FireClient(player, "welcome", math.floor(s.income * away))
		end
	end
	s.hatchTime = if p.hatched == 0 then Config.FirstHatchTime else hatchSeconds(p)
	buildDeco(plot, p.deco or 0)
	updateNest(s)
	updateCarry(s)
	updateStats(s)
	applySpeed(s)
	-- A new zoo: three eggs wait just outside the gate
	if p.hatched == 0 and #p.nest == 0 then
		dropStarters(s)
		event:FireClient(player, "tutorial", true)
	else
		dailyGift(s)
	end
	player:SetAttribute("Ready", true)
end

local function onLeave(player: Player)
	local s = states[player]
	if not s then
		return
	end
	states[player] = nil
	s.plot.owner = nil
	local m = s.plot.model
	m:SetAttribute("Owner", 0)
	m:SetAttribute("OwnerName", nil)
	m:SetAttribute("Zoo", "[]")
	m:SetAttribute("Nest", "[]")
	m:SetAttribute("Pot", 0)
	m:SetAttribute("NestProgress", 0)
	local deco = m:FindFirstChild("Deco")
	if deco then
		deco:Destroy()
	end
	if big then
		big.who[player] = nil
	end
	leaving[player.UserId] = true
	saveProfile(s, true)
	local waited = os.clock()
	while (s.saving or s.again) and os.clock() - waited < 30 do
		task.wait(0.2)
	end
	leaving[player.UserId] = nil
end

Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(onLeave)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

game:BindToClose(function()
	local left = 0
	for _, s in states do
		left += 1
		task.spawn(function()
			saveProfile(s, true)
			left -= 1
		end)
	end
	local start = os.clock()
	while (left > 0 or pendingSaves > 0) and os.clock() - start < 25 do
		task.wait(0.2)
	end
end)

-- A bounce on the Big Egg, told by the player's game; the server checks it is real
stomp = function(s: State)
	local b = big
	local root = rootOf(s.player)
	local clock = os.clock()
	if not b or not root or now() < b.land or clock - s.lastStomp < Config.BigEggStompGap then
		return
	end
	if clock < s.suspectUntil or clock - s.highAt > 1 then
		return
	end
	if (flat(b.pos) - flat(root.Position)).Magnitude > 10 or root.Position.Y > b.pos.Y + 40 then
		return
	end
	s.lastStomp = clock
	b.stomps += 1
	local first = b.who[s.player] == nil
	b.who[s.player] = (b.who[s.player] or 0) + 1
	local count = 0
	for _ in b.who do
		count += 1
	end
	local goal = Config.BigEggGoal + Config.BigEggGoalPerPlayer * (count - 1)
	workspace:SetAttribute("BigEggStomps", b.stomps)
	workspace:SetAttribute("BigEggPlayers", count)
	workspace:SetAttribute("BigEggGoal", goal)
	event:FireAllClients("stomp", s.player.UserId, b.stomps, first)
	if b.stomps >= goal then
		finishBig()
	end
end

-- Taps on the egg in the nest and the Home button
event.OnServerEvent:Connect(function(player: Player, kind: any, ...)
	local s = states[player]
	if not s then
		return
	end
	if kind == "tap" then
		local t = os.clock()
		if t - s.lastTap < Config.TapCooldown or #s.profile.nest == 0 then
			return
		end
		-- A small bucket of tap power that refills slowly: steady taps help, mashing does not help more
		s.tapSpent = math.min(Config.TapBucket, s.tapSpent + (t - s.tapWindow) * Config.TapPerSecond)
		s.tapWindow = t
		local add = 1 / Config.TapsToHatch
		if s.tapSpent < add then
			return
		end
		s.tapSpent -= add
		local root = rootOf(player)
		local nestPos = (s.plot.cf * CFrame.new(SPOT.nest)).Position
		if not root or (flat(root.Position) - flat(nestPos)).Magnitude > 16 then
			return
		end
		s.lastTap = t
		s.progress += add
		s.plot.model:SetAttribute("NestProgress", math.min(1, s.progress))
		s.plot.model:SetAttribute("NestAt", now())
	elseif kind == "bounce" then
		stomp(s)
	elseif kind == "fly" then
		-- The client flies the player home in an arc: allow the big move
		local t = os.clock()
		if t - s.lastHome > 3 then
			s.lastHome = t
			s.flyUntil = t + 4
			s.suspectUntil = 0
			-- No catching while flying, so asking to fly gives no advantage
			s.catchOffUntil = t + 4
		end
	end
end)

-- The main loop: pickups, nest, pot, pads, Big Egg, runaway and Pianka
local function tryBuy(s: State, upgrade: string)
	local p = s.profile
	if upgrade == "deco" then
		local price = decoPrice(p)
		if not price then
			event:FireClient(s.player, "buy", upgrade, false, true)
			return
		end
		if p.coins < price then
			event:FireClient(s.player, "buy", upgrade, false, false)
			return
		end
		p.coins -= price
		p.deco = (p.deco or 0) + 1
		buildDeco(s.plot, p.deco)
		updateStats(s)
		event:FireClient(s.player, "buy", upgrade, true, false)
		local spot = DECO_SPOTS[math.min(p.deco, #DECO_SPOTS)]
		event:FireClient(s.player, "deco", (s.plot.cf * CFrame.new(spot)).Position)
		return
	end
	if upgrade == "egg" then
		local price = eggPrice(p, s.player)
		if p.coins < price then
			event:FireClient(s.player, "buy", upgrade, false, false)
			return
		end
		p.coins -= price
		local b = eggBuys[s.player.UserId]
		local n = if b then math.max(0, b.n - (os.clock() - b.at) / 60) else 0
		eggBuys[s.player.UserId] = { n = n + 1, at = os.clock() }
		toNest(s, { { r = ringsOpen(p), m = 0, k = "egg" } })
		updateStats(s)
		event:FireClient(s.player, "buy", upgrade, true, false)
		-- Stay on the pad to buy another, while you can afford it
		s.padDone = p.coins < eggPrice(p, s.player)
		s.padSince = os.clock()
		return
	end
	local info = Config.Upgrades[upgrade]
	local level = (p.up :: any)[upgrade] :: number
	local price = info.prices[level]
	if not price then
		event:FireClient(s.player, "buy", upgrade, false, true)
		return
	end
	if p.coins < price then
		event:FireClient(s.player, "buy", upgrade, false, false)
		return
	end
	p.coins -= price;
	(p.up :: any)[upgrade] = level + 1
	updateStats(s)
	applySpeed(s)
	if upgrade == "nest" and #p.nest > 0 then
		s.hatchTime = math.min(s.hatchTime, hatchSeconds(p))
		updateNest(s)
	end
	event:FireClient(s.player, "buy", upgrade, true, false)
end

local accrue = 0
RunService.Heartbeat:Connect(function(dt: number)
	local t = now()
	local clock = os.clock()
	accrue += dt
	local tick = accrue >= 1
	if tick then
		accrue -= 1
	end
	for player, s in states do
		local p = s.profile
		-- Coins flow into the pot every second
		if tick and s.income > 0 then
			p.pot += s.income
			s.plot.model:SetAttribute("Pot", math.floor(p.pot))
		end
		if tick and eggBuys[player.UserId] then
			player:SetAttribute("EggPrice", eggPrice(p, player))
		end
		-- The egg in the nest hatches when its time is up or it was tapped enough
		if #p.nest > 0 then
			s.progress += dt / math.max(0.2, s.hatchTime)
			if s.progress >= 1 then
				hatch(s)
			end
		end
		-- Eggs that waited too long fade away, new ones fall
		for i = #s.eggs, 1, -1 do
			if t > s.eggs[i].die then
				removeEgg(s, i, "expired")
			end
		end
		-- When all eggs are far away, the farthest one makes room for a near one
		if clock >= s.nextEgg and #s.eggs >= Config.EggsAlive then
			local r0 = rootOf(player)
			if r0 then
				local far, farD = 0, 100
				for i, e in s.eggs do
					local d = (flat(e.pos) - flat(r0.Position)).Magnitude
					if d > farD and e.land < t then
						far, farD = i, d
					end
				end
				if far > 0 then
					removeEgg(s, far, "expired")
				end
			end
		end
		if clock >= s.nextEgg and #s.eggs < Config.EggsAlive and player:GetAttribute("Ready") then
			s.nextEgg = clock + Config.EggSpawnEvery
			if p.hatched > 0 or #p.nest > 0 or #s.carry > 0 then
				spawnEgg(s)
			elseif #s.eggs == 0 then
				dropStarters(s)
			end
		end
		if clock - s.lastSave > Config.AutosaveEvery then
			s.lastSave = clock
			task.spawn(saveProfile, s, false)
		end
		local root = rootOf(player)
		if not root then
			continue
		end
		local pos = root.Position
		local here = flat(pos)
		if Config.SpeedCheck then
			local lp = s.lastPos
			local moved = if lp then (here - flat(lp)).Magnitude else 0
			if lp and clock > s.flyUntil then
				local limit = walkSpeed(p) * 1.6 * math.min(clock - s.lastPosAt, 1) + 3
				if moved > limit then
					s.suspectUntil = clock + 2
				end
			end
			-- Only real moves count, so a short network stall does not look like a jump
			if not lp or clock <= s.flyUntil or clock - s.lastPosAt >= 0.5 then
				s.lastPos = pos
				s.lastPosAt = clock
			end
			if clock < s.suspectUntil then
				continue
			end
		end
		-- Near a candy cloud: the next few seconds up high count as a sky catch
		for _, cloud in cloudList do
			if (flat(cloud.Position) - here).Magnitude < 6 and pos.Y < cloud.Position.Y + 40 then
				s.cloudAt = clock
				break
			end
		end
		-- Catch eggs
		local cap = basketSize(p)
		local catching = clock >= s.catchOffUntil
		for i = (if catching then #s.eggs else 0), 1, -1 do
			local e = s.eggs[i]
			if #s.carry >= cap then
				if (flat(e.pos) - here).Magnitude < Config.EggReach and t >= e.land and clock - s.lastFull > 2 then
					s.lastFull = clock
					event:FireClient(player, "full")
				end
				continue
			end
			local eggY = e.pos.Y
			if t < e.land and e.fall > 0 then
				local k = math.clamp((e.land - t) / e.fall, 0, 1)
				eggY += Config.EggFallHeight * k * k
			end
			local sky = clock - s.cloudAt < 2.5 and t < e.land and pos.Y - e.pos.Y > 14 and math.abs(pos.Y - eggY) < 6 and (flat(e.pos) - here).Magnitude < Config.EggReach + 1.5
			if sky or (t >= e.land - Config.AirCatchWindow and (flat(e.pos) - here).Magnitude < Config.EggReach and pos.Y - e.pos.Y < 9) then
				local air = sky or (e.fall > 0 and t < e.land + 0.15)
				local m = e.m
				if air and m == 0 and rng:NextNumber() < (if sky then Config.SkyCatchGoldenChance else Config.AirCatchGoldenChance) then
					m = 1
				end
				table.insert(s.carry, { r = e.r, m = m, k = e.k })
				removeEgg(s, i, if air and m == 1 then "airgold" elseif air then "air" else "caught")
				updateCarry(s)
			end
		end
		local plotCf = s.plot.cf
		local localPos = plotCf:PointToObjectSpace(pos)
		local inPlot = math.abs(localPos.X) < Config.PlotSize / 2 + 1 and math.abs(localPos.Z) < Config.PlotSize / 2 + 1 and localPos.Y < 12
		if inPlot then
			-- Drop eggs into the nest
			if #s.carry > 0 and (Vector3.new(localPos.X, 0, localPos.Z) - SPOT.nest).Magnitude < 5.5 then
				local eggs = s.carry
				s.carry = {}
				toNest(s, eggs)
				updateCarry(s)
				event:FireClient(player, "nested", #eggs)
			end
			-- Collect the pot
			local potWait = clock - s.lastPot
			if p.pot >= 1 and (p.pot >= 5 and potWait > 1 or potWait > 2.5) and (Vector3.new(localPos.X, 0, localPos.Z) - SPOT.pot).Magnitude < Config.PotReach then
				s.lastPot = clock
				local amount = math.floor(p.pot)
				p.pot -= amount
				p.coins += amount
				s.plot.model:SetAttribute("Pot", 0)
				updateStats(s)
				event:FireClient(player, "shower", amount)
			end
			-- Upgrade pads: stand still on one for a moment
			local onPad: string? = nil
			for _, name in { "basket", "shoes", "nestUp", "eggPad", "decoPad" } do
				local spot = SPOT[name]
				if math.abs(localPos.X - spot.X) < 3.6 and math.abs(localPos.Z - spot.Z) < 3.6 then
					onPad = padKind(name)
				end
			end
			if onPad ~= s.pad then
				s.pad = onPad
				s.padSince = clock
				s.padDone = false
			elseif onPad and not s.padDone and clock - s.padSince >= Config.PadHold then
				s.padDone = true
				tryBuy(s, onPad)
			end
		else
			s.pad = nil
		end

		-- Up high over the Big Egg: a bounce from here counts
		local bb = big
		if bb and (flat(bb.pos) - here).Magnitude < 10 and pos.Y > bb.pos.Y + 6 then
			s.highAt = clock
		end
		-- The runaway egg
		local rw = s.runaway
		if rw and catching then
			local at = runawayAt(rw, t)
			if not at then
				s.runaway = nil
				event:FireClient(player, "runaway", nil)
			elseif (flat(at) - here).Magnitude < Config.EggReach + 0.8 and pos.Y - at.Y < 9 then
				s.runaway = nil
				local m = if rng:NextNumber() < 0.12 then 2 else 1
				local ringIndex = 1
				for i, ring in Config.Rings do
					if at.Magnitude < ring.outer then
						ringIndex = i
						break
					end
				end
				table.insert(s.carry, { r = ringIndex, m = m, k = "egg" })
				updateCarry(s)
				event:FireClient(player, "runaway", nil, true)
			end
		elseif clock >= s.nextRunaway then
			s.nextRunaway = clock + Config.RunawayEvery
			if here.Magnitude > Config.Rings[1].inner + 10 and p.hatched >= 3 then
				startRunaway(s, root)
			end
		end
		-- Pianka
		local pk = pianka
		if pk and catching and not pk.caught[player] then
			local close = math.huge
			for k = 0, 3 do
				local at = Config.piankaAt(pk.r, pk.a, pk.dir, t - pk.start - k * 0.1)
				close = math.min(close, (at - here).Magnitude)
			end
			if close < 6 then
				pk.caught[player] = true
				toNest(s, { { r = #Config.Rings, m = 0, k = "pianka" } })
				event:FireAllClients("piankacaught", player.UserId, player.DisplayName)
			end
		end
	end
end)
