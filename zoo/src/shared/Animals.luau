-- Builds the animals and eggs from rounded parts. Models face -Z and stand on y = 0
local Cat = require(script.Parent:WaitForChild("Cat"))
local Config = require(script.Parent:WaitForChild("Config"))

local Animals = {}

local BLACK = Color3.fromRGB(30, 30, 36)
local WHITE = Color3.fromRGB(255, 255, 255)
local ORANGE = Color3.fromRGB(255, 160, 40)
local PINK = Color3.fromRGB(255, 160, 190)

type Kit = {
	model: Model,
	blob: (name: string, size: Vector3, pos: Vector3, color: Color3, rot: CFrame?) -> BasePart,
	box: (name: string, size: Vector3, pos: Vector3, color: Color3, rot: CFrame?) -> BasePart,
	ball: (name: string, d: number, pos: Vector3, color: Color3) -> BasePart,
	eyes: (y: number, z: number, gap: number, d: number?) -> (),
}

local function kit(name: string): Kit
	local model = Instance.new("Model")
	model.Name = name
	local function part(n: string, size: Vector3, pos: Vector3, color: Color3, rot: CFrame?): Part
		local p = Instance.new("Part")
		p.Name = n
		p.Size = size
		p.CFrame = CFrame.new(pos) * (rot or CFrame.identity)
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = model
		return p
	end
	local k = { model = model }
	-- An ellipsoid: a block with a sphere mesh fills its box
	function k.blob(n: string, size: Vector3, pos: Vector3, color: Color3, rot: CFrame?): BasePart
		local p = part(n, size, pos, color, rot)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	function k.box(n: string, size: Vector3, pos: Vector3, color: Color3, rot: CFrame?): BasePart
		return part(n, size, pos, color, rot)
	end
	function k.ball(n: string, d: number, pos: Vector3, color: Color3): BasePart
		local p = part(n, Vector3.one * d, pos, color)
		p.Shape = Enum.PartType.Ball
		return p
	end
	-- Two big shiny black eyes with a white sparkle and pink cheeks
	function k.eyes(y: number, z: number, gap: number, d: number?)
		local s = (d or 0.32) * 1.35
		for _, x in { -gap, gap } do
			k.ball("Eye", s, Vector3.new(x, y, z), BLACK)
			k.ball("Shine", s * 0.38, Vector3.new(x + s * 0.14, y + s * 0.18, z - s * 0.42), WHITE)
			k.blob("Cheek", Vector3.new(s * 0.9, s * 0.55, s * 0.3), Vector3.new(x * 1.25, y - s * 0.95, z + 0.05), Color3.fromRGB(255, 150, 170))
		end
	end
	return k :: any
end

local function legs4(k: Kit, w: number, front: number, back: number, h: number, color: Color3, thick: number?)
	local t = thick or 0.45
	for _, x in { -w, w } do
		for _, z in { front, back } do
			-- Rounded legs, a little longer so they reach the ground
			local leg = k.blob("Leg", Vector3.new(t * 1.15, h + 0.3, t * 1.15), Vector3.new(x, h / 2, z), color)
			leg:SetAttribute("Swing", if (x < 0) == (z < 0) then 1 else -1)
		end
	end
end

local BUILD: { [string]: (Kit) -> () } = {}

BUILD.Chick = function(k)
	local y = Color3.fromRGB(255, 225, 70)
	k.blob("Body", Vector3.new(2.2, 2, 2.2), Vector3.new(0, 1.25, 0), y)
	k.blob("Head", Vector3.new(1.6, 1.5, 1.6), Vector3.new(0, 2.55, -0.35), y)
	k.blob("Beak", Vector3.new(0.5, 0.35, 0.6), Vector3.new(0, 2.45, -1.2), ORANGE)
	k.eyes(2.75, -1.0, 0.35, 0.26)
	for _, x in { -1.1, 1.1 } do
		k.blob("Wing", Vector3.new(0.4, 1, 1.2), Vector3.new(x, 1.35, 0.1), Color3.fromRGB(255, 205, 50)):SetAttribute("Flap", x)
	end
	k.blob("Tuft", Vector3.new(0.3, 0.6, 0.3), Vector3.new(0, 3.4, -0.3), y)
	for _, x in { -0.45, 0.45 } do
		k.box("Foot", Vector3.new(0.45, 0.25, 0.6), Vector3.new(x, 0.12, -0.2), ORANGE)
	end
end

BUILD.Bunny = function(k)
	local c = Color3.fromRGB(250, 248, 252)
	k.blob("Body", Vector3.new(2, 2, 2.4), Vector3.new(0, 1.15, 0.2), c)
	k.blob("Head", Vector3.new(1.7, 1.6, 1.6), Vector3.new(0, 2.4, -0.7), c)
	for _, x in { -0.4, 0.4 } do
		local ear = k.blob("Ear", Vector3.new(0.45, 1.8, 0.3), Vector3.new(x, 3.8, -0.6), c, CFrame.Angles(0, 0, math.rad(x * 25)))
		ear:SetAttribute("Flap", x)
		k.blob("EarIn", Vector3.new(0.25, 1.3, 0.1), Vector3.new(x, 3.8, -0.78), PINK, CFrame.Angles(0, 0, math.rad(x * 25)))
	end
	k.eyes(2.55, -1.4, 0.38, 0.28)
	k.ball("Nose", 0.25, Vector3.new(0, 2.25, -1.5), PINK)
	k.ball("Tail", 0.8, Vector3.new(0, 1.1, 1.45), WHITE)
	for _, x in { -0.5, 0.5 } do
		k.blob("Foot", Vector3.new(0.6, 0.35, 1), Vector3.new(x, 0.17, -0.4), c)
	end
end

BUILD.Piglet = function(k)
	local c = Color3.fromRGB(255, 175, 190)
	k.blob("Body", Vector3.new(2.4, 2, 2.8), Vector3.new(0, 1.45, 0.2), c)
	k.blob("Head", Vector3.new(1.9, 1.7, 1.6), Vector3.new(0, 2.15, -1.3), c)
	local snout = k.box("Snout", Vector3.new(0.4, 0.8, 0.8), Vector3.new(0, 1.95, -2.15), Color3.fromRGB(255, 140, 165), CFrame.Angles(0, math.rad(90), 0))
	;(snout :: Part).Shape = Enum.PartType.Cylinder
	for _, x in { -0.18, 0.18 } do
		k.ball("Nostril", 0.15, Vector3.new(x, 1.95, -2.35), Color3.fromRGB(200, 90, 120))
	end
	k.eyes(2.5, -2.0, 0.42, 0.26)
	for _, x in { -0.6, 0.6 } do
		k.box("Ear", Vector3.new(0.5, 0.5, 0.2), Vector3.new(x, 3.0, -1.2), Color3.fromRGB(255, 150, 175), CFrame.Angles(math.rad(-20), 0, math.rad(x * 50)))
	end
	k.ball("Tail", 0.4, Vector3.new(0, 2, 1.65), Color3.fromRGB(255, 150, 175))
	legs4(k, 0.65, -0.6, 0.9, 0.7, c, 0.55)
end

BUILD.Lamb = function(k)
	local wool = Color3.fromRGB(250, 250, 245)
	local face = Color3.fromRGB(70, 60, 60)
	for i, p in { Vector3.new(0, 1.8, 0), Vector3.new(-0.6, 1.9, 0.6), Vector3.new(0.6, 1.9, 0.6), Vector3.new(0, 2.2, 0.4), Vector3.new(0, 1.7, -0.6) } do
		k.ball(if i == 1 then "Body" else "Wool", 1.7, p, wool)
	end
	k.blob("Head", Vector3.new(1.1, 1.3, 1.1), Vector3.new(0, 2.3, -1.45), face)
	k.ball("Fluff", 0.9, Vector3.new(0, 3.0, -1.35), wool)
	for _, x in { -0.65, 0.65 } do
		k.blob("Ear", Vector3.new(0.7, 0.3, 0.4), Vector3.new(x, 2.55, -1.35), face):SetAttribute("Flap", x)
	end
	k.eyes(2.45, -1.95, 0.26, 0.22)
	legs4(k, 0.5, -0.5, 0.7, 1.0, face, 0.35)
end

BUILD.Crab = function(k)
	local c = Color3.fromRGB(240, 80, 60)
	k.blob("Body", Vector3.new(2.8, 1.2, 2), Vector3.new(0, 1.1, 0), c)
	for _, x in { -0.45, 0.45 } do
		k.box("Stalk", Vector3.new(0.15, 0.6, 0.15), Vector3.new(x, 1.9, -0.6), c)
		k.ball("Eye", 0.4, Vector3.new(x, 2.25, -0.6), WHITE)
		k.ball("Pupil", 0.2, Vector3.new(x, 2.27, -0.78), BLACK)
	end
	for _, x in { -1.8, 1.8 } do
		local claw = k.blob("Claw", Vector3.new(0.8, 0.7, 1), Vector3.new(x, 1.4, -0.9), c)
		claw:SetAttribute("Flap", x)
		for i = 0, 2 do
			k.box("Leg", Vector3.new(0.7, 0.15, 0.15), Vector3.new(x * 0.75, 0.5, -0.2 + i * 0.45), c, CFrame.Angles(0, 0, math.rad(x * 15)))
		end
	end
end

BUILD.Turtle = function(k)
	local skin = Color3.fromRGB(150, 210, 110)
	local shell = Color3.fromRGB(70, 150, 80)
	k.blob("Body", Vector3.new(2.6, 0.8, 3), Vector3.new(0, 0.6, 0), skin)
	k.blob("Shell", Vector3.new(2.8, 1.8, 3.1), Vector3.new(0, 1.15, 0.1), shell)
	for _, p in { Vector3.new(0, 1.95, 0.1), Vector3.new(-0.7, 1.7, -0.5), Vector3.new(0.7, 1.7, -0.5), Vector3.new(-0.7, 1.7, 0.7), Vector3.new(0.7, 1.7, 0.7) } do
		k.blob("Spot", Vector3.new(0.7, 0.3, 0.7), p, Color3.fromRGB(110, 190, 100))
	end
	k.blob("Head", Vector3.new(1.1, 1, 1.2), Vector3.new(0, 1.1, -1.95), skin)
	k.eyes(1.3, -2.45, 0.28, 0.22)
	for _, x in { -1.2, 1.2 } do
		for _, z in { -0.9, 1 } do
			k.blob("Leg", Vector3.new(0.7, 0.5, 0.9), Vector3.new(x, 0.3, z), skin):SetAttribute("Swing", if (x < 0) == (z < 0) then 1 else -1)
		end
	end
end

BUILD.Seal = function(k)
	local c = Color3.fromRGB(170, 180, 195)
	k.blob("Body", Vector3.new(1.9, 1.7, 3.2), Vector3.new(0, 0.9, 0.3), c, CFrame.Angles(math.rad(12), 0, 0))
	k.blob("Head", Vector3.new(1.5, 1.4, 1.5), Vector3.new(0, 2.1, -1.2), c)
	k.blob("Muzzle", Vector3.new(0.8, 0.5, 0.5), Vector3.new(0, 1.85, -1.95), Color3.fromRGB(200, 205, 215))
	k.ball("Nose", 0.28, Vector3.new(0, 2.05, -2.15), BLACK)
	k.eyes(2.35, -1.8, 0.35, 0.3)
	for _, x in { -1.05, 1.05 } do
		k.blob("Flipper", Vector3.new(0.3, 0.5, 1.1), Vector3.new(x, 0.5, -0.4), c, CFrame.Angles(0, 0, math.rad(x * 30))):SetAttribute("Flap", x)
	end
	k.blob("Tail", Vector3.new(1.4, 0.3, 0.8), Vector3.new(0, 0.3, 1.9), c)
end

BUILD.Flamingo = function(k)
	local c = Color3.fromRGB(255, 120, 170)
	k.blob("Body", Vector3.new(1.6, 1.4, 2.4), Vector3.new(0, 3.2, 0.3), c)
	k.blob("Wing", Vector3.new(0.3, 1, 1.8), Vector3.new(-0.8, 3.3, 0.4), Color3.fromRGB(255, 95, 150)):SetAttribute("Flap", -1)
	k.blob("Wing", Vector3.new(0.3, 1, 1.8), Vector3.new(0.8, 3.3, 0.4), Color3.fromRGB(255, 95, 150)):SetAttribute("Flap", 1)
	k.box("Neck", Vector3.new(0.3, 1.8, 0.3), Vector3.new(0, 4.4, -0.7), c, CFrame.Angles(math.rad(-12), 0, 0))
	k.blob("Head", Vector3.new(0.9, 0.9, 1), Vector3.new(0, 5.4, -0.95), c)
	k.blob("Beak", Vector3.new(0.3, 0.3, 0.8), Vector3.new(0, 5.2, -1.6), BLACK, CFrame.Angles(math.rad(25), 0, 0))
	k.eyes(5.55, -1.35, 0.25, 0.18)
	for _, x in { -0.3, 0.3 } do
		local leg = k.box("Leg", Vector3.new(0.15, 2.6, 0.15), Vector3.new(x, 1.3, 0.3), Color3.fromRGB(255, 140, 170))
		leg:SetAttribute("Swing", x)
	end
end

BUILD.Penguin = function(k)
	k.blob("Body", Vector3.new(1.9, 2.6, 1.7), Vector3.new(0, 1.45, 0), Color3.fromRGB(40, 45, 60))
	k.blob("Belly", Vector3.new(1.4, 2, 0.5), Vector3.new(0, 1.35, -0.62), WHITE)
	k.blob("Head", Vector3.new(1.5, 1.3, 1.4), Vector3.new(0, 2.95, -0.1), Color3.fromRGB(40, 45, 60))
	k.blob("Face", Vector3.new(1.1, 0.8, 0.4), Vector3.new(0, 2.9, -0.7), WHITE)
	k.blob("Beak", Vector3.new(0.4, 0.25, 0.5), Vector3.new(0, 2.8, -0.95), ORANGE)
	k.eyes(3.05, -0.85, 0.28, 0.22)
	for _, x in { -1.0, 1.0 } do
		k.blob("Wing", Vector3.new(0.3, 1.5, 0.8), Vector3.new(x, 1.6, 0), Color3.fromRGB(40, 45, 60), CFrame.Angles(0, 0, math.rad(x * -12))):SetAttribute("Flap", x)
		k.blob("Foot", Vector3.new(0.5, 0.2, 0.7), Vector3.new(x * 0.4, 0.1, -0.4), ORANGE)
	end
end

BUILD.Fox = function(k)
	local c = Color3.fromRGB(255, 150, 60)
	local tip = Color3.fromRGB(255, 250, 245)
	k.blob("Body", Vector3.new(1.6, 1.5, 2.6), Vector3.new(0, 1.5, 0.2), c)
	k.blob("Head", Vector3.new(1.6, 1.4, 1.4), Vector3.new(0, 2.4, -1.3), c)
	k.blob("Snout", Vector3.new(0.6, 0.5, 0.8), Vector3.new(0, 2.15, -2.05), tip)
	k.ball("Nose", 0.22, Vector3.new(0, 2.25, -2.45), BLACK)
	k.eyes(2.6, -1.95, 0.35, 0.24)
	for _, x in { -0.45, 0.45 } do
		local ear = k.box("Ear", Vector3.new(0.5, 0.7, 0.3), Vector3.new(x, 3.3, -1.2), tip, CFrame.Angles(0, 0, math.rad(x * -30)))
		ear:SetAttribute("Flap", x)
	end
	k.blob("Tail", Vector3.new(0.9, 0.9, 2.2), Vector3.new(0, 1.9, 1.9), c, CFrame.Angles(math.rad(-35), 0, 0)):SetAttribute("Wag", true)
	k.blob("TailTip", Vector3.new(0.7, 0.7, 0.8), Vector3.new(0, 2.6, 2.75), tip)
	legs4(k, 0.45, -0.6, 0.9, 0.9, c, 0.38)
end

BUILD.Owl = function(k)
	local c = Color3.fromRGB(160, 110, 70)
	k.blob("Body", Vector3.new(2.2, 2.6, 2), Vector3.new(0, 1.5, 0), c)
	k.blob("Belly", Vector3.new(1.5, 1.8, 0.5), Vector3.new(0, 1.3, -0.8), Color3.fromRGB(235, 210, 170))
	for _, x in { -0.5, 0.5 } do
		k.blob("EyeRing", Vector3.new(0.9, 0.9, 0.2), Vector3.new(x, 2.3, -0.95), WHITE)
		k.ball("Eye", 0.5, Vector3.new(x, 2.3, -1.05), BLACK)
		k.ball("Shine", 0.18, Vector3.new(x + 0.08, 2.42, -1.28), WHITE)
		k.box("Tuft", Vector3.new(0.35, 0.6, 0.3), Vector3.new(x * 1.3, 3.0, -0.3), c, CFrame.Angles(0, 0, math.rad(x * -40)))
	end
	k.blob("Beak", Vector3.new(0.3, 0.45, 0.3), Vector3.new(0, 1.95, -1.1), ORANGE)
	for _, x in { -1.15, 1.15 } do
		k.blob("Wing", Vector3.new(0.35, 1.7, 1.3), Vector3.new(x, 1.5, 0.1), Color3.fromRGB(130, 85, 55)):SetAttribute("Flap", x)
	end
	for _, x in { -0.4, 0.4 } do
		k.box("Foot", Vector3.new(0.45, 0.2, 0.5), Vector3.new(x, 0.1, -0.4), ORANGE)
	end
end

BUILD.PolarCub = function(k)
	local c = Color3.fromRGB(250, 250, 245)
	k.blob("Body", Vector3.new(2.4, 2.2, 2.8), Vector3.new(0, 1.55, 0.2), c)
	k.blob("Head", Vector3.new(1.9, 1.7, 1.7), Vector3.new(0, 2.7, -1.3), c)
	k.blob("Snout", Vector3.new(0.9, 0.6, 0.6), Vector3.new(0, 2.35, -2.1), Color3.fromRGB(240, 236, 225))
	k.ball("Nose", 0.32, Vector3.new(0, 2.55, -2.35), BLACK)
	k.eyes(2.95, -2.05, 0.4, 0.26)
	for _, x in { -0.75, 0.75 } do
		k.ball("Ear", 0.6, Vector3.new(x, 3.5, -1.15), c)
	end
	legs4(k, 0.7, -0.6, 0.95, 0.8, c, 0.7)
end

BUILD.CloudSheep = function(k)
	local cloud = Color3.fromRGB(235, 245, 255)
	local face = Color3.fromRGB(150, 170, 230)
	for i, p in { Vector3.new(0, 2.2, 0), Vector3.new(-0.8, 2.3, 0.4), Vector3.new(0.8, 2.3, 0.4), Vector3.new(0, 2.7, 0.5), Vector3.new(-0.5, 2.0, -0.6), Vector3.new(0.5, 2.0, -0.6) } do
		k.ball(if i == 1 then "Body" else "Puff", 1.6, p, cloud)
	end
	k.blob("Head", Vector3.new(1.1, 1.2, 1.1), Vector3.new(0, 2.5, -1.4), face)
	k.eyes(2.65, -1.9, 0.26, 0.22)
	for _, x in { -0.65, 0.65 } do
		k.blob("Ear", Vector3.new(0.7, 0.3, 0.4), Vector3.new(x, 2.75, -1.3), face):SetAttribute("Flap", x)
	end
	-- It floats: tiny legs dangle under the cloud
	legs4(k, 0.5, -0.4, 0.6, 0.6, face, 0.3)
	for _, d in k.model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Leg" then
			d.CFrame += Vector3.new(0, 0.9, 0)
		end
	end
	k.model:SetAttribute("Float", 1.2)
end

BUILD.Parrot = function(k)
	local green = Color3.fromRGB(60, 200, 90)
	k.blob("Body", Vector3.new(1.5, 2.2, 1.6), Vector3.new(0, 1.7, 0.1), green, CFrame.Angles(math.rad(-10), 0, 0))
	k.blob("Head", Vector3.new(1.3, 1.2, 1.3), Vector3.new(0, 3.0, -0.3), Color3.fromRGB(255, 80, 70))
	k.blob("Beak", Vector3.new(0.45, 0.6, 0.55), Vector3.new(0, 2.8, -0.95), Color3.fromRGB(255, 220, 90))
	k.eyes(3.15, -0.85, 0.3, 0.22)
	for _, x in { -0.85, 0.85 } do
		k.blob("Wing", Vector3.new(0.35, 1.6, 1.2), Vector3.new(x, 1.8, 0.2), Color3.fromRGB(60, 130, 255)):SetAttribute("Flap", x)
	end
	for i, c in { Color3.fromRGB(255, 80, 70), Color3.fromRGB(60, 130, 255), Color3.fromRGB(255, 220, 90) } do
		k.blob("Feather", Vector3.new(0.35, 0.2, 1.8), Vector3.new((i - 2) * 0.3, 0.9, 1.3), c, CFrame.Angles(math.rad(-40), 0, 0))
	end
	for _, x in { -0.3, 0.3 } do
		k.box("Foot", Vector3.new(0.35, 0.5, 0.35), Vector3.new(x, 0.25, 0), Color3.fromRGB(120, 120, 130))
	end
end

BUILD.Unicorn = function(k)
	local c = Color3.fromRGB(255, 252, 255)
	k.blob("Body", Vector3.new(2.1, 1.9, 3.2), Vector3.new(0, 2.2, 0.3), c)
	k.blob("Neck", Vector3.new(1.0, 1.8, 1.1), Vector3.new(0, 3.1, -1), c, CFrame.Angles(math.rad(25), 0, 0))
	k.blob("Head", Vector3.new(1.1, 1.1, 1.7), Vector3.new(0, 3.7, -1.6), c)
	k.eyes(3.95, -2.1, 0.4, 0.26)
	local horn = k.box("Horn", Vector3.new(0.25, 1.3, 0.25), Vector3.new(0, 4.75, -1.85), Color3.fromRGB(255, 215, 90), CFrame.Angles(math.rad(-20), 0, 0))
	horn.Material = Enum.Material.Neon
	for i, col in { Color3.fromRGB(255, 120, 160), Color3.fromRGB(255, 200, 90), Color3.fromRGB(120, 220, 140), Color3.fromRGB(110, 170, 255), Color3.fromRGB(190, 130, 255) } do
		k.ball("Mane", 0.6, Vector3.new(0, 4.2 - i * 0.35, -1.2 + i * 0.3), col)
	end
	k.blob("Tail", Vector3.new(0.5, 1.5, 0.5), Vector3.new(0, 2.0, 1.95), Color3.fromRGB(255, 150, 200), CFrame.Angles(math.rad(30), 0, 0)):SetAttribute("Wag", true)
	legs4(k, 0.55, -0.6, 1.1, 1.3, c, 0.4)
end

BUILD.Dragon = function(k)
	local c = Color3.fromRGB(150, 110, 240)
	local belly = Color3.fromRGB(255, 220, 120)
	k.blob("Body", Vector3.new(2, 2.2, 2.6), Vector3.new(0, 1.6, 0.2), c)
	k.blob("Belly", Vector3.new(1.4, 1.6, 0.5), Vector3.new(0, 1.5, -1.0), belly)
	k.blob("Head", Vector3.new(1.7, 1.5, 1.8), Vector3.new(0, 3.0, -1.0), c)
	k.blob("Snout", Vector3.new(1.1, 0.7, 0.8), Vector3.new(0, 2.75, -1.95), c)
	for _, x in { -0.25, 0.25 } do
		k.ball("Nostril", 0.15, Vector3.new(x, 2.85, -2.35), Color3.fromRGB(90, 60, 160))
		k.box("Horn", Vector3.new(0.25, 0.7, 0.25), Vector3.new(x * 2, 3.9, -0.8), belly, CFrame.Angles(math.rad(-25), 0, math.rad(x * -60)))
	end
	k.eyes(3.25, -1.85, 0.42, 0.28)
	for _, x in { -1, 1 } do
		local wing = Instance.new("WedgePart")
		wing.Name = "Wing"
		wing.Size = Vector3.new(0.2, 1.6, 1.8)
		wing.CFrame = CFrame.new(x * 1.3, 2.7, 0.5) * CFrame.Angles(0, 0, math.rad(x * -35))
		wing.Color = Color3.fromRGB(120, 220, 200)
		wing.Material = Enum.Material.SmoothPlastic
		wing.Anchored = true
		wing.CanCollide = false
		wing.CanQuery = false
		wing.CanTouch = false
		wing.CastShadow = false
		wing:SetAttribute("Flap", x)
		wing.Parent = k.model
	end
	k.blob("Tail", Vector3.new(0.7, 0.7, 2.2), Vector3.new(0, 1.0, 1.9), c, CFrame.Angles(math.rad(20), 0, 0)):SetAttribute("Wag", true)
	legs4(k, 0.6, -0.4, 0.9, 0.7, c, 0.6)
end

-- Builds an animal. level makes it bigger, mutation paints it gold or rainbow
function Animals.build(id: string, mutation: number?, level: number?): Model
	local model: Model
	if id == "Pianka" then
		model = Cat.build(CFrame.identity, 1.15).model
	else
		local k = kit(id)
		local build = BUILD[id] or BUILD.Chick
		build(k)
		model = k.model
	end
	local body = model:FindFirstChild("Body") :: BasePart?
	model.PrimaryPart = body
	-- The pivot sits on the ground under the animal, so PivotTo puts its feet there
	if body then
		body.PivotOffset = body.CFrame:Inverse()
	end
	local m = mutation or 0
	if m == 1 then
		local gold = Config.Mutation[1].color :: Color3
		local keep = { Eye = true, Pupil = true, Shine = true, Cheek = true, Belly = true, EyeRing = true, Beak = true, Nose = true, Face = true, Nostril = true }
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and not keep[p.Name] then
				p.Color = p.Color:Lerp(gold, 0.5)
				p.Material = Enum.Material.Foil
			end
		end
		if body then
			local sp = Instance.new("Sparkles")
			sp.SparkleColor = Color3.fromRGB(255, 230, 120)
			sp.Parent = body
		end
	elseif m == 2 then
		model:SetAttribute("Rainbow", true)
	end
	model:SetAttribute("Animal", id)
	local s = Animals.scale(level or 1)
	if s ~= 1 then
		model:ScaleTo(s)
	end
	return model
end

function Animals.scale(level: number): number
	return math.min(1 + 0.12 * (level - 1), 1.9)
end

-- An egg in its ring colors, with spots. size is its height in studs
function Animals.egg(ring: number, mutation: number?, size: number?): Model
	local h = size or 2.6
	local r = Config.Rings[ring] or Config.Rings[1]
	local k = kit("Egg")
	local base = r.egg[1]
	local spot = r.egg[2]
	local m = mutation or 0
	if m == 1 then
		base = Color3.fromRGB(255, 220, 80)
		spot = Color3.fromRGB(255, 250, 200)
	end
	local shell = k.blob("Shell", Vector3.new(h * 0.78, h, h * 0.78), Vector3.new(0, h / 2, 0), base)
	if m == 1 then
		shell.Material = Enum.Material.Metal
	end
	for i = 1, 6 do
		local a = i * 2.4
		local y = h * (0.3 + 0.12 * (i % 3))
		local rr = h * 0.39 * math.sin(math.acos((y - h / 2) / (h / 2)))
		k.blob("Spot", Vector3.new(h * 0.22, h * 0.18, h * 0.08), Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr), spot, CFrame.lookAt(Vector3.zero, Vector3.new(math.cos(a), 0, math.sin(a))))
	end
	if m == 2 then
		k.model:SetAttribute("Rainbow", true)
	end
	k.model.PrimaryPart = shell
	shell.PivotOffset = shell.CFrame:Inverse()
	k.model:SetAttribute("Ring", ring)
	return k.model
end

return Animals
