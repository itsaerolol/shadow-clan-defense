-- Builds map 1 from MapData: lane, oni portal, two gates with their pads, and the Clan Shrine.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MapData = require(ReplicatedStorage.Shared.MapData)
local MapArt = require(script.Parent.MapArt)

local Map = {}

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
	local art = MapArt.gate(model, look, data.id == "inner")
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

-- Returns { folder, towers, path = {Vector3}, shrine = Part, gateViews = { view }, ground = number }
function Map.build()
	local old = workspace:FindFirstChild("Match")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Match"
	folder.Parent = workspace
	local towers = Instance.new("Folder")
	towers.Name = "Towers"
	towers.Parent = folder

	local y = groundY()
	local path = {}
	for i, p in MapData.lane do
		path[i] = Vector3.new(p.X, y, p.Z)
	end

	-- Art for the whole map (lighting, ground, path, cliffs, dressing, torii, shrine, portal).
	MapArt.applyLighting("map1")
	local shrine = MapArt.build(folder, path, y)

	local gateFolder = Instance.new("Folder")
	gateFolder.Name = "Gates"
	gateFolder.Parent = folder
	local gateViews = {}
	for _, data in MapData.gates do
		table.insert(gateViews, buildGate(gateFolder, data, path, y))
	end

	return { folder = folder, towers = towers, path = path, shrine = shrine, gateViews = gateViews, ground = y }
end

return Map
