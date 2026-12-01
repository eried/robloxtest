-- Dumps the island with a full zoo for renders: lune run tests/scene.luau out.json
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Engine = require("./engine")

Engine.serverPath = "src/server/Main.server.luau"
Engine.clientPath = "src/client/Main.client.luau"
Engine.build()
Engine.patch = function(name: string, module: any)
	if name == "Config" then
		module.Show = { { at = 2, kind = "bigegg" } }
	end
end
Engine.startServer()
for _ = 1, 10 do
	Engine.step(1 / 20)
end
local shared = Engine.game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
local Config = Engine.server.modules[shared:FindFirstChild("Config")]

-- A zoo with every animal, a few golden and rainbow ones, and eggs in the nest
local zoo = {}
for i, a in Config.Animals do
	zoo[a.id] = { c = 1 + (i % 4), m = if i % 5 == 0 then 1 elseif i % 7 == 0 then 2 else 0 }
end
Engine.stores[Config.StoreName] = Engine.stores[Config.StoreName] or {}
Engine.stores[Config.StoreName]["u701"] = {
	v = 1, coins = 12345, pot = 840, hatched = 70, up = { basket = 3, shoes = 2, nest = 2 }, zoo = zoo,
	nest = { { r = 2, m = 0, k = "egg" }, { r = 3, m = 1, k = "egg" }, { r = 1, m = 0, k = "egg" } },
	day = os.time() // 86400, streak = 3, savedAt = os.time() - 100,
}
local ana = Engine.addPlayer("Ana", 701)
local bo = Engine.addPlayer("Bo", 702)
for _ = 1, 120 do
	Engine.step(1 / 20)
end
-- Eggs falling around Ana out on the meadow
local root = ana.Character and ana.Character:FindFirstChild("HumanoidRootPart")
if root then
	root.CFrame = Engine.CFrame.new(roblox.Vector3.new(150, 3, 60))
end
for _ = 1, 100 do
	Engine.step(1 / 20)
end

local out = {}
for _, p in Engine.workspace:GetDescendants() do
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
			metal = p.Material == roblox.Enum.Material.Metal,
			mesh = p:FindFirstChildOfClass("SpecialMesh") ~= nil,
			a = 1 - p.Transparency,
		})
	end
end
fs.writeFile(process.args[1] or "scene.json", serde.encode("json", out))
local plot = Engine.workspace.World.Plots:FindFirstChild("Plot" .. tostring(ana:GetAttribute("Plot")))
print(#out, "parts; Ana plot", plot.Floor.Position, "Bo plot", bo:GetAttribute("Plot"))
for _, e in Engine.errors do
	print("SCRIPT ERROR", e.msg, e.trace)
end
