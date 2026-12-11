-- Builds map 1 from MapData: lane, oni portal, two gates with their pads, and the Clan Shrine.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MapData = require(ReplicatedStorage.Shared.MapData)
local Looks_CRIMSON = Color3.fromRGB(186, 36, 46)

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

-- A pad tile with a fill square that grows as it is paid.
local function padTile(parent, name: string, pos: Vector3, color: Color3)
	local s = Config.PAD_SIZE
	local tile = block(parent, name, Vector3.new(s, 0.4, s), CFrame.new(pos + Vector3.new(0, 0.2, 0)), color)
	tile.CanCollide = false
	local fill = block(tile, "Fill", Vector3.new(0.05, 0.05, 0.05), CFrame.new(pos + Vector3.new(0, 0.43, 0)), Color3.fromRGB(110, 210, 90))
	fill.CanCollide = false
	fill.Transparency = 1
	return tile, fill
end

local function drawFill(tile: BasePart, fill: BasePart, frac: number, visible: boolean)
	tile.Transparency = if visible then 0 else 1
	local s = Config.PAD_SIZE * 0.92
	if not visible or frac <= 0 then
		fill.Transparency = 1
	else
		fill.Transparency = 0
		fill.Size = Vector3.new(s * math.min(frac, 1), 0.05, s * math.min(frac, 1))
	end
end

-- One gate: a wooden wall across the lane, rubble for when it is broken, and its two pads.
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
	local wood = Color3.fromRGB(120, 84, 52)
	local standing = Instance.new("Folder")
	standing.Name = "Standing"
	standing.Parent = model
	local w = MapData.laneWidth + 2
	local look = CFrame.lookAt(pos, pos + dir)
	block(standing, "Wall", Vector3.new(w, 7, 1.4), look * CFrame.new(0, 3.5, 0), wood, Enum.Material.WoodPlanks)
	block(standing, "PostL", Vector3.new(1.4, 9, 1.4), look * CFrame.new(-w / 2, 4.5, 0), Color3.fromRGB(70, 46, 30), Enum.Material.Wood)
	block(standing, "PostR", Vector3.new(1.4, 9, 1.4), look * CFrame.new(w / 2, 4.5, 0), Color3.fromRGB(70, 46, 30), Enum.Material.Wood)
	block(standing, "Beam", Vector3.new(w + 3, 1.2, 1.6), look * CFrame.new(0, 9, 0), Looks_CRIMSON, Enum.Material.Wood)
	local rubble = Instance.new("Folder")
	rubble.Name = "Rubble"
	rubble.Parent = model
	for i, off in { -2.6, -0.8, 1.2, 2.8 } do
		local r = block(rubble, "Plank" .. i, Vector3.new(2.2, 0.5, 1.1), look * CFrame.new(off, 0.3, (i % 2) * 0.8 - 0.4) * CFrame.Angles(0, math.rad(i * 37), math.rad(i * 9)), wood, Enum.Material.WoodPlanks)
		r.CanCollide = false
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
		end
	end
	local fPos = Vector3.new(data.fortifyPad.X, y, data.fortifyPad.Z)
	local rPos = Vector3.new(data.rebuildPad.X, y, data.rebuildPad.Z)
	local fTile, fFill = padTile(model, "FortifyPad", fPos, Color3.fromRGB(70, 96, 128))
	local rTile, rFill = padTile(model, "RebuildPad", rPos, Color3.fromRGB(128, 96, 70))
	fTile:SetAttribute("PadKind", "fortify")
	rTile:SetAttribute("PadKind", "rebuild")
	model.PrimaryPart = standing:FindFirstChild("Wall") :: BasePart
	model.Parent = folder

	local view = { model = model, ground = y }
	function view.show(g)
		for _, part in standing:GetChildren() do
			(part :: BasePart).Transparency = if g.broken then 1 else 0
		end
		for _, part in rubble:GetChildren() do
			(part :: BasePart).Transparency = if g.broken then 0 else 1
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

	local laneColor = Color3.fromRGB(170, 150, 118)
	for i = 2, #path do
		local a, b = path[i - 1], path[i]
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		block(folder, "Lane", Vector3.new(MapData.laneWidth, 0.2, len), CFrame.lookAt(mid, b) + Vector3.new(0, 0.1, 0), laneColor)
		block(folder, "Corner", Vector3.new(MapData.laneWidth, 0.2, MapData.laneWidth), CFrame.new(a + Vector3.new(0, 0.1, 0)), laneColor)
	end

	local start, finish = path[1], path[#path]
	local dirIn = (path[2] - start).Unit
	block(folder, "Portal", Vector3.new(10, 9, 1.5), CFrame.lookAt(start - dirIn * 2 + Vector3.new(0, 4.5, 0), start + Vector3.new(0, 4.5, 0)), Color3.fromRGB(70, 40, 90))
	-- Clan Shrine at the end of the lane.
	local dirOut = (finish - path[#path - 1]).Unit
	local shrine = block(folder, "Shrine", Vector3.new(10, 8, 6), CFrame.lookAt(finish + dirOut * 4 + Vector3.new(0, 4, 0), finish + dirOut * 5 + Vector3.new(0, 4, 0)), Color3.fromRGB(150, 40, 46), Enum.Material.Wood)
	block(shrine, "Roof", Vector3.new(14, 1.2, 9), shrine.CFrame * CFrame.new(0, 4.6, 0), Color3.fromRGB(40, 36, 40), Enum.Material.Slate)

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
