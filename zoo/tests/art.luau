-- Builds posed scenes for the icon and thumbnails, then dumps them: lune run tests/art.luau out.json
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Engine = require("./engine")
local V3 = roblox.Vector3
local CFrame = Engine.CFrame

Engine.serverPath = "src/server/Main.server.luau"
Engine.clientPath = "src/client/Main.client.luau"
Engine.build()
Engine.startServer()
for _ = 1, 10 do
	Engine.step(1 / 20)
end
local shared = Engine.game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
-- The animal builder lives on the client: a player loads it
local _, ctx = Engine.addPlayer("Art", 801)
for _ = 1, 10 do
	Engine.step(1 / 20)
end
local Animals = ctx.modules[shared:FindFirstChild("Animals")]
local workspace = Engine.workspace

local stage = Engine.Instance.new("Folder")
stage.Name = "Stage"
stage.Parent = workspace
local RAINBOW = { roblox.Color3.fromRGB(255, 90, 90), roblox.Color3.fromRGB(255, 170, 60), roblox.Color3.fromRGB(255, 225, 70), roblox.Color3.fromRGB(100, 215, 100), roblox.Color3.fromRGB(80, 170, 255), roblox.Color3.fromRGB(170, 110, 255) }

local function place(model: any, at: any, yaw: number?, name: string?)
	model:PivotTo(CFrame.new(at) * CFrame.Angles(0, math.rad(yaw or 0), 0))
	if name then
		model.Name = name
	end
	model.Parent = stage
	return model
end

-- Paint a model in rainbow stripes for a still picture
local function rainbow(model: any)
	local i = 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Eye" and p.Name ~= "Shine" and p.Name ~= "Cheek" then
			i += 1
			p.Color = RAINBOW[(i % #RAINBOW) + 1]
		end
	end
end

-- Showcase 1, far out over the sea at x = 1500: a meadow, a giant rainbow egg cracking, a crowd of animals
local O = V3.new(1500, 0, 0)
local function ground(at: any, r: number, color: any)
	local g = Engine.Instance.new("Part")
	g.Name = "Ground"
	g.Shape = roblox.Enum.PartType.Cylinder
	g.Size = V3.new(2, r * 2, r * 2)
	g.CFrame = CFrame.new(at - V3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	g.Color = color
	g.Anchored = true
	g.Parent = stage
end
ground(O, 160, roblox.Color3.fromRGB(120, 205, 90))
local big = place(Animals.egg(4, 0, 16), O + V3.new(0, 0, 0), 0, "BigEgg")
local spotIndex = 0
for _, p in big:GetDescendants() do
	if p:IsA("BasePart") then
		if p.Name == "Spot" then
			spotIndex += 1
			p.Color = RAINBOW[(spotIndex % #RAINBOW) + 1]
		else
			p.Color = roblox.Color3.fromRGB(255, 245, 250)
		end
	end
end
-- The unicorn bursting out of the top
-- Painted rainbow bands around the big egg, like an Easter egg
local function bands(center: any, h: number, heights: { number }, count: number, size: number)
	for bi, k in heights do
		local y = h * k
		local rr = h * 0.39 * math.sin(math.acos((y - h / 2) / (h / 2))) + 0.05
		for j = 0, count - 1 do
			local a = j / count * 2 * math.pi
			local b = Engine.Instance.new("Part")
			b.Name = "Band"
			b.Size = V3.new(size, size * 0.8, size * 0.25)
			b.CFrame = CFrame.lookAt(center + V3.new(math.cos(a) * rr, y + (if j % 2 == 0 then 0.35 else -0.35), math.sin(a) * rr), center + V3.new(math.cos(a) * rr * 2, y, math.sin(a) * rr * 2))
			b.Color = RAINBOW[((j + bi * 2) % #RAINBOW) + 1]
			b.Anchored = true
			local m = Engine.Instance.new("SpecialMesh")
			m.MeshType = roblox.Enum.MeshType.Sphere
			m.Parent = b
			b.Parent = stage
		end
	end
end
bands(O, 16, { 0.32, 0.5, 0.68 }, 22, 2.2)
-- The crowd
-- Front row big and facing the camera, the rest behind
local crowd = {
	{ "Chick", V3.new(-7, 0, -16), 15, 6, 0 }, { "Bunny", V3.new(-2.5, 0, -19), 5, 5, 0 }, { "Penguin", V3.new(3, 0, -19), -8, 5, 0 },
	{ "Fox", V3.new(8, 0, -16), -20, 5, 0 }, { "Piglet", V3.new(-13, 0, -10), 30, 4, 0 }, { "Dragon", V3.new(13.5, 0, -9), -35, 4, 0 },
	{ "Pianka", V3.new(0.5, 0, -23.5), 0, 3, 0 }, { "PolarCub", V3.new(-18, 0, -3), 40, 4, 0 }, { "Flamingo", V3.new(18, 0, -2), -40, 3, 0 },
	{ "Turtle", V3.new(-8, 0, -24), 20, 2, 1 }, { "Parrot", V3.new(8.5, 0, -23.5), -15, 3, 0 }, { "Seal", V3.new(-12, 0, -21), 25, 3, 0 },
	{ "Owl", V3.new(12.5, 0, -21), -25, 3, 1 },
}
for _, c in crowd do
	place(Animals.build(c[1], c[5], c[4]), O + c[2], c[3])
end
-- Eggs falling from the sky with their shadows
for i, e in { { -15, 22, -8, 1 }, { 14, 25, -10, 2 }, { -8, 31, -2, 3 }, { 19, 16, -4, 4 }, { -21, 14, -4, 2 }, { 7, 33, -4, 1 } } do
	place(Animals.egg(e[4], if i == 2 then 1 else 0, 3.4), O + V3.new(e[1], e[2], e[3]), i * 40)
end

-- Showcase 2 at z = 1500 for the icon: a chick bursting out of a big egg
local I = V3.new(0, 0, 1500)
ground(I, 60, roblox.Color3.fromRGB(120, 205, 90))
local iconEgg = place(Animals.egg(1, 0, 9), I, 0, "IconEgg")
bands(I, 9, { 0.42 }, 18, 1.3)
-- Cracked shell bits around the top where the chick pops out
for j = 0, 9 do
	local a = j / 10 * 2 * math.pi
	local shard = Engine.Instance.new("WedgePart")
	shard.Name = "Shard"
	shard.Size = V3.new(0.3, 1.4, 1.2)
	shard.CFrame = CFrame.new(I + V3.new(math.cos(a) * 2.3, 8.5, math.sin(a) * 2.3)) * CFrame.Angles(0, -a + math.pi / 2, 0)
	shard.Color = roblox.Color3.fromRGB(255, 252, 240)
	shard.Anchored = true
	shard.Parent = stage
end
for _, p in iconEgg:GetDescendants() do
	if p:IsA("BasePart") and p.Name == "Spot" then
		p.Color = roblox.Color3.fromRGB(255, 140, 60)
	end
end
local chick = Animals.build("Chick", 0, 1)
chick:ScaleTo(2.3)
place(chick, I + V3.new(0, 3.4, -0.2), 0, "IconChick")
-- An open beak: a lower half under the top one
local beak = chick:FindFirstChild("Beak")
if beak then
	local low = beak:Clone()
	low.Name = "BeakLow"
	low.CFrame = beak.CFrame * CFrame.new(0, -0.55, 0.1) * CFrame.Angles(math.rad(25), 0, 0)
	low.Color = roblox.Color3.fromRGB(230, 120, 30)
	low.Parent = chick
	beak.CFrame = beak.CFrame * CFrame.new(0, 0.2, 0) * CFrame.Angles(math.rad(-15), 0, 0)
end

-- Showcase 3 at x = -1500: eye level, a kid with a stack of eggs catching one, animals all around, a gate behind
local T = V3.new(-1500, 0, 0)
ground(T, 900, roblox.Color3.fromRGB(120, 205, 90))
local function box(name: string, size: any, at: any, color: any, parent: any?)
	local b = Engine.Instance.new("Part")
	b.Name = name
	b.Size = size
	b.CFrame = at
	b.Color = color
	b.Anchored = true
	b.Parent = parent or stage
	return b
end
-- The kid, blocky like a Roblox avatar, arms up to catch
local kid = Engine.Instance.new("Model")
kid.Name = "Kid"
kid.Parent = stage
local K = CFrame.new(T + V3.new(-4, 0, -2)) * CFrame.Angles(0, math.rad(-15), 0)
local skin, shirt, pants = roblox.Color3.fromRGB(255, 205, 150), roblox.Color3.fromRGB(80, 160, 255), roblox.Color3.fromRGB(60, 70, 120)
box("Leg", V3.new(1, 2, 1), K * CFrame.new(-0.5, 1, 0), pants, kid)
box("Leg", V3.new(1, 2, 1), K * CFrame.new(0.5, 1, 0), pants, kid)
box("Torso", V3.new(2, 2, 1), K * CFrame.new(0, 3, 0), shirt, kid)
box("Arm", V3.new(1, 2, 1), K * CFrame.new(-1.6, 4.6, 0) * CFrame.Angles(0, 0, math.rad(-160)), skin, kid)
box("Arm", V3.new(1, 2, 1), K * CFrame.new(1.6, 4.6, 0) * CFrame.Angles(0, 0, math.rad(160)), skin, kid)
local head = box("Head", V3.new(1.6, 1.4, 1.4), K * CFrame.new(0, 4.7, 0), skin, kid)
local hm = Engine.Instance.new("SpecialMesh")
hm.MeshType = roblox.Enum.MeshType.Sphere
hm.Parent = head
for _, x in { -0.3, 0.3 } do
	local eye = box("Eye", V3.new(0.22, 0.32, 0.1), K * CFrame.new(x, 4.85, -0.68), roblox.Color3.fromRGB(30, 30, 36), kid)
	local _ = eye
end
box("Smile", V3.new(0.6, 0.12, 0.1), K * CFrame.new(0, 4.4, -0.68), roblox.Color3.fromRGB(200, 60, 80), kid)
-- Five eggs stacked on the head, one more falling into the stack
local ringsList = { 1, 2, 3, 1, 4 }
for i, r in ringsList do
	place(Animals.egg(r, if i == 4 then 1 else 0, 1.7), (K * CFrame.new(math.sin(i * 1.7) * 0.15, 5.3 + (i - 1) * 1.45, 0)).Position, i * 30)
end
place(Animals.egg(4, 0, 2.4), (K * CFrame.new(0.6, 15.5, -0.4)).Position, 20)
-- Animals all around, big and close
local front = {
	{ "Chick", V3.new(3.5, 0, -7), -10, 6 }, { "Bunny", V3.new(8, 0, -4), -30, 5 }, { "Penguin", V3.new(-10, 0, -5), 25, 5 },
	{ "Fox", V3.new(12.5, 0, 1), -45, 5 }, { "Piglet", V3.new(-15, 0, 0), 40, 4 }, { "Unicorn", V3.new(6, 0, 7), -20, 4 },
	{ "Dragon", V3.new(-8, 0, 8), 20, 4 }, { "Pianka", V3.new(17, 0, 7), -50, 3 }, { "Seal", V3.new(-1, 0, -9.5), 5, 4 },
}
for _, c in front do
	place(Animals.build(c[1], 0, c[4]), T + c[2], c[3])
end
rainbow(place(Animals.build("Parrot", 0, 4), T + V3.new(-13, 0, -8), 30))
-- A gate behind them, striped posts and an egg on top
local G = CFrame.new(T + V3.new(0, 0, 26))
for _, x in { -11, 11 } do
	for k = 0, 3 do
		box("Post", V3.new(2.6, 3.5, 2.6), G * CFrame.new(x, 1.75 + k * 3.5, 0), if k % 2 == 0 then roblox.Color3.fromRGB(70, 200, 255) else roblox.Color3.fromRGB(255, 255, 255))
	end
end
box("GateTop", V3.new(24.8, 2.4, 2.6), G * CFrame.new(0, 14, 0), roblox.Color3.fromRGB(70, 200, 255))
place(Animals.egg(3, 0, 5.5), (G * CFrame.new(0, 15.2, 0)).Position, 0)
for k = -4, 4 do
	if math.abs(k) > 1 then
		box("Fence", V3.new(8, 4, 1.6), G * CFrame.new(k * 8, 2, 0), roblox.Color3.fromRGB(110, 200, 90))
	end
end
-- Eggs falling everywhere
for i, e in { { -17, 10, 2, 2 }, { 15, 12, 0, 3 }, { -9, 13, 6, 1 }, { 20, 8, 10, 4 }, { -21, 7, 12, 3 }, { 10, 14, 14, 2 } } do
	place(Animals.egg(e[4], if i == 3 then 1 else 0, 3), T + V3.new(e[1], e[2], e[3]), i * 50)
end

-- A lineup of every animal for checking them
local L = V3.new(1500, 0, 400)
ground(L, 90, roblox.Color3.fromRGB(150, 210, 120))
local shown = shared:FindFirstChild("Config") and ctx.modules[shared:FindFirstChild("Config")]
for i, a in shown.Animals do
	place(Animals.build(a.id, 0, 1), L + V3.new((i - 9) * 6, 0, 0), 0)
end

local out = {}
for _, p in workspace:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 1 then
		local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = p.CFrame:GetComponents()
		local c = p.Color
		local owner = p:FindFirstAncestorWhichIsA("Model")
		table.insert(out, {
			n = p.Name,
			m = if owner then owner.Name else "",
			cf = { x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 },
			s = { p.Size.X, p.Size.Y, p.Size.Z },
			c = { c.R, c.G, c.B },
			ball = p.Shape == roblox.Enum.PartType.Ball,
			cyl = p.Shape == roblox.Enum.PartType.Cylinder,
			wedge = p.ClassName == "WedgePart",
			neon = p.Material == roblox.Enum.Material.Neon,
			metal = p.Material == roblox.Enum.Material.Metal or p.Material == roblox.Enum.Material.Foil,
			mesh = p:FindFirstChildOfClass("SpecialMesh") ~= nil,
			a = 1 - p.Transparency,
		})
	end
end
fs.writeFile(process.args[1] or "art.json", serde.encode("json", out))
print(#out, "parts")
for _, e in Engine.errors do
	print("SCRIPT ERROR", e.msg)
end
