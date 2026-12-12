-- Builds the map in play from its data (m6-spec 3, 14 S2): lanes, oni portals, gates with their
-- pads, and the Clan Shrine. Map 1 gets its M3 art; a map without art yet is built as a graybox
-- (plain blocks: ground, water or lava, lanes, portals, shrine). `Map.data` is the map in play.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local MapArt = require(script.Parent.MapArt)
local LightingData = require(ReplicatedStorage.Shared.LightingData)

local Map = {}
Map.id = nil :: string?
Map.data = nil :: any
-- Maps with M3-style art (S7, S8 add theirs). The rest are grayboxed.
Map.ART = { crow_pine_pass = true }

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

local function drawFill(tile: BasePart, fill: BasePart, frac: number, visible: boolean)
	tile.Transparency = if visible then 0 else 1
	local rim = tile:FindFirstChild("Rim") :: BasePart?
	if rim then
		rim.Transparency = tile.Transparency
	end
	local s = Config.PAD_SIZE * 0.92
	if not visible or frac <= 0 then
		fill.Transparency = 1
	else
		fill.Transparency = 0
		local d = math.max(0.05, s * math.min(frac, 1))
		fill.Size = Vector3.new(0.05, d, d)
	end
end

-- One gate (m3-spec 4.3): stone bases, plaster towers, doors, roof, banners, one new piece per
-- fortify level, rubble for when it is broken, and its two pads.
-- Returns a view { model, ground, show(g) } for the gate module.
local function buildGate(folder: Instance, data, path, y: number)
	local model = Instance.new("Model")
	model.Name = data.name:gsub(" ", "")
	local pos = Vector3.new(data.pos.X, y, data.pos.Z)
	-- Lane direction at the gate: the segment that contains it.
	local dir = Vector3.new(1, 0, 0)
	for i = 2, #path do
		local a, b = path[i - 1], path[i]
		local ab = b - a
		local t = (pos - a):Dot(ab) / ab:Dot(ab)
		if t >= 0 and t <= 1 and ((a + ab * t) - pos).Magnitude < 0.5 then
			dir = ab.Unit
		end
	end
	-- The gate faces the oni (back towards the portal), so its front is at -look.LookVector.
	local look = CFrame.lookAt(pos, pos - dir)
	local art = MapArt.gate(model, look, data.id == "inner" or data.startHp >= 420)
	local fPos = Vector3.new(data.fortifyPad.X, y, data.fortifyPad.Z)
	local rPos = Vector3.new(data.rebuildPad.X, y, data.rebuildPad.Z)
	local fTile, fFill = MapArt.pad(model, "FortifyPad", fPos, Color3.fromRGB(206, 52, 40))
	local rTile, rFill = MapArt.pad(model, "RebuildPad", rPos, Color3.fromRGB(44, 40, 48))
	fTile:SetAttribute("PadKind", "fortify")
	rTile:SetAttribute("PadKind", "rebuild")
	model.PrimaryPart = art.standing:FindFirstChild("Wall") :: BasePart
	model.Parent = folder

	-- Remember each standing part's collision so a broken gate can drop it and a rebuild restore it.
	local collide = {}
	for _, p in art.standing:GetChildren() do
		collide[p] = (p :: BasePart).CanCollide
	end
	local view = { model = model, ground = y }
	function view.show(g)
		for _, p in art.standing:GetChildren() do
			local bp = p :: BasePart
			local lvl = bp:GetAttribute("FortifyLevel")
			local shown = not g.broken and (lvl == nil or g.level >= lvl)
			bp.Transparency = if shown then (if bp.Name == "GateLantern" then 0.2 else 0) else 1
			bp.CanCollide = shown and collide[p] == true
			local l = bp:FindFirstChildOfClass("PointLight")
			if l then
				l.Enabled = shown
			end
		end
		for _, p in art.rubble:GetChildren() do
			(p :: BasePart).Transparency = if g.broken then 0 else 1
		end
		drawFill(fTile, fFill, g.fortify.paid / math.max(1, g.fortify.cost), not g.broken)
		drawFill(rTile, rFill, g.rebuild.paid / math.max(1, g.rebuild.cost), g.broken)
	end
	return view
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
	-- Lanes: one strip per segment, the walkway over water and the path over land.
	for _, l in lanes do
		local pts = l.points
		for i = 2, #pts do
			local a, c = pts[i - 1], pts[i]
			local mid = Vector3.new((a.X + c.X) / 2, y + 0.06, (a.Z + c.Z) / 2)
			local len = Vector3.new(c.X - a.X, 0, c.Z - a.Z).Magnitude + data.laneWidth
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

-- Returns { folder, towers, oni, path = {Vector3} (first lane), lanes = { { id, points } }, shrine,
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
		table.insert(lanes, { id = l.id, points = pts })
	end
	local path = lanes[1].points

	local shrine
	MapArt.applyLighting(if LightingData[id :: string] then id else "map1")
	if Map.ART[id :: string] then
		-- Art for the whole map (lighting, ground, path, cliffs, dressing, torii, shrine, portal).
		shrine = MapArt.build(folder, path, y)
	else
		shrine = graybox(folder, data, lanes, y)
	end

	local gateFolder = Instance.new("Folder")
	gateFolder.Name = "Gates"
	gateFolder.Parent = folder
	local gateViews = {}
	for _, g in data.gates do
		-- A lane gate sits on its own lane; a shared gate on the first lane past the join.
		local lanePts = path
		for _, l in lanes do
			if l.id == g.lane then
				lanePts = l.points
			end
		end
		table.insert(gateViews, buildGate(gateFolder, g, lanePts, y))
	end

	Map.id, Map.data = id, data
	workspace:SetAttribute("MapId", id)
	return { folder = folder, towers = towers, path = path, lanes = lanes, shrine = shrine, gateViews = gateViews, ground = y, data = data }
end

return Map
