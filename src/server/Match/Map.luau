-- Builds the graybox from MapData: lane, enemy portal, gate and the gate pad.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MapData = require(ReplicatedStorage.Shared.MapData)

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

local function padGui(pad)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Cost"
	gui.Size = UDim2.fromOffset(150, 60)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 160
	local function line(name, y, h, color)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.Size = UDim2.new(1, 0, h, 0)
		t.Position = UDim2.fromScale(0, y)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = color
		t.TextStrokeColor3 = Color3.fromRGB(30, 30, 30)
		t.TextStrokeTransparency = 0
		t.Parent = gui
		return t
	end
	line("Title", 0, 0.38, Color3.fromRGB(220, 230, 255)).Text = "Fortify gate"
	local cost = line("Text", 0.38, 0.62, Color3.new(1, 1, 1))
	gui.Adornee = pad
	gui.Parent = pad
	return cost
end

-- Returns { folder, towers, path = {Vector3}, gatePad = pad state, gate = Part, ground = number }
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
	local dirOut = (finish - path[#path - 1]).Unit
	local gate = block(folder, "Gate", Vector3.new(12, 10, 2), CFrame.lookAt(finish + dirOut + Vector3.new(0, 5, 0), finish + dirOut * 2 + Vector3.new(0, 5, 0)), Color3.fromRGB(120, 84, 52), Enum.Material.Wood)

	local pos = Vector3.new(MapData.gatePad.X, y, MapData.gatePad.Z)
	local s = Config.PAD_SIZE
	local tile = block(folder, "GatePad", Vector3.new(s, 0.4, s), CFrame.new(pos + Vector3.new(0, 0.2, 0)), Color3.fromRGB(70, 96, 128))
	local fill = block(tile, "Fill", Vector3.new(0.05, 0.05, 0.05), CFrame.new(pos + Vector3.new(0, 0.43, 0)), Color3.fromRGB(110, 210, 90))
	fill.Transparency = 1
	local gatePad = { pos = pos, cost = Config.GATE_PAD.cost, paid = 0, tile = tile, fill = fill, label = padGui(tile) }

	return { folder = folder, towers = towers, path = path, gatePad = gatePad, gate = gate, ground = y }
end

function Map.drawPad(pad)
	local frac = pad.paid / pad.cost
	local s = Config.PAD_SIZE * 0.92
	if frac <= 0 then
		pad.fill.Transparency = 1
	else
		pad.fill.Transparency = 0
		pad.fill.Size = Vector3.new(s * frac, 0.05, s * frac)
	end
	pad.label.Text = tostring(pad.cost - pad.paid)
end

return Map
