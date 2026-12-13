-- Builds the map in play from its data (m6-spec 3, 14 S2): lanes, oni portals, gates, and the
-- Clan Shrine. Map 1 gets its M3 art; a map without art yet is built as a graybox
-- (plain blocks: ground, water or lava, lanes, portals, shrine). `Map.data` is the map in play.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local MapArt = require(script.Parent.MapArt)
local GateArt = require(script.Parent.GateArt)
local Road = require(ReplicatedStorage.Shared.Road)
local LightingData = require(ReplicatedStorage.Shared.LightingData)

local Map = {}
Map.id = nil :: string?
Map.data = nil :: any
-- Maps with M3-style art. A map without art is grayboxed.
Map.ART = { crow_pine_pass = true, bamboo_marsh = true, ember_pass = true }

local function block(parent, name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function groundY(): number
	local hit = workspace:Raycast(Vector3.new(0, 200, 40), Vector3.new(0, -400, 0))
	return if hit then hit.Position.Y else 0
end

-- Narrows a built gate across the road: every part moves in by `s` and the side of it that runs
-- across the road shrinks by `s`. Balls and lanterns keep their shape.
local function squeeze(model: Model, look: CFrame, s: number)
	local function inward(cf: CFrame): CFrame
		local rel = look:ToObjectSpace(cf)
		return look * CFrame.new(rel.X * s, rel.Y, rel.Z) * rel.Rotation
	end
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		local rel = look:ToObjectSpace(d.CFrame)
		local ball = d:IsA("Part") and d.Shape == Enum.PartType.Ball
		if not ball and d.Name ~= "GateLantern" then
			local x, y, z = math.abs(rel.RightVector.X), math.abs(rel.UpVector.X), math.abs(rel.LookVector.X)
			local size = d.Size
			d.Size = if x >= y and x >= z then Vector3.new(size.X * s, size.Y, size.Z)
				elseif y >= z then Vector3.new(size.X, size.Y * s, size.Z)
				else Vector3.new(size.X, size.Y, size.Z * s)
		end
		d.CFrame = inward(d.CFrame)
		local pivot = d:GetAttribute("Pivot")
		if pivot then
			d:SetAttribute("Pivot", inward(pivot))
		end
	end
end

-- The built gate's full width over the roof (Clan.gate, outer style).
local GATE_WIDTH = 13.4

-- One gate (m3-spec 4.3): stone bases, plaster towers, doors, roof, banners, one new piece per
-- fortify level, and rubble for when it is broken. narrow: squeeze to Config.GATES.width.
-- Returns a view { model, ground, show(g) } for the gate module; the model has no parent yet.
local function gateView(name: string, pos: Vector3, dir: Vector3, big: boolean, narrow: boolean, row: any?)
	local model = Instance.new("Model")
	model.Name = name:gsub(" ", "")
	-- The gate faces the oni (back towards the portal), so its front is at -look.LookVector.
	local look = CFrame.lookAt(pos, pos - dir)
	local art = MapArt.gate(model, look, big)
	if narrow then
		squeeze(model, look, Config.GATES.width / GATE_WIDTH)
	end
	if row then
		GateArt.decorate(art.standing, look, row)
	end
	model.PrimaryPart = art.standing:FindFirstChild("Wall") :: BasePart
	-- The client reads the doors and roof once, for the bar and the hurt pose: send gates whole
	-- and never stream them out.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	-- Remember each standing part's collision so a broken gate can drop it and a rebuild restore it.
	local collide = {}
	for _, p in art.standing:GetChildren() do
		collide[p] = (p :: BasePart).CanCollide
	end
	local view = { model = model, ground = pos.Y }
	function view.show(g)
		for _, p in art.standing:GetChildren() do
			local bp = p :: BasePart
			local lvl = bp:GetAttribute("FortifyLevel")
			local shown = not g.broken and (lvl == nil or g.level >= lvl)
			-- Raising: a see-through scaffold that stops nothing yet.
			local solid = bp:GetAttribute("Solid") or (if bp.Name == "GateLantern" then 0.2 else 0)
			bp.Transparency = if not shown then 1 elseif g.raiseUntil then 0.6 else solid
			bp.CanCollide = shown and not g.raiseUntil and collide[p] == true
			local l = bp:FindFirstChildOfClass("PointLight")
			if l then
				l.Enabled = shown
			end
		end
		for _, p in art.rubble:GetChildren() do
			(p :: BasePart).Transparency = if g.broken then 0 else 1
		end
	end
	return view
end

-- A placed gate on the road at `pos` (ground), across the direction `dir`.
function Map.gateView(pos: Vector3, dir: Vector3, row: any)
	return gateView(row.name, pos, dir, false, true, row)
end

-- The gate the client clones for its placing ghost: ReplicatedStorage.GateGhost, facing -Z at
-- the origin, standing parts only.
local function ghostTemplate()
	if ReplicatedStorage:FindFirstChild("GateGhost") then
		return
	end
	local model = gateView("GateGhost", Vector3.zero, Vector3.new(0, 0, 1), false, true).model
	model.Name = "GateGhost"
	local rubble = model:FindFirstChild("Rubble")
	if rubble then
		rubble:Destroy()
	end
	for _, d in model:GetDescendants() do
		if d:IsA("Light") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			if d:GetAttribute("FortifyLevel") then
				d:Destroy()
			else
				CollectionService:RemoveTag(d, "Ambient")
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
				d.CastShadow = false
			end
		end
	end
	model.PrimaryPart = nil -- or WorldPivot is ignored
	model.WorldPivot = CFrame.new()
	model.Parent = ReplicatedStorage
end

-- Graybox for a map with no art yet: every piece is a plain block, so gameplay can be played and
-- measured before S7 and S8. Returns the shrine Part.
local function shape(parent, name, sh, y: number, top: number, color: Color3, material: Enum.Material?)
	if sh.kind == "rect" then
		local sx, sz = sh.maxX - sh.minX, sh.maxZ - sh.minZ
		return block(parent, name, Vector3.new(sx, 1, sz), CFrame.new((sh.minX + sh.maxX) / 2, y + top - 0.5, (sh.minZ + sh.maxZ) / 2), color, material)
	end
	local p = block(parent, name, Vector3.new(1, sh.r * 2, sh.r * 2), CFrame.new(sh.x, y + top - 0.5, sh.z) * CFrame.Angles(0, 0, math.rad(90)), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function graybox(folder: Instance, data: any, lanes, y: number): BasePart
	local art = Instance.new("Folder")
	art.Name = "Art"
	art.Parent = folder
	local bp = workspace:FindFirstChild("Baseplate")
	if bp and bp:IsA("BasePart") then
		bp.CanCollide = true -- Bamboo Marsh art turns it off
	end
	local b = data.bounds or Config.PLACE.bounds
	local margin = 12
	local cx, cz = (b.minX + b.maxX) / 2, (b.minZ + b.maxZ) / 2
	local size = Vector3.new(b.maxX - b.minX + margin * 2, 1, b.maxZ - b.minZ + margin * 2)
	local land = Color3.fromRGB(86, 150, 78)
	if data.ground and data.ground.allow then
		-- Water over the whole field; the allowed ground stands on it.
		local water = block(art, "Water", size, CFrame.new(cx, y - 0.9, cz), Color3.fromRGB(70, 170, 190), Enum.Material.Glass)
		water.Transparency = 0.2
		for i, sh in data.ground.allow do
			shape(art, "Ground" .. i, sh, y, 0, land, Enum.Material.Grass)
		end
	else
		local ground = block(art, "Ground", size, CFrame.new(cx, y - 0.5, cz), Color3.fromRGB(196, 176, 150), Enum.Material.Sand)
		ground.Name = "Ground"
	end
	for i, d in (data.ground and data.ground.deny) or {} do
		local lava = shape(art, "Lava" .. i, d.shape, y, 0.05, Color3.fromRGB(255, 130, 40), Enum.Material.Neon)
		lava.CanCollide = false
	end
	-- Lanes: one box per 4 samples, so the graybox shows the curve; the walkway over water and
	-- the path over land.
	for _, l in lanes do
		local pts = l.points
		for i = 1, #pts - 1, 4 do
			local a, c = pts[i], pts[math.min(i + 4, #pts)]
			local mid = Vector3.new((a.X + c.X) / 2, y + 0.06, (a.Z + c.Z) / 2)
			local len = Vector3.new(c.X - a.X, 0, c.Z - a.Z).Magnitude + 2
			block(art, "Lane", Vector3.new(data.laneWidth, 0.12, len), CFrame.lookAt(mid, Vector3.new(c.X, mid.Y, c.Z)), Color3.fromRGB(170, 128, 86), Enum.Material.WoodPlanks)
		end
		local p0 = pts[1]
		local portal = block(art, "Portal", Vector3.new(8, 8, 1), CFrame.new(p0.X, y + 4, p0.Z - 2), Color3.fromRGB(80, 30, 90), Enum.Material.Neon)
		portal:SetAttribute("Portal", true)
		portal:SetAttribute("Lane", l.id)
	end
	local base = data.base.pos
	local hut = block(folder, "Shrine", Vector3.new(10, 6, 8), CFrame.new(base.X, y + 3, base.Z + 6), Color3.fromRGB(200, 60, 50), Enum.Material.WoodPlanks)
	return hut
end

-- Returns { folder, towers, oni, path = {Vector3} (first lane),
-- lanes = { { id, points, step, total, segs } }, shrine,
-- gateViews = { view }, ground, data }. Towers and Oni folders survive a map change.
function Map.build(id: string?)
	id = id or Maps.first
	local data = Maps.data(id :: string)
	local folder = workspace:FindFirstChild("Match")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Match"
		folder.Parent = workspace
	end
	-- Everything but the unit and oni folders goes; the new map is built in its place.
	for _, c in (folder :: Instance):GetChildren() do
		if c.Name ~= "Towers" and c.Name ~= "Oni" then
			c:Destroy()
		end
	end
	local towers = folder:FindFirstChild("Towers")
	if not towers then
		towers = Instance.new("Folder")
		towers.Name = "Towers"
		towers.Parent = folder
	end

	local y = groundY()
	local lanes = {}
	for _, l in Maps.lanes(data) do
		local pts = {}
		for i, p in l.points do
			pts[i] = Vector3.new(p.X, y, p.Z)
		end
		table.insert(lanes, { id = l.id, points = pts, step = l.step, total = l.total, segs = (l :: any).segs })
	end
	local path = lanes[1].points

	-- Placed gates: the art leaves no gaps or lanterns for the map file's gates.
	local placed = Config.GATES.mode == "placed"
	local art = data
	if placed then
		art = table.clone(data)
		art.gates = {}
	end
	local shrine
	MapArt.applyLighting(if LightingData[id :: string] then id else "map1")
	if Map.ART[id :: string] then
		-- Art for the whole map (lighting, ground, path, cliffs, dressing, torii, shrine, portal).
		shrine = MapArt.build(folder, path, y, art, lanes)
	else
		shrine = graybox(folder, data, lanes, y)
	end

	local gateFolder = Instance.new("Folder")
	gateFolder.Name = "Gates"
	gateFolder.Parent = folder
	local gateViews = {}
	for _, g in art.gates do
		-- A lane gate sits on its own lane; a shared gate on the first lane past the join.
		local lane = lanes[1]
		for _, l in lanes do
			if l.id == g.lane then
				lane = l
			end
		end
		-- The road's direction at the gate.
		local _, dir = Road.pose(lane, g.d)
		local view = gateView(g.name, Vector3.new(g.pos.X, y, g.pos.Z), dir, g.id == "inner" or g.startHp >= 420, false)
		view.model.Parent = gateFolder
		table.insert(gateViews, view)
	end
	MapArt.afterGates(art, gateFolder, y)
	ghostTemplate()

	Map.id, Map.data = id, data
	workspace:SetAttribute("MapId", id)
	return { folder = folder, towers = towers, path = path, lanes = lanes, shrine = shrine, gateViews = gateViews, gateFolder = gateFolder, ground = y, data = data }
end

return Map
