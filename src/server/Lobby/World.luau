-- Builds Crow Pine Hold from LobbyData (m4-spec 4.2, 4.3). Part-built, no asset ids (A4).
-- Gate state lives in attributes on each gate model; clients colour rings and banners from them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local L = require(ReplicatedStorage.Shared.LobbyData)
local Maps = require(ReplicatedStorage.Shared.Maps)

local World = {}
World.folder = nil :: Folder?
World.gates = {} :: { [string]: Model }

local C = Color3.fromRGB
local STONE = C(74, 72, 70)
local STONE_DK = C(44, 42, 42)
local LACQUER = C(150, 30, 26)
local INK = C(18, 18, 22)
local PAPER = C(244, 236, 220)

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = true
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function at(rel: Vector3): Vector3
	return L.world(rel)
end

local function buildFloor(f: Folder)
	local r = L.FLOOR_RADIUS
	-- Disc: a cylinder on its side, top at y = 0.
	part(f, {
		Name = "Floor",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, r * 2, r * 2),
		CFrame = CFrame.new(at(Vector3.new(0, -1, 0))) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Slate,
		Color = STONE,
	})
	-- A paler path from the spawn to the gates.
	part(f, {
		Name = "Path",
		Size = Vector3.new(10, 0.1, 70),
		CFrame = CFrame.new(at(Vector3.new(0, 0.05, 5))),
		Material = Enum.Material.Cobblestone,
		Color = C(104, 98, 92),
		CanCollide = false,
		CastShadow = false,
	})
	-- Edge: a low wall of 48 segments and an invisible wall above it.
	local n = 48
	local seg = 2 * math.pi * r / n + 0.4
	for i = 1, n do
		local a = (i - 0.5) / n * 2 * math.pi
		local p = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local cf = CFrame.lookAt(at(p), at(Vector3.zero)) -- faces the centre
		part(f, { Name = "Edge", Size = Vector3.new(seg, L.EDGE_HEIGHT, 1.5), CFrame = cf * CFrame.new(0, L.EDGE_HEIGHT / 2, 0), Material = Enum.Material.Cobblestone, Color = STONE_DK })
		part(f, { Name = "EdgeAir", Size = Vector3.new(seg, L.EDGE_INVISIBLE, 1), CFrame = cf * CFrame.new(0, L.EDGE_HEIGHT + L.EDGE_INVISIBLE / 2, 0), Transparency = 1, CastShadow = false })
	end
end

local function buildWall(f: Folder)
	local w = L.WALL
	local base = at(w.pos)
	part(f, { Name = "BannerWall", Size = Vector3.new(w.width, w.height, 1.5), CFrame = CFrame.new(base + Vector3.new(0, w.height / 2, 0)), Material = Enum.Material.Plaster, Color = PAPER })
	part(f, { Name = "WallCap", Size = Vector3.new(w.width + 2, 1, 3), CFrame = CFrame.new(base + Vector3.new(0, w.height + 0.5, 0)), Material = Enum.Material.Wood, Color = INK })
	-- The clan stroke mark: an open ink circle (enso) of 20 dabs, gap at the top right.
	for i = 1, 20 do
		local a = math.rad(70 + i * 15)
		local p = base + Vector3.new(math.cos(a) * 4.2, w.height / 2 + math.sin(a) * 4.2, 0.85)
		part(f, { Name = "Mark", Size = Vector3.new(1.6 - i * 0.03, 0.9, 0.2), CFrame = CFrame.new(p) * CFrame.Angles(0, 0, a + math.pi / 2), Material = Enum.Material.SmoothPlastic, Color = INK, CanCollide = false, CastShadow = false })
	end
end

local function buildGate(f: Folder, g: any): Model
	local m = Instance.new("Model")
	m.Name = "Gate" .. g.id
	local c = at(g.pos)
	local gap = L.gapDir(g)
	local gapAngle = math.atan2(gap.Z, gap.X)
	-- Ring: 24 thin arcs over 330 degrees, one 30 degree gap facing the spawn.
	local span = math.rad(360 - L.RING_GAP)
	local step = span / L.RING_ARCS
	local len = L.RING_RADIUS * step * 0.86
	for i = 1, L.RING_ARCS do
		local a = gapAngle + math.rad(L.RING_GAP / 2) + (i - 0.5) * step
		local p = c + Vector3.new(math.cos(a) * L.RING_RADIUS, 0.1, math.sin(a) * L.RING_RADIUS)
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local arc = part(m, {
			Name = "Arc",
			Size = Vector3.new(len, 0.2, 0.7),
			CFrame = CFrame.lookAt(p, p + tangent) * CFrame.Angles(0, math.pi / 2, 0),
			Material = Enum.Material.Neon,
			Color = PAPER,
			CanCollide = false,
			CastShadow = false,
		})
		arc:SetAttribute("Ring", true)
	end
	-- Standing marks: 4 flat stones.
	for i, rel in L.marks(g) do
		part(m, { Name = "Mark" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2.6, 2.6), CFrame = CFrame.new(at(rel) + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2), Material = Enum.Material.Slate, Color = STONE_DK, CanCollide = false })
	end
	-- Torii behind the ring, facing the spawn.
	local back = c - gap * L.TORII_BACK
	local side = Vector3.new(-gap.Z, 0, gap.X)
	local face = CFrame.lookAt(back, back + gap)
	for _, s in { -1, 1 } do
		part(m, { Name = "Post", Shape = Enum.PartType.Cylinder, Size = Vector3.new(11, 1.3, 1.3), CFrame = CFrame.new(back + side * 5.5 * s + Vector3.new(0, 5.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Material = Enum.Material.Wood, Color = LACQUER })
	end
	part(m, { Name = "Kasagi", Size = Vector3.new(15, 1, 1.6), CFrame = face * CFrame.new(0, 11.3, 0), Material = Enum.Material.Wood, Color = INK })
	part(m, { Name = "Nuki", Size = Vector3.new(12.5, 0.7, 0.9), CFrame = face * CFrame.new(0, 9, 0), Material = Enum.Material.Wood, Color = LACQUER })
	-- Banner anchor: a BillboardGui 12 studs up; clients write line 2 from attributes.
	local anchor = part(m, { Name = "Banner", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(c + Vector3.new(0, L.BANNER_HEIGHT, 0)), Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
	local bb = Instance.new("BillboardGui")
	bb.Name = "Board"
	bb.Size = UDim2.fromOffset(260, 64)
	bb.MaxDistance = 160
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	bb.Parent = anchor
	local function label(name: string, y: number, h: number, text: string, size: number)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 0, h)
		t.Position = UDim2.fromOffset(0, y)
		t.Font = Enum.Font.LuckiestGuy
		t.TextSize = size
		t.TextColor3 = PAPER
		t.TextStrokeTransparency = 0.2
		t.Text = text
		t.Parent = bb
	end
	label("Line1", 0, 30, "MISSION GATE", 28)
	label("Line2", 32, 26, "Step in to lead a mission", 18)

	m:SetAttribute("Id", g.id)
	m:SetAttribute("State", "Empty")
	m:SetAttribute("Count", 0)
	m:SetAttribute("Max", 4)
	m:SetAttribute("MapName", Maps.list[1].name)
	m:SetAttribute("Difficulty", "Normal")
	m:SetAttribute("Privacy", "Open")
	m:SetAttribute("LeaderName", "")
	m.Parent = f
	return m
end

function World.build(): Folder
	if World.folder then
		return World.folder
	end
	local old = workspace:FindFirstChild("Lobby")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "Lobby"
	buildFloor(f)
	buildWall(f)
	for _, g in L.GATES do
		World.gates[g.id] = buildGate(f, g)
	end
	f.Parent = workspace
	World.folder = f
	return f
end

-- Where a character stands at spawn slot i (1 to 4), facing north.
function World.spawnCFrame(i: number): CFrame
	local rel = L.SPAWNS[((i - 1) % #L.SPAWNS) + 1]
	local p = L.world(rel) + Vector3.new(0, 3, 0)
	return CFrame.lookAt(p, p + Vector3.new(0, 0, -1))
end

return World
