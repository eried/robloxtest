-- Catch an Egg! Everything the player sees and hears
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Animals = require(Shared:WaitForChild("Animals"))
local event = ReplicatedStorage:WaitForChild("ZooEvent") :: RemoteEvent

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local world = workspace:WaitForChild("World")
local plotsFolder = world:WaitForChild("Plots")
local SFX = Config.Sfx

local function new(class: string, props: { [string]: any }?): any
	local i = Instance.new(class)
	if props then
		for k, v in props do
			if k ~= "Parent" then
				(i :: any)[k] = v
			end
		end
		if props.Parent then
			i.Parent = props.Parent
		end
	end
	return i
end

local function now(): number
	return workspace:GetServerTimeNow()
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function myRoot(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local fx = new("Folder", { Name = "ClientFx", Parent = workspace })
fx:SetAttribute("Owner", player.UserId)

-- Sounds
local function source(id: number, looped: boolean?): Sound?
	if id == 0 then
		return nil
	end
	return new("Sound", { SoundId = "rbxassetid://" .. id, Looped = looped == true, Volume = 0, Parent = SoundService })
end
local sfx = source(Config.Sounds.SfxId)
local music = source(Config.Sounds.MusicId, true)
local party = source(Config.Sounds.PartyId, true)
task.spawn(function()
	local list = {}
	for _, s in { sfx, music, party } :: { Sound? } do
		if s then
			table.insert(list, s)
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
end)

local function loaded(s: Sound): boolean
	return s.IsLoaded or s.TimeLength > 0
end

-- One clip from the sound sheet. parent is a part for sounds in the world
local function sound(name: string, volume: number?, speed: number?, parent: Instance?, range: number?): Sound?
	local clip = SFX[name]
	if not sfx or not clip then
		return nil
	end
	local base = sfx :: Sound
	if not loaded(base) then
		return nil
	end
	local s = base:Clone()
	s.Volume = volume or 0.8
	s.PlaybackSpeed = speed or 1
	s.Looped = false
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 10
	s.RollOffMaxDistance = range or 160
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(clip[1], clip[1] + clip[2])
	s.Parent = parent or SoundService
	s:Play()
	task.delay(clip[2] / (speed or 1) + 0.5, function()
		s:Destroy()
	end)
	return s
end

-- Music: the island tune, and the party tune for shared moments
local partyOn = false
local function startMusic()
	if music then
		music.Volume = 0.35
		music:Play()
	end
	if party then
		party.Volume = 0
		party:Play()
	end
end
task.delay(1, startMusic)

-- Screen
local gui = new("ScreenGui", { Name = "Zoo", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, Parent = player:WaitForChild("PlayerGui") })
local FONT = Enum.Font.FredokaOne
local function corner(parent: Instance, r: number?)
	new("UICorner", { CornerRadius = UDim.new(0, r or 14), Parent = parent })
end
local function stroke(parent: Instance, t: number?, color: Color3?)
	new("UIStroke", { Thickness = t or 3, Color = color or Color3.fromRGB(40, 30, 60), Parent = parent })
end
local function pill(pos: UDim2, w: number, icon: string, color: Color3): (Frame, TextLabel)
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = pos, Size = UDim2.fromOffset(w, 48), BackgroundColor3 = color, Parent = gui })
	corner(f, 24)
	stroke(f)
	new("TextLabel", { Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1, Text = icon, TextSize = 30, Font = FONT, Parent = f })
	local label = new("TextLabel", { Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -54, 1, 0), BackgroundTransparency = 1, Text = "0", TextSize = 28, Font = FONT, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Parent = f })
	stroke(label, 2.5)
	return f, label
end
local coinPill, coinLabel = pill(UDim2.new(0.5, -78, 0, 8), 150, "💰", Color3.fromRGB(255, 190, 50))
local carryPill, carryLabel = pill(UDim2.new(0.5, 86, 0, 8), 120, "🥚", Color3.fromRGB(120, 200, 255))

local function bigButton(icon: string, pos: UDim2, color: Color3, size: number?): TextButton
	local s = size or 60
	local b = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = pos, Size = UDim2.fromOffset(s, s), BackgroundColor3 = color, Text = icon, TextSize = s * 0.55, Font = FONT, AutoButtonColor = true, Parent = gui })
	corner(b, s / 2)
	stroke(b)
	return b
end
local bookButton = bigButton("📖", UDim2.new(1, -8, 0, 8), Color3.fromRGB(255, 140, 180))
local homeButton = bigButton("🏠", UDim2.new(1, -8, 0, 76), Color3.fromRGB(120, 220, 140))

-- The tap button for the egg in the nest
local tapButton = new("TextButton", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(110, 110), BackgroundColor3 = Color3.fromRGB(255, 230, 90), Text = "👆", TextSize = 60, Font = FONT, Visible = false, Parent = gui })
corner(tapButton, 55)
stroke(tapButton, 4)
local tapScale = new("UIScale", { Parent = tapButton })

-- The event badge: what is happening on the island and how long it lasts
local badge = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), Size = UDim2.fromOffset(150, 40), BackgroundColor3 = Color3.fromRGB(40, 30, 60), BackgroundTransparency = 0.25, Visible = false, Parent = gui })
corner(badge, 20)
local badgeIcon = new("TextLabel", { Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, TextSize = 26, Font = FONT, Text = "☀️", Parent = badge })
local badgeBar = new("Frame", { Position = UDim2.fromOffset(44, 15), Size = UDim2.fromOffset(96, 10), BackgroundColor3 = Color3.fromRGB(255, 255, 255), Parent = badge })
corner(badgeBar, 5)

-- Toasts at the top: rare hatches, gifts, welcome back
local toastHolder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 112), Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 1, Parent = gui })
new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = toastHolder })

local function viewport(parent: Instance, model: Model, size: UDim2, silhouette: boolean?): ViewportFrame
	local vp = new("ViewportFrame", { Size = size, BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.fromRGB(255, 255, 255), Parent = parent })
	local cam = new("Camera", { Parent = vp })
	vp.CurrentCamera = cam
	local m = model
	if silhouette then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Color = Color3.fromRGB(40, 35, 60)
				p.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	m:PivotTo(CFrame.Angles(0, math.rad(200), 0))
	m.Parent = vp
	local ok, size3 = pcall(function()
		return m:GetExtentsSize()
	end)
	local h = if ok and size3 then math.max(size3.X, size3.Y, size3.Z) else 5
	cam.CFrame = CFrame.lookAt(Vector3.new(0, h * 0.55, -h * 1.6), Vector3.new(0, h * 0.42, 0))
	return vp
end

local function toast(icon: string?, text: string, color: Color3, seconds: number?, animal: string?, mutation: number?, userId: number?)
	local f = new("Frame", { Size = UDim2.fromOffset(280, 64), BackgroundColor3 = color, Parent = toastHolder })
	corner(f, 20)
	stroke(f)
	local x = 8
	if userId then
		local img = new("ImageLabel", { Position = UDim2.fromOffset(x, 6), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Color3.fromRGB(255, 255, 255), Parent = f })
		corner(img, 26)
		task.spawn(function()
			local ok, url = pcall(function()
				return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
			end)
			if ok then
				img.Image = url
			end
		end)
		x += 58
	end
	if animal then
		local vp = viewport(f, Animals.build(animal, mutation, 1), UDim2.fromOffset(60, 60))
		vp.Position = UDim2.fromOffset(x, 2)
		x += 62
	end
	if icon then
		new("TextLabel", { Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(52, 64), BackgroundTransparency = 1, Text = icon, TextSize = 36, Font = FONT, Parent = f })
		x += 52
	end
	local label = new("TextLabel", { Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x - 8, 1, 0), BackgroundTransparency = 1, Text = text, TextScaled = true, Font = FONT, TextColor3 = Color3.new(1, 1, 1), Parent = f })
	stroke(label, 2.5)
	local scale = new("UIScale", { Scale = 0.3, Parent = f })
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(seconds or 4, function()
		TweenService:Create(scale, TweenInfo.new(0.25), { Scale = 0 }):Play()
		task.wait(0.3)
		f:Destroy()
	end)
end

local function pop(label: GuiObject, amount: number?)
	local s = label:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = label })
	s.Scale = 1 + (amount or 0.25)
	TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- Numbers: 1234 -> 1.2K
local function short(n: number): string
	n = math.floor(n)
	if n >= 1e9 then
		return string.format("%.1fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(n)
end

-- Coins and carry
local shownCoins = 0
local function refreshCoins()
	local c = (player:GetAttribute("Coins") :: number?) or 0
	if c ~= shownCoins then
		pop(coinPill, if c > shownCoins then 0.2 else 0.1)
	end
	shownCoins = c
	coinLabel.Text = short(c)
end
player:GetAttributeChangedSignal("Coins"):Connect(refreshCoins)
refreshCoins()

local function carryList(p: Player): { { r: number, m: number, k: string } }
	local text = (p:GetAttribute("Carry") :: string?) or ""
	local list = {}
	for item in string.gmatch(text, "[^,]+") do
		local r, m, k = string.match(item, "^(%d+):(%d+):(.+)$")
		if r then
			table.insert(list, { r = tonumber(r) :: number, m = tonumber(m) :: number, k = k :: string })
		end
	end
	return list
end
local function basketSize(): number
	return Config.Upgrades.basket.values[(player:GetAttribute("Basket") :: number?) or 1]
end
local function refreshCarry()
	local n = #carryList(player)
	local cap = basketSize()
	carryLabel.Text = n .. "/" .. cap
	carryPill.BackgroundColor3 = if n >= cap then Color3.fromRGB(255, 120, 90) else Color3.fromRGB(120, 200, 255)
	pop(carryPill, 0.15)
end
player:GetAttributeChangedSignal("Carry"):Connect(refreshCarry)
player:GetAttributeChangedSignal("Basket"):Connect(refreshCarry)
refreshCarry()

-- My zoo
local function myPlot(): Model?
	local index = player:GetAttribute("Plot")
	return if index then plotsFolder:FindFirstChild("Plot" .. tostring(index)) :: Model? else nil
end
local function plotCf(plot: Model): CFrame
	local floor = plot:FindFirstChild("Floor") :: BasePart
	return floor.CFrame * CFrame.new(0, -0.2, 0)
end

-- Carried eggs stack up on every player's head
local stacks: { [Player]: { parts: { BasePart }, text: string } } = {}
local function eggColor(r: number, m: number): Color3
	if m == 1 then
		return Color3.fromRGB(255, 215, 70)
	end
	local ring = Config.Rings[r] or Config.Rings[1]
	return ring.egg[1]:Lerp(ring.egg[2], 0.35)
end
local rainbowParts: { BasePart } = {}
local function buildStack(p: Player)
	local old = stacks[p]
	local text = (p:GetAttribute("Carry") :: string?) or ""
	if old and old.text == text then
		return
	end
	if old then
		for _, part in old.parts do
			part:Destroy()
		end
	end
	local entry = { parts = {}, text = text }
	stacks[p] = entry
	local head = p.Character and p.Character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	for i, c in carryList(p) do
		local egg = new("Part", { Name = "Carried", Size = Vector3.new(1.3, 1.6, 1.3), Color = eggColor(c.r, c.m), Material = if c.m == 1 then Enum.Material.Metal else Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, CastShadow = false })
		new("SpecialMesh", { MeshType = Enum.MeshType.Sphere, Parent = egg })
		egg.CFrame = head.CFrame * CFrame.new(math.sin(i * 1.7) * 0.15, 1.1 + (i - 1) * 1.45, 0)
		new("WeldConstraint", { Part0 = head, Part1 = egg, Parent = egg })
		egg.Parent = p.Character
		if c.m == 2 then
			table.insert(rainbowParts, egg)
		end
		table.insert(entry.parts, egg)
	end
end
local function watchPlayer(p: Player)
	p:GetAttributeChangedSignal("Carry"):Connect(function()
		buildStack(p)
	end)
	p.CharacterAdded:Connect(function()
		stacks[p] = nil
		task.wait(0.5)
		buildStack(p)
	end)
	buildStack(p)
end
for _, p in Players:GetPlayers() do
	watchPlayer(p)
end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(function(p)
	stacks[p] = nil
end)

-- Billboards
local function billboard(adornee: BasePart, size: UDim2, offset: Vector3, maxDistance: number?): BillboardGui
	return new("BillboardGui", { Adornee = adornee, Size = size, StudsOffsetWorldSpace = offset, AlwaysOnTop = false, MaxDistance = maxDistance or 120, LightInfluence = 0, Parent = adornee })
end
local function bbText(parent: Instance, text: string, size: number, color: Color3?): TextLabel
	local l = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text, TextSize = size, Font = FONT, TextColor3 = color or Color3.new(1, 1, 1), Parent = parent })
	stroke(l, 3)
	return l
end

-- Plots: names, the pot, the pads, the nest eggs and the animals
type PlotView = {
	model: Model,
	cf: CFrame,
	animals: { [string]: { model: Model, home: Vector3, yaw: number, phase: number, level: number, mut: number, target: Vector3 } },
	nestEggs: { Model },
	zooText: string,
	nestText: string,
	sign: TextLabel?,
	pot: TextLabel?,
	pads: { [string]: TextLabel },
}
local views: { [Model]: PlotView } = {}
local ANIMAL_SPOTS = {}
-- Five rows across the back of the zoo, every other row shifted
for row, z in { 0, 5, 10, 15, 19.5 } do
	for _, x0 in { -18, -9, 0, 9, 18 } do
		local x = x0 + (row % 2) * 3
		-- Keep clear of the upgrade pads on the left
		if not (z < 13 and x < -11) then
			table.insert(ANIMAL_SPOTS, Vector3.new(x, 0, z))
		end
	end
end
local PAD_ICON = { basket = "🧺", shoes = "👟", nest = "🪺" }

local function padText(upgrade: string): string
	local level = (player:GetAttribute(if upgrade == "nest" then "NestLevel" else (upgrade:sub(1, 1):upper() .. upgrade:sub(2))) :: number?) or 1
	local price = Config.Upgrades[upgrade].prices[level]
	if not price then
		return PAD_ICON[upgrade] .. " ⭐"
	end
	return PAD_ICON[upgrade] .. " 💰" .. short(price)
end

local function setupPlot(plot: Model)
	local cf = plotCf(plot)
	local view: PlotView = { model = plot, cf = cf, animals = {}, nestEggs = {}, zooText = "", nestText = "", pads = {} }
	views[plot] = view
	local sign = plot:FindFirstChild("Sign") :: BasePart?
	if sign then
		local bb = billboard(sign, UDim2.fromOffset(220, 60), Vector3.new(0, 3.5, 0), 200)
		view.sign = bbText(bb, "", 30)
	end
	local potCoins = plot:FindFirstChild("PotCoins") :: BasePart?
	if potCoins then
		local bb = billboard(potCoins, UDim2.fromOffset(160, 50), Vector3.new(0, 3, 0), 90)
		view.pot = bbText(bb, "💰 0", 30, Color3.fromRGB(255, 230, 120))
	end
	for _, d in plot:GetChildren() do
		local up = d:GetAttribute("Upgrade")
		if up and d:IsA("BasePart") then
			local bb = billboard(d, UDim2.fromOffset(170, 56), Vector3.new(0, 3.5, 0), 70)
			view.pads[up] = bbText(bb, "", 30)
		end
	end
end
for _, plot in plotsFolder:GetChildren() do
	if plot:IsA("Model") then
		setupPlot(plot)
	end
end

local function refreshPads()
	local plot = myPlot()
	for model, view in views do
		for up, label in view.pads do
			label.Visible = model == plot
			if model == plot then
				label.Text = padText(up)
			end
		end
	end
end
for _, a in { "Basket", "Shoes", "NestLevel", "Plot" } do
	player:GetAttributeChangedSignal(a):Connect(refreshPads)
end
refreshPads()

local function syncAnimals(view: PlotView)
	local text = (view.model:GetAttribute("Zoo") :: string?) or "[]"
	if text == view.zooText then
		return
	end
	view.zooText = text
	local ok, list = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	if not ok or type(list) ~= "table" then
		return
	end
	local keep = {}
	for i, a in list do
		keep[a.id] = true
		local have = view.animals[a.id]
		if have and (have.level ~= a.l or have.mut ~= a.m) then
			have.model:Destroy()
			view.animals[a.id] = nil
			have = nil
		end
		if not have then
			local spot = ANIMAL_SPOTS[Config.AnimalById[a.id] and Config.AnimalById[a.id].index or i] or ANIMAL_SPOTS[1]
			local home = (view.cf * CFrame.new(spot)).Position
			local m = Animals.build(a.id, a.m, a.l)
			local hit = new("Part", { Name = "Hit", Size = Vector3.new(4, 4, 4), Transparency = 1, CanCollide = false, CanQuery = true, CanTouch = false, Anchored = true, Parent = m })
			hit.CFrame = CFrame.new(home + Vector3.new(0, 2, 0))
			m:PivotTo(CFrame.new(home))
			m.Parent = fx
			if a.l > 1 then
				local bb = new("BillboardGui", { Size = UDim2.fromOffset(90, 24), StudsOffsetWorldSpace = Vector3.new(0, 4.5 * Animals.scale(a.l), 0), MaxDistance = 60, LightInfluence = 0, Adornee = m.PrimaryPart, Parent = m })
				bbText(bb, string.rep("★", math.min(a.l - 1, 5)), 20, Color3.fromRGB(255, 220, 80))
			end
			if a.m == 2 then
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p.Name ~= "Eye" and p.Name ~= "Shine" and p.Name ~= "Hit" then
						table.insert(rainbowParts, p)
					end
				end
			end
			view.animals[a.id] = { model = m, home = home, yaw = math.random() * 6.28, phase = math.random() * 6.28, level = a.l, mut = a.m, target = home }
		end
	end
	for id, a in view.animals do
		if not keep[id] then
			a.model:Destroy()
			view.animals[id] = nil
		end
	end
end

local function syncNest(view: PlotView)
	local text = (view.model:GetAttribute("Nest") :: string?) or "[]"
	if text == view.nestText then
		return
	end
	view.nestText = text
	for _, e in view.nestEggs do
		e:Destroy()
	end
	view.nestEggs = {}
	local ok, list = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	if not ok or type(list) ~= "table" then
		return
	end
	local center = (view.cf * CFrame.new(Config.Spots.nest)).Position
	for i, e in list do
		if i > 7 then
			break
		end
		local special = e.k ~= "egg"
		local size = if i == 1 then 3.4 else 2.4
		if string.sub(e.k, 1, 3) == "big" then
			size += 0.8
		end
		local egg = Animals.egg(e.r, e.m, size)
		if e.k == "pianka" then
			for _, p in egg:GetDescendants() do
				if p:IsA("BasePart") then
					p.Color = if p.Name == "Shell" then Color3.fromRGB(40, 40, 48) else Color3.fromRGB(255, 210, 40)
				end
			end
		elseif e.k == "gift" or e.k == "gift7" then
			for _, p in egg:GetDescendants() do
				if p:IsA("BasePart") then
					p.Color = if p.Name == "Shell" then Color3.fromRGB(255, 110, 150) else Color3.fromRGB(255, 255, 255)
				end
			end
		end
		local off = if i == 1 then Vector3.zero else Vector3.new(math.cos(i * 1.3) * 2.6, 0, math.sin(i * 1.3) * 2.6)
		egg:PivotTo(CFrame.new(center + off + Vector3.new(0, 0.9, 0)))
		egg:SetAttribute("Special", special)
		egg.Parent = fx
		if e.m == 2 then
			for _, p in egg:GetDescendants() do
				if p:IsA("BasePart") then
					table.insert(rainbowParts, p)
				end
			end
		end
		table.insert(view.nestEggs, egg)
	end
end

local function refreshPlot(view: PlotView)
	local owner = view.model:GetAttribute("OwnerName")
	if view.sign then
		view.sign.Text = if owner then tostring(owner) else ""
	end
	if view.pot then
		local pot = (view.model:GetAttribute("Pot") :: number?) or 0
		view.pot.Text = "💰 " .. short(pot)
		view.pot.Visible = owner ~= nil
	end
	syncAnimals(view)
	syncNest(view)
end
for _, view in views do
	for _, a in { "OwnerName", "Pot", "Zoo", "Nest" } do
		view.model:GetAttributeChangedSignal(a):Connect(function()
			refreshPlot(view)
		end)
	end
	refreshPlot(view)
end

-- Gates I have not opened yet: a bar that only stops me, with a paw count on it
local bars: { [number]: { BasePart } } = {}
local function buildBars()
	local open = (player:GetAttribute("Rings") :: number?) or 1
	for ring, list in bars do
		if ring <= open then
			for _, b in list do
				b:Destroy()
			end
			bars[ring] = nil
		end
	end
	for _, top in (world:WaitForChild("Gates")):GetChildren() do
		local ring = top:GetAttribute("Ring")
		if top.Name == "GateTop" and ring and ring > open then
			bars[ring] = bars[ring] or {}
			local list = bars[ring]
			if #list < 4 then
				local cf = (top :: BasePart).CFrame * CFrame.new(0, -8, 0)
				local bar = new("Part", { Name = "LockedGate", Size = Vector3.new(19, 12, 1), CFrame = cf, Color = Config.Rings[ring].ground, Material = Enum.Material.ForceField, Anchored = true, CanCollide = true, Parent = fx })
				local bb = billboard(bar, UDim2.fromOffset(200, 70), Vector3.new(0, 1, 0), 150)
				local need = Config.Rings[ring].gate
				local label = bbText(bb, "🐾 0/" .. need, 34)
				bar:SetAttribute("Need", need)
				label.Name = "Count"
				table.insert(list, bar)
			end
		end
	end
end
local function refreshBars()
	local hatched = (player:GetAttribute("Hatched") :: number?) or 0
	for _, list in bars do
		for _, bar in list do
			local bb = bar:FindFirstChildOfClass("BillboardGui")
			local label = bb and bb:FindFirstChild("Count") :: TextLabel?
			if label then
				label.Text = "🐾 " .. math.min(hatched, bar:GetAttribute("Need") :: number) .. "/" .. tostring(bar:GetAttribute("Need"))
			end
		end
	end
end
player:GetAttributeChangedSignal("Rings"):Connect(function()
	buildBars()
	refreshBars()
end)
player:GetAttributeChangedSignal("Hatched"):Connect(refreshBars)
buildBars()
refreshBars()

-- My eggs on the island
type EggView = { data: any, model: Model, ring: BasePart, shadow: BasePart, landed: boolean }
local eggs: { [number]: EggView } = {}
local function addEgg(data: any)
	if eggs[data.id] then
		return
	end
	local model = Animals.egg(data.r, data.m, 2.6)
	local ground = Vector3.new(data.x, data.y, data.z)
	model:PivotTo(CFrame.new(ground + Vector3.new(0, Config.EggFallHeight, 0)))
	model.Parent = fx
	local ringPart = new("Part", { Name = "Spot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 5, 5), CFrame = CFrame.new(ground + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.Neon, Transparency = 0.4, Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Parent = fx })
	local shadow = new("Part", { Name = "Shadow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1, 1), CFrame = CFrame.new(ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(20, 20, 30), Transparency = 0.5, Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Parent = fx })
	if data.m == 2 then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(rainbowParts, p)
			end
		end
	end
	eggs[data.id] = { data = data, model = model, ring = ringPart, shadow = shadow, landed = false }
end

local function removeEgg(id: number, how: string)
	local e = eggs[id]
	if not e then
		return
	end
	eggs[id] = nil
	e.ring:Destroy()
	e.shadow:Destroy()
	local root = myRoot()
	if (how == "caught" or how == "air") and root then
		local n = #carryList(player)
		sound("Pop", 0.9, 0.9 + n * 0.08)
		if how == "air" then
			sound("Tink", 0.6, 1.3)
			local burst = new("Part", { Name = "Star", Size = Vector3.one * 0.5, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CFrame = e.model:GetPivot(), Parent = fx })
			local pe = new("ParticleEmitter", { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 240, 120)), Size = NumberSequence.new(1.2, 0), Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(10, 18), SpreadAngle = Vector2.new(180, 180), Rate = 0, Parent = burst })
			pe:Emit(30)
			task.delay(1.5, function()
				burst:Destroy()
			end)
		end
		local start = e.model:GetPivot()
		local t0 = os.clock()
		task.spawn(function()
			while os.clock() - t0 < 0.25 and e.model.Parent do
				local k = (os.clock() - t0) / 0.25
				local r = myRoot()
				local to = if r then r.Position + Vector3.new(0, 3, 0) else start.Position
				e.model:PivotTo(CFrame.new(start.Position:Lerp(to, k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0)))
				RunService.Heartbeat:Wait()
			end
			e.model:Destroy()
		end)
	else
		e.model:Destroy()
	end
end

-- The runaway egg: it has little legs and hops away
local runaway: { model: Model, points: { Vector3 }, start: number, step: number, lastHop: number }? = nil
local function clearRunaway(caught: boolean?)
	local rw = runaway
	if not rw then
		return
	end
	runaway = nil
	if caught then
		sound("Hatch3", 0.7)
		sound("Pop", 1, 1.4)
	else
		sound("Squeak", 0.6, 0.8)
	end
	rw.model:Destroy()
end
local function startRunaway(list: { { number } }, start: number, step: number)
	clearRunaway()
	local points = {}
	for _, v in list do
		table.insert(points, Vector3.new(v[1], v[2], v[3]))
	end
	local model = Animals.egg(1, 1, 3)
	for _, x in { -0.5, 0.5 } do
		local leg = new("Part", { Name = "Leg", Size = Vector3.new(0.3, 1, 0.3), Color = Color3.fromRGB(255, 160, 40), Anchored = true, CanCollide = false, CanQuery = false, Parent = model })
		leg.CFrame = CFrame.new(x, -0.4, 0)
		new("Part", { Name = "Foot", Size = Vector3.new(0.6, 0.25, 0.8), Color = Color3.fromRGB(255, 160, 40), Anchored = true, CanCollide = false, CanQuery = false, Parent = model, CFrame = CFrame.new(x, -0.9, -0.2) })
	end
	for _, x in { -0.45, 0.45 } do
		new("Part", { Name = "Eye", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, Color = Color3.fromRGB(30, 30, 36), Anchored = true, CanCollide = false, CanQuery = false, Parent = model, CFrame = CFrame.new(x, 2.1, -1.0) })
	end
	model.Parent = fx
	new("Sparkles", { SparkleColor = Color3.fromRGB(255, 230, 90), Parent = model.PrimaryPart })
	runaway = { model = model, points = points, start = start, step = step, lastHop = 0 }
	sound("Squeak", 0.8)
end

-- Big Egg
local bigModel: Model? = nil
local bigBeam: BasePart? = nil
local bigLabel: TextLabel? = nil
local bigBase: Vector3? = nil
local bigLanded = false
local function clearBig()
	if bigModel then
		bigModel:Destroy()
	end
	if bigBeam then
		bigBeam:Destroy()
	end
	bigModel, bigBeam, bigLabel, bigBase = nil, nil, nil, nil
	bigLanded = false
end
local function refreshBig()
	local pos = workspace:GetAttribute("BigEgg") :: Vector3?
	if not pos then
		return
	end
	if not bigModel then
		local ring = (workspace:GetAttribute("BigEggRing") :: number?) or 1
		local m = Animals.egg(ring, 1, 18)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "Spot" then
				p.Color = Color3.fromRGB(255, 120, 200)
				p.Material = Enum.Material.Neon
			end
		end
		m:PivotTo(CFrame.new(pos + Vector3.new(0, 140, 0)))
		m.Parent = fx
		bigModel = m
		bigBase = pos
		bigBeam = new("Part", { Name = "Beam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(400, 6, 6), CFrame = CFrame.new(pos + Vector3.new(0, 200, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 230, 120), Material = Enum.Material.Neon, Transparency = 0.55, Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Parent = fx })
		local bb = billboard(m.PrimaryPart :: BasePart, UDim2.fromOffset(240, 70), Vector3.new(0, 14, 0), 600)
		bb.AlwaysOnTop = true
		bigLabel = bbText(bb, "👣 0   👥 0", 34)
		sound("Whistle", 0.9)
		sound("BigEgg", 0.8)
	end
	if bigLabel then
		bigLabel.Text = "👣 " .. tostring(workspace:GetAttribute("BigEggStomps") or 0) .. "   👥 " .. tostring(workspace:GetAttribute("BigEggPlayers") or 0)
	end
end
for _, a in { "BigEgg", "BigEggStomps", "BigEggPlayers" } do
	workspace:GetAttributeChangedSignal(a):Connect(refreshBig)
end
refreshBig()

-- Pianka runs around the island
local piankaModel: Model? = nil
local lastPaw = 0
local function refreshPianka()
	local info = workspace:GetAttribute("Pianka") :: Vector3?
	if not info then
		if piankaModel then
			piankaModel:Destroy()
			piankaModel = nil
		end
		return
	end
	if not piankaModel then
		local m = Animals.build("Pianka", 0, 1)
		m.Parent = fx
		piankaModel = m
		sound("V_Pianka", 1)
		toast("🐈‍⬛", "!", Color3.fromRGB(60, 50, 80), 4)
	end
end
workspace:GetAttributeChangedSignal("Pianka"):Connect(refreshPianka)
refreshPianka()

-- Weather: sky, color and music
local rainbowArc: Model? = nil
local function buildRainbow(): Model
	local m = new("Model", { Name = "Rainbow" })
	local colors = { Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 160, 60), Color3.fromRGB(255, 230, 80), Color3.fromRGB(100, 220, 100), Color3.fromRGB(80, 170, 255), Color3.fromRGB(150, 100, 255) }
	for i, c in colors do
		local r = 420 - i * 14
		for k = 0, 23 do
			local a = k / 23 * math.pi
			local pos = Vector3.new(math.cos(a) * r, math.sin(a) * r - 60, 600)
			new("Part", { Size = Vector3.new(14, 60, 14), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, a), Color = c, Material = Enum.Material.Neon, Transparency = 0.35, Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Parent = m })
		end
	end
	return m
end
local function refreshWeather()
	local w = workspace:GetAttribute("Weather")
	local goal = { Brightness = 2.6, OutdoorAmbient = Color3.fromRGB(140, 140, 155) }
	if w == "sun" then
		goal = { Brightness = 3.4, OutdoorAmbient = Color3.fromRGB(200, 170, 110) }
		sound("Sun", 0.8)
		toast("☀️", "x2", Color3.fromRGB(255, 180, 40), 4)
	elseif w == "rainbow" then
		goal = { Brightness = 3, OutdoorAmbient = Color3.fromRGB(170, 150, 200) }
		sound("Rainbow", 0.8)
		sound("Rain", 0.5)
		toast("🌈", "x5", Color3.fromRGB(170, 110, 255), 4)
		if not rainbowArc then
			local arc = buildRainbow()
			arc.Parent = fx
			rainbowArc = arc
		end
	end
	if w ~= "rainbow" and rainbowArc then
		rainbowArc:Destroy()
		rainbowArc = nil
	end
	pcall(function()
		TweenService:Create(Lighting, TweenInfo.new(2), goal):Play()
	end)
end
workspace:GetAttributeChangedSignal("Weather"):Connect(refreshWeather)
refreshWeather()

-- Confetti and animal pops
local CONFETTI = { Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 210, 60), Color3.fromRGB(90, 200, 255), Color3.fromRGB(130, 230, 110), Color3.fromRGB(200, 120, 255) }
local function confetti(at: Vector3, count: number)
	local holder = new("Part", { Size = Vector3.one, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CFrame = CFrame.new(at), Parent = fx })
	for i, c in CONFETTI do
		local pe = new("ParticleEmitter", { Color = ColorSequence.new(c), Size = NumberSequence.new(0.5), Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(16, 28), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -30, 0), RotSpeed = NumberRange.new(-200, 200), Rotation = NumberRange.new(0, 360), Rate = 0, EmissionDirection = Enum.NormalId.Top, Parent = holder })
		pe:Emit(math.ceil(count / #CONFETTI))
		local _ = i
	end
	task.delay(2.5, function()
		holder:Destroy()
	end)
end

local function hatchFx(plotIndex: number, id: string, mutation: number, level: number, isNew: boolean)
	local plot = plotsFolder:FindFirstChild("Plot" .. plotIndex) :: Model?
	if not plot then
		return
	end
	local mine = plotIndex == player:GetAttribute("Plot")
	local cf = plotCf(plot)
	local nest = (cf * CFrame.new(Config.Spots.nest)).Position
	local a = Config.AnimalById[id]
	local rarity = if a then a.rarity else 1
	local floor = plot:FindFirstChild("Floor") :: BasePart
	sound("Crack", if mine then 1 else 0.5, 1, floor, 120)
	sound("Hatch" .. math.clamp(rarity + (if mutation > 0 then 1 else 0), 1, 5), if mine then 0.9 else 0.4, 1, if mine then nil else floor, 140)
	task.delay(0.35, function()
		sound(a and a.voice or "V_Chick", if mine then 1 else 0.6, 1, floor, 120)
	end)
	confetti(nest + Vector3.new(0, 2, 0), if rarity >= 4 or mutation > 0 then 80 else 30)
	-- The baby pops out of the nest big, then walks to its spot
	local m = Animals.build(id, mutation, 1)
	m:PivotTo(CFrame.new(nest + Vector3.new(0, 1, 0)) * CFrame.Angles(0, math.rad(180), 0))
	m.Parent = fx
	local t0 = os.clock()
	task.spawn(function()
		while os.clock() - t0 < 1.4 and m.Parent do
			local k = (os.clock() - t0) / 1.4
			local hop = math.abs(math.sin(k * math.pi * 3)) * 2.5 * (1 - k)
			m:PivotTo(CFrame.new(nest + Vector3.new(0, 1 + hop, 0)) * CFrame.Angles(0, math.rad(180) + k * math.pi * 2, 0))
			RunService.Heartbeat:Wait()
		end
		m:Destroy()
	end)
	if mine then
		local name = if isNew then "✨" else "⭐" .. level
		toast(nil, name, Config.Rarity[rarity].color, 2.5, id, mutation)
	end
end

-- Server messages
event.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any, d: any, e: any)
	if kind == "egg" then
		addEgg(a)
	elseif kind == "gone" then
		removeEgg(a, b)
	elseif kind == "nested" then
		sound("Drop", 1)
	elseif kind == "hatch" then
		hatchFx(a, b, c, d, e)
	elseif kind == "shower" then
		sound("Shower", 0.9)
		local plot = myPlot()
		if plot then
			local at = (plotCf(plot) * CFrame.new(Config.Spots.pot)).Position
			local holder = new("Part", { Size = Vector3.one, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CFrame = CFrame.new(at + Vector3.new(0, 4, 0)), Parent = fx })
			local pe = new("ParticleEmitter", { Color = ColorSequence.new(Color3.fromRGB(255, 210, 60)), Size = NumberSequence.new(0.9), Lifetime = NumberRange.new(0.8, 1.2), Speed = NumberRange.new(14, 22), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -40, 0), Rate = 0, EmissionDirection = Enum.NormalId.Top, Parent = holder })
			pe:Emit(math.clamp(math.floor(a / 5), 10, 60))
			task.delay(2, function()
				holder:Destroy()
			end)
		end
	elseif kind == "buy" then
		if b then
			sound("Buy", 1)
			confetti((myRoot() or { Position = Vector3.zero } :: any).Position, 30)
		else
			sound("Nope", 0.8)
		end
	elseif kind == "gate" then
		sound("Gate", 1)
		toast("🔓", Config.Rings[a].name, Config.Rings[a].ground, 4)
	elseif kind == "rare" then
		sound("Star", if a == player.UserId then 0.9 else 0.5)
		toast(nil, tostring(b), Color3.fromRGB(150, 90, 255), 5, c, d, a)
		local cc = Lighting:FindFirstChild("RareFlash") or new("ColorCorrectionEffect", { Name = "RareFlash", Parent = Lighting })
		cc.TintColor = Color3.fromRGB(255, 230, 255)
		cc.Brightness = 0.25
		TweenService:Create(cc, TweenInfo.new(1.5), { Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	elseif kind == "stomp" then
		sound("Boing", 0.8, 1 + (b % 6) * 0.05)
		if bigModel then
			local m = bigModel
			local base = bigBase or m:GetPivot().Position
			local t0 = os.clock()
			task.spawn(function()
				while os.clock() - t0 < 0.3 and m.Parent do
					local k = (os.clock() - t0) / 0.3
					m:PivotTo(CFrame.new(base) * CFrame.Angles(math.sin(k * 30) * 0.06 * (1 - k), 0, math.cos(k * 25) * 0.06 * (1 - k)))
					RunService.Heartbeat:Wait()
				end
			end)
		end
	elseif kind == "bigcrack" then
		sound("Crack", 1, 0.7)
		sound("Party", 0.9)
		confetti(a + Vector3.new(0, 8, 0), 140)
		clearBig()
	elseif kind == "bigprize" then
		toast(if a > 0 then "🥚" else "🙂", if a > 0 then string.rep("⭐", a) else "🥚", if a > 0 then Color3.fromRGB(255, 180, 60) else Color3.fromRGB(120, 180, 255), 4)
	elseif kind == "runaway" then
		if a then
			startRunaway(a, b, c)
		else
			clearRunaway(b)
		end
	elseif kind == "piankacaught" then
		sound("V_Pianka", if a == player.UserId then 1 else 0.5)
		if a == player.UserId then
			sound("Hatch5", 0.8)
			toast("🐈‍⬛", "!!!", Color3.fromRGB(60, 50, 80), 4)
		end
	elseif kind == "daily" then
		sound("Hatch3", 0.8)
		toast("🎁", "🔥" .. tostring(a), Color3.fromRGB(255, 110, 150), 5)
	elseif kind == "welcome" then
		toast("💰", "+" .. short(a), Color3.fromRGB(255, 190, 50), 5)
	elseif kind == "tutorial" then
		player:SetAttribute("TutorialStep", 1)
	end
end)

-- Buttons
local function tapEgg()
	event:FireServer("tap")
	sound("Tink", 0.8, 0.9 + math.random() * 0.3)
	tapScale.Scale = 0.85
	TweenService:Create(tapScale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end
tapButton.Activated:Connect(tapEgg)

local flying = false
local function flyHome()
	local root = myRoot()
	local plot = myPlot()
	if flying or not root or not plot then
		return
	end
	flying = true
	local from = root.Position
	local cf = plotCf(plot)
	local to = (cf * CFrame.new(Config.Spots.spawn + Vector3.new(0, 3, 0))).Position
	local look = (cf * CFrame.new(Config.Spots.nest)).Position
	sound("Boing", 1)
	sound("Whoosh", 0.8)
	local dist = (flat(to) - flat(from)).Magnitude
	local time = math.clamp(dist / 120, 1.2, 3)
	local height = math.clamp(dist * 0.35, 30, 140)
	root.Anchored = true
	local t0 = os.clock()
	while os.clock() - t0 < time do
		local k = (os.clock() - t0) / time
		local p = from:Lerp(to, k) + Vector3.new(0, math.sin(k * math.pi) * height, 0)
		root.CFrame = CFrame.lookAt(p, Vector3.new(look.X, p.Y, look.Z))
		RunService.Heartbeat:Wait()
	end
	root.CFrame = CFrame.lookAt(to, Vector3.new(look.X, to.Y, look.Z))
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	sound("Drop", 0.8)
	flying = false
end
homeButton.Activated:Connect(function()
	sound("Click", 0.8)
	task.spawn(flyHome)
end)

-- The Zoo Book: every animal, colored in when you have it
local book = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.new(0.92, 0, 0.8, 0), BackgroundColor3 = Color3.fromRGB(255, 245, 230), Visible = false, Parent = gui })
corner(book, 24)
stroke(book, 4)
new("UISizeConstraint", { MaxSize = Vector2.new(640, 460), Parent = book })
local closeBook = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -8), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Color3.fromRGB(255, 110, 110), Text = "✖", TextSize = 28, Font = FONT, TextColor3 = Color3.new(1, 1, 1), Parent = book })
corner(closeBook, 26)
stroke(closeBook)
local grid = new("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 1, -24), BackgroundTransparency = 1, Parent = book })
local function fillBook()
	for _, ch in grid:GetChildren() do
		ch:Destroy()
	end
	local plot = myPlot()
	local have: { [string]: any } = {}
	if plot then
		local ok, list = pcall(function()
			return HttpService:JSONDecode((plot:GetAttribute("Zoo") :: string?) or "[]")
		end)
		if ok then
			for _, a in list do
				have[a.id] = a
			end
		end
	end
	local rows = #Config.Rings + 1
	for ri, ring in Config.Rings do
		local full = true
		local row = new("Frame", { Position = UDim2.fromScale(0, (ri - 1) / rows), Size = UDim2.fromScale(1, 1 / rows), BackgroundColor3 = ring.ground, BackgroundTransparency = 0.3, Parent = grid })
		corner(row, 14)
		local col = 0
		for _, a in Config.Animals do
			if a.ring == ri and a.rarity <= 4 then
				local got = have[a.id]
				full = full and got ~= nil
				local cell = new("Frame", { Position = UDim2.new(0.12 + col * 0.21, 0, 0, 0), Size = UDim2.new(0.2, 0, 1, 0), BackgroundTransparency = 1, Parent = row })
				viewport(cell, Animals.build(a.id, if got then got.m else 0, 1), UDim2.fromScale(1, 1), got == nil)
				local tag = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.fromOffset(40, 10), BackgroundColor3 = Config.Rarity[a.rarity].color, Parent = cell })
				corner(tag, 5)
				if got and got.l > 1 then
					local l = new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(40, 20), BackgroundTransparency = 1, Text = "⭐" .. got.l, TextScaled = true, Font = FONT, TextColor3 = Color3.fromRGB(255, 220, 80), Parent = cell })
					stroke(l, 2)
				end
				col += 1
			end
		end
		new("TextLabel", { Size = UDim2.new(0.11, 0, 1, 0), BackgroundTransparency = 1, Text = if full then "👑" else "", TextScaled = true, Font = FONT, Parent = row })
	end
	-- The secret
	local secret = new("Frame", { Position = UDim2.fromScale(0.4, (rows - 1) / rows), Size = UDim2.fromScale(0.2, 1 / rows), BackgroundTransparency = 1, Parent = grid })
	viewport(secret, Animals.build("Pianka", 0, 1), UDim2.fromScale(1, 1), have.Pianka == nil)
end
bookButton.Activated:Connect(function()
	sound("Click", 0.8)
	book.Visible = not book.Visible
	if book.Visible then
		fillBook()
	end
end)
closeBook.Activated:Connect(function()
	sound("Click", 0.8)
	book.Visible = false
end)

-- Tap an animal for a heart and its voice
local function heartAt(at: Vector3)
	local holder = new("Part", { Size = Vector3.one, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CFrame = CFrame.new(at), Parent = fx })
	local bb = new("BillboardGui", { Size = UDim2.fromOffset(60, 60), AlwaysOnTop = true, LightInfluence = 0, Parent = holder })
	local l = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "💖", TextScaled = true, Parent = bb })
	TweenService:Create(bb, TweenInfo.new(1), { StudsOffsetWorldSpace = Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(1), { TextTransparency = 1 }):Play()
	task.delay(1.1, function()
		holder:Destroy()
	end)
end
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local ray = camera:ViewportPointToRay(input.Position.X, input.Position.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { fx }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 200, params)
	if hit and hit.Instance.Name == "Hit" then
		local model = hit.Instance.Parent
		local id = model and model:GetAttribute("Animal")
		if id then
			sound(Config.AnimalById[id].voice, 0.9, 0.95 + math.random() * 0.15, hit.Instance, 80)
			sound("Heart", 0.6)
			heartAt(hit.Instance.Position + Vector3.new(0, 2, 0))
		end
	end
end)

-- The guide for a new zoo: an arrow to the next thing to do
local guide = new("Part", { Name = "Guide", Size = Vector3.new(2.4, 2.4, 2.4), Color = Color3.fromRGB(255, 240, 90), Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Transparency = 1, Parent = fx })
local guideBb = billboard(guide, UDim2.fromOffset(80, 80), Vector3.zero, 400)
guideBb.AlwaysOnTop = true
local guideText = bbText(guideBb, "⬇️", 60)
guideText.Visible = false
local function guideTarget(): Vector3?
	local step = player:GetAttribute("TutorialStep")
	if not step then
		return nil
	end
	local plot = myPlot()
	if not plot then
		return nil
	end
	local cf = plotCf(plot)
	local carrying = #carryList(player)
	local nestText = (plot:GetAttribute("Nest") :: string?) or "[]"
	local hatched = (player:GetAttribute("Hatched") :: number?) or 0
	if hatched == 0 then
		if carrying > 0 and next(eggs) == nil or carrying >= 3 then
			return (cf * CFrame.new(Config.Spots.nest)).Position
		end
		if nestText ~= "[]" then
			return nil
		end
		local root = myRoot()
		local best, bestD = nil, math.huge
		for _, e in eggs do
			local p = Vector3.new(e.data.x, e.data.y, e.data.z)
			local d = if root then (p - root.Position).Magnitude else 0
			if d < bestD then
				best, bestD = p, d
			end
		end
		return best
	end
	if carrying > 0 then
		return (cf * CFrame.new(Config.Spots.nest)).Position
	end
	local coins = (player:GetAttribute("Coins") :: number?) or 0
	local pot = (plot:GetAttribute("Pot") :: number?) or 0
	if coins < Config.Upgrades.basket.prices[1] and pot >= 1 and ((player:GetAttribute("Basket") :: number?) or 1) == 1 then
		return (cf * CFrame.new(Config.Spots.pot)).Position
	end
	if ((player:GetAttribute("Basket") :: number?) or 1) == 1 then
		if coins >= Config.Upgrades.basket.prices[1] then
			return (cf * CFrame.new(Config.Spots.basket)).Position
		end
		return nil
	end
	player:SetAttribute("TutorialStep", nil)
	return nil
end

-- Every frame
local hue = 0
local lastNear = 0
local animTick = 0
RunService.RenderStepped:Connect(function(dt: number)
	local t = now()
	local clock = os.clock()
	local root = myRoot()
	-- Falling and waiting eggs
	for _, e in eggs do
		local d = e.data
		local ground = Vector3.new(d.x, d.y, d.z)
		local left = d.land - t
		if left > 0 then
			local k = math.clamp(left / Config.EggFallTime, 0, 1)
			local h = Config.EggFallHeight * k * k
			e.model:PivotTo(CFrame.new(ground + Vector3.new(0, h, 0)) * CFrame.Angles(0, clock * 3, 0))
			local s = 1 + (1 - k) * 3.5
			e.shadow.Size = Vector3.new(0.1, s, s)
			e.ring.Transparency = 0.2 + 0.3 * math.abs(math.sin(clock * 8))
		else
			if not e.landed then
				e.landed = true
				e.shadow.Size = Vector3.new(0.1, 2.6, 2.6)
				if root and (flat(ground) - flat(root.Position)).Magnitude < 90 then
					sound("Drop", 0.35, 1.3, e.model.PrimaryPart, 60)
				end
			end
			local wob = math.sin(clock * 5 + d.id) * 0.12
			e.model:PivotTo(CFrame.new(ground) * CFrame.Angles(wob, d.id, wob * 0.5))
			e.ring.Transparency = 0.45 + 0.25 * math.sin(clock * 3 + d.id)
			-- Fading out near the end
			if d.die - t < 5 then
				e.ring.Transparency = 0.5 + 0.5 * math.abs(math.sin(clock * 10))
			end
		end
	end
	-- The runaway egg hops
	local rw = runaway
	if rw then
		local k = (t - rw.start) / rw.step
		local i = math.floor(k)
		if i >= 0 and i < #rw.points - 1 then
			local f = k - i
			local a, b = rw.points[i + 1], rw.points[i + 2]
			local hop = math.abs(math.sin(f * math.pi * 2)) * 2.2
			local p = a:Lerp(b, f) + Vector3.new(0, hop + 0.9, 0)
			local dir = flat(b - a)
			rw.model:PivotTo(if dir.Magnitude > 0.1 then CFrame.lookAt(p, p + dir) else CFrame.new(p))
			if hop < 0.15 and clock - rw.lastHop > 0.2 then
				rw.lastHop = clock
				sound("Hop", 0.5, 1, rw.model.PrimaryPart, 80)
			end
		end
	end
	-- Big Egg falls, then waits for stomps
	local bm = bigModel
	if bm and bigBase then
		local land = (workspace:GetAttribute("BigEggLand") :: number?) or t
		if t < land then
			local k = math.clamp((land - t) / 3, 0, 1)
			bm:PivotTo(CFrame.new(bigBase + Vector3.new(0, 140 * k * k, 0)) * CFrame.Angles(0, clock, 0))
		elseif not bigLanded then
			bigLanded = true
			bm:PivotTo(CFrame.new(bigBase))
			sound("Boom", 1, 1, bm.PrimaryPart, 400)
			confetti(bigBase + Vector3.new(0, 2, 0), 40)
		end
	end
	-- Pianka
	local info = workspace:GetAttribute("Pianka") :: Vector3?
	local pm = piankaModel
	if info and pm then
		local start = (workspace:GetAttribute("PiankaStart") :: number?) or t
		local at = Config.piankaAt(info.X, info.Y, info.Z, t - start)
		local ahead = Config.piankaAt(info.X, info.Y, info.Z, t - start + 0.2)
		local y = 0.2 + math.abs(math.sin(clock * 12)) * 0.4
		pm:PivotTo(CFrame.lookAt(at + Vector3.new(0, y, 0), ahead + Vector3.new(0, y, 0)))
		if clock - lastPaw > 0.35 then
			lastPaw = clock
			local paw = new("Part", { Name = "Paw", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1.2, 1.2), CFrame = CFrame.new(at + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 220, 60), Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Parent = fx })
			TweenService:Create(paw, TweenInfo.new(8), { Transparency = 1 }):Play()
			task.delay(8, function()
				paw:Destroy()
			end)
		end
	end
	-- Rainbow things shimmer
	hue = (hue + dt * 0.25) % 1
	for i = #rainbowParts, 1, -1 do
		local p = rainbowParts[i]
		if not p.Parent then
			table.remove(rainbowParts, i)
		else
			p.Color = Color3.fromHSV((hue + i * 0.07) % 1, 0.55, 1)
		end
	end
	-- Zoo animals wander a little, only near zoos move
	animTick += dt
	if animTick > 1 / 30 then
		local step = animTick
		animTick = 0
		for _, view in views do
			local center = view.cf.Position
			if root and (center - root.Position).Magnitude < 170 then
				for _, a in view.animals do
					a.phase += step
					if (a.target - flat(a.model:GetPivot().Position) - Vector3.new(0, a.home.Y, 0)).Magnitude < 0.3 or math.random() < 0.004 then
						a.target = a.home + Vector3.new(math.random() * 5 - 2.5, 0, math.random() * 5 - 2.5)
					end
					local pos = a.model:GetPivot().Position
					local to = Vector3.new(a.target.X, a.home.Y, a.target.Z)
					local d = to - Vector3.new(pos.X, a.home.Y, pos.Z)
					local move = if d.Magnitude > 0.05 then d.Unit * math.min(d.Magnitude, step * 3) else Vector3.zero
					local base = Vector3.new(pos.X, a.home.Y, pos.Z) + move
					if move.Magnitude > 0 then
						a.yaw = math.atan2(-move.X, -move.Z)
					end
					local float = (a.model:GetAttribute("Float") :: number?) or 0
					local hop = if move.Magnitude > 0 then math.abs(math.sin(a.phase * 9)) * 0.5 else math.abs(math.sin(a.phase * 2)) * 0.12
					a.model:PivotTo(CFrame.new(base + Vector3.new(0, hop + float + math.sin(a.phase * 1.5) * float * 0.2, 0)) * CFrame.Angles(0, a.yaw, 0))
				end
				-- The front egg in the nest wobbles more as it gets ready
				local first = view.nestEggs[1]
				if first then
					local progress = (view.model:GetAttribute("NestProgress") :: number?) or 0
					local base = (view.cf * CFrame.new(Config.Spots.nest)).Position + Vector3.new(0, 0.9, 0)
					local w = 0.05 + progress * 0.25
					first:PivotTo(CFrame.new(base) * CFrame.Angles(math.sin(clock * (8 + progress * 14)) * w, 0, math.cos(clock * (7 + progress * 12)) * w))
				end
			end
		end
	end
	-- The tap button shows next to my nest when an egg waits
	local plot = myPlot()
	local nearNest = false
	if plot and root then
		local nest = (plotCf(plot) * CFrame.new(Config.Spots.nest)).Position
		nearNest = (flat(nest) - flat(root.Position)).Magnitude < 15 and ((plot:GetAttribute("Nest") :: string?) or "[]") ~= "[]"
	end
	tapButton.Visible = nearNest
	if nearNest then
		tapButton.Rotation = math.sin(clock * 6) * 6
		if clock - lastNear > 3 then
			lastNear = clock
		end
	end
	-- Bounce pads take me home
	if root and not flying then
		for _, pad in (world:FindFirstChild("BouncePads") :: Folder):GetChildren() do
			if pad:IsA("BasePart") and (flat(pad.Position) - flat(root.Position)).Magnitude < 3.4 and math.abs(pad.Position.Y - root.Position.Y) < 5 then
				task.spawn(flyHome)
				break
			end
		end
	end
	-- Event badge
	local weather = workspace:GetAttribute("Weather")
	local bigOn = workspace:GetAttribute("BigEgg") ~= nil
	local piankaOn = info ~= nil
	badge.Visible = weather ~= nil or bigOn or piankaOn
	if bigOn then
		badgeIcon.Text = "🥚"
		local ends = (workspace:GetAttribute("BigEggEnds") :: number?) or t
		badgeBar.Size = UDim2.fromOffset(96 * math.clamp((ends - t) / (Config.BigEggTime + 3), 0, 1), 10)
	elseif piankaOn then
		badgeIcon.Text = "🐈‍⬛"
		local start = (workspace:GetAttribute("PiankaStart") :: number?) or t
		badgeBar.Size = UDim2.fromOffset(96 * math.clamp(1 - (t - start) / Config.PiankaTime, 0, 1), 10)
	elseif weather then
		badgeIcon.Text = if weather == "sun" then "☀️" else "🌈"
		local untilT = (workspace:GetAttribute("WeatherUntil") :: number?) or t
		badgeBar.Size = UDim2.fromOffset(96 * math.clamp((untilT - t) / 70, 0, 1), 10)
	end
	-- Party music for shared moments
	local wantParty = weather ~= nil or bigOn or piankaOn
	if wantParty ~= partyOn then
		partyOn = wantParty
		if music then
			TweenService:Create(music, TweenInfo.new(1.5), { Volume = if partyOn then 0 else 0.35 }):Play()
		end
		if party then
			if partyOn then
				party.TimePosition = 0
			end
			TweenService:Create(party, TweenInfo.new(1.5), { Volume = if partyOn then 0.4 else 0 }):Play()
		end
	end
	-- The guide arrow
	local target = guideTarget()
	if target then
		guide.CFrame = CFrame.new(target + Vector3.new(0, 7 + math.abs(math.sin(clock * 4)) * 1.5, 0))
		guideText.Visible = true
	else
		guideText.Visible = false
		-- Point at the Big Egg or Pianka when they are out
		local bp = workspace:GetAttribute("BigEgg") :: Vector3?
		if bp then
			guide.CFrame = CFrame.new(bp + Vector3.new(0, 30 + math.abs(math.sin(clock * 3)) * 3, 0))
			guideText.Visible = true
		end
	end
end)

-- Ready
player:SetAttribute("ClientReady", true)
