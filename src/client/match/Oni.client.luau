-- Oni bars and element read (world-pass-spec 3.7.1; playtest G2 and G5, v1 grill Q9).
--
-- Bars: one ScreenGui `OniBars` with 64 frames made once (A156). A bar is an element disc with its
-- glyph, a dark back and a fill in the element colour, red under 30%. Every oni takes one as it
-- arrives. No stroke, gradient or image: flat frames batch. Nothing is made or destroyed in a wave.
--
-- Rims: a pool of Highlights, one per oni, lent to the nearest on screen (A328; see Rims below).
-- Config.PERF.oniRim = "part" uses a Neon Block round each torso in its place (WO1, WO2).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Ui = require(script.Parent.Parent.Core.Ui)
local Prefs = require(script.Parent.Parent.Core.Prefs)
local FxPool = require(script.Parent.FxPool)
local T = Ui.T

local player = Players.LocalPlayer
local PERF = Config.PERF
local SIZES = PERF.oniBar
local LARGE = { dozan = true, kanabo = true }
local LIFT = Vector3.new(0, 2.2, 0)
local STATUS = {
	{ attr = "Slowed", mark = "Slow", color = T.element.Water.bright },
	{ attr = "Burning", mark = "Burn", color = T.element.Fire.bright },
	{ attr = "Stunned", mark = "Stun", color = T.element.Earth.bright },
	{ attr = "Soaked", mark = "Soak", color = T.element.Water.bright },
	{ attr = "Leaping", mark = "Leap", color = T.element.Wind.bright }, -- M6 Tobi over a gate
	{ attr = "Hasted", mark = "Haste", color = T.element.Wind.bright }, -- M6 Arashi's Tailwind
}

local gui = Instance.new("ScreenGui")
gui.Name = "OniBars"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.None -- full screen, so positions are viewport pixels
gui.DisplayOrder = 5 -- under the HUD (10)
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

---------------------------------------------------------------------------
-- The pool

type Bar = { root: Frame, disc: Frame, back: Frame, fill: Frame, shell: Frame, glyphs: { [string]: Frame }, width: number, height: number }
type Oni = {
	model: Model,
	head: BasePart,
	kind: string, -- "small" | "large" | "boss"
	element: string,
	bar: Bar?,
	row: Frame?, -- a status mark row while among the nearest
	rim: BasePart?, -- "part" mode only
	hl: Highlight?, -- its rim while among the nearest
	d: number, -- studs along its lane, for the draw order
	cam: number, -- studs to the camera, for the mark budget
	gone: boolean,
	x: number?, -- where the bar was last put, so an unmoved bar is not written again (WO4)
	y: number?,
}

local free: { Bar } = {}
local list: { Oni } = {}

local function frame(name: string, parent: Instance, color: Color3?): Frame
	return Ui.new("Frame", { Name = name, BackgroundColor3 = color or Ui.WHITE, BackgroundTransparency = if color then 0 else 1, Parent = parent })
end

for i = 1, PERF.oniBarPool do
	local root = frame(string.format("Bar%02d", i), gui)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Visible = false
	root:SetAttribute("OniId", 0)
	local disc = frame("Disc", root, Ui.WHITE)
	Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = disc })
	local glyphs = {}
	for _, element in Elements.LIST do
		glyphs[element] = Ui.mark(disc, element, 10, Ui.WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72), Visible = false })
	end
	local back = frame("Back", root, T.health.oniTrack)
	local fill = frame("Fill", back, Ui.WHITE)
	fill.Position = UDim2.fromOffset(1, 1)
	local shell = frame("Shell", root, T.health.shell) -- a thin strip above the track
	shell.Visible = false
	table.insert(free, { root = root, disc = disc, back = back, fill = fill, shell = shell, glyphs = glyphs, width = 0, height = 0 })
end

-- Status mark rows: two slots of 8 px, lent to the oni nearest the camera.
local rows: { Frame } = {}
local markPool = Instance.new("Folder") -- unlent rows wait here, so the instance count stays flat
markPool.Name = "MarkPool"
markPool.Parent = gui
for i = 1, PERF.oniMarks.full do
	local row = Ui.new("Frame", { Name = "Marks", BackgroundTransparency = 1, Size = UDim2.fromOffset(18, 8), AnchorPoint = Vector2.new(0, 0.5), Visible = false })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	for order, s in STATUS do
		Ui.mark(row, s.mark, 8, s.color, { LayoutOrder = order, Visible = false })
	end
	row.Parent = markPool
	table.insert(rows, row)
end

gui.Parent = player:WaitForChild("PlayerGui")

local function shown()
	gui.Enabled = player:GetAttribute("Scene") == "Match" and player:GetAttribute("DevNoOniBars") ~= true
end
shown()
player:GetAttributeChangedSignal("Scene"):Connect(shown)
player:GetAttributeChangedSignal("DevNoOniBars"):Connect(shown) -- Studio perf A/B (DevClient)

local function fillBar(o: Oni)
	local bar = o.bar
	if not bar then
		return
	end
	local hp, max = o.model:GetAttribute("Hp") or 1, o.model:GetAttribute("MaxHp") or 1
	local ratio = math.clamp(hp / math.max(max, 1), 0, 1)
	bar.fill.Size = UDim2.fromOffset(math.ceil((bar.width - 2) * ratio), bar.height - 2)
	bar.fill.BackgroundColor3 = if ratio < SIZES.lowHp then T.health.critical[1] else T.element[o.element].bright
	-- The shell (Uzu, the Ironhide omen) takes the damage first, so without this the bar stands still.
	local shell, shellMax = o.model:GetAttribute("Shield") or 0, o.model:GetAttribute("ShieldMax") or 0
	bar.shell.Visible = shell > 0 and shellMax > 0
	if bar.shell.Visible then
		bar.shell.Size = UDim2.fromOffset(math.ceil((bar.width - 2) * math.min(shell / shellMax, 1)), SIZES.shell)
	end
end

local function sizeBar(o: Oni)
	local bar = o.bar
	if not bar then
		return
	end
	local s = (if Ui.compact() then SIZES.compact else SIZES.regular)[o.kind]
	bar.width, bar.height = s.w, s.h
	bar.root.Size = UDim2.fromOffset(s.icon + s.w, s.icon)
	bar.disc.Size = UDim2.fromOffset(s.icon, s.icon)
	bar.back.Position = UDim2.fromOffset(s.icon, math.floor((s.icon - s.h) / 2))
	bar.back.Size = UDim2.fromOffset(s.w, s.h)
	bar.shell.Position = UDim2.fromOffset(s.icon + 1, math.floor((s.icon - s.h) / 2) - SIZES.shell)
	fillBar(o)
end

local function marks(o: Oni)
	local row = o.row
	if not row then
		return
	end
	local n = 0
	for _, s in STATUS do
		local on = n < 2 and o.model:GetAttribute(s.attr) == true
		if on then
			n += 1
		end
		(row:FindFirstChild(s.mark .. "Mark") :: Frame).Visible = on
	end
	row.Visible = n > 0
end

local function lendRow(o: Oni, row: Frame)
	o.row = row
	row.Position = UDim2.new(1, 2, 0.5, 0)
	row.Parent = (o.bar :: Bar).root
	marks(o)
end

local function takeRow(o: Oni)
	local row = o.row
	if row then
		o.row = nil
		row.Visible = false
		row.Parent = markPool
		table.insert(rows, row)
	end
end

local function lendBar(o: Oni)
	local bar = table.remove(free)
	if not bar then
		return -- over the pool: the budget pass hands one out as soon as one is free
	end
	o.bar = bar
	o.x, o.y = nil, nil
	bar.disc.BackgroundColor3 = T.element[o.element].bright
	for element, glyph in bar.glyphs do
		glyph.Visible = element == o.element
	end
	bar.root:SetAttribute("OniId", o.model:GetAttribute("OniId"))
	sizeBar(o)
end

local function takeBar(o: Oni)
	takeRow(o)
	local bar = o.bar
	if bar then
		o.bar = nil
		bar.root.Visible = false
		bar.root:SetAttribute("OniId", 0)
		table.insert(free, bar)
	end
end

local freeRims: { Highlight } = {}
local function takeRim(o: Oni)
	local hl = o.hl
	if hl then
		hl.Enabled = false
		hl.Adornee = nil
		o.hl = nil
		table.insert(freeRims, hl)
	end
end

local function release(o: Oni)
	if o.gone then
		return
	end
	o.gone = true
	takeBar(o)
	takeRim(o)
	if o.rim then
		o.rim:Destroy()
		o.rim = nil
	end
end

---------------------------------------------------------------------------
-- Rims

local function rimsOn(): boolean
	return player:GetAttribute("DevNoOniOutlines") ~= true
end
-- The "part" fallback is not capped, so Low detail still turns it off.
local function partRimsOn(): boolean
	return rimsOn() and Prefs.get("lowDetail") ~= true
end

-- A Highlight draws its oni's meshes a second time, about 4.5k triangles, so 60 rims do not fit
-- under the 500k budget (WO2). The nearest oni on screen get them: all of them while 24 or fewer
-- are on screen, fewer as the screen fills (A328). Zoomed in, every oni in view has one. In Low
-- detail the nearest 8 keep theirs: the element has to read on a phone (v1-grill Q9).
local function assignRims()
	if PERF.oniRim ~= "highlight" then
		return
	end
	local want: { [Oni]: boolean } = {}
	if rimsOn() then
		local camera = workspace.CurrentCamera
		local seen: { Oni } = {}
		for _, o in list do
			if not o.gone then
				local _, on = camera:WorldToViewportPoint(o.head.Position)
				if on or o.kind == "boss" then
					o.cam = (o.head.Position - camera.CFrame.Position).Magnitude
					table.insert(seen, o)
				end
			end
		end
		-- The boss first. A rimmed oni counts as a little nearer, so two at the edge do not trade.
		local function rank(o: Oni): number
			return if o.kind == "boss" then -1 else o.cam * (if o.hl then 0.9 else 1)
		end
		table.sort(seen, function(a, b)
			return rank(a) < rank(b)
		end)
		local near = PERF.oniRimNear
		local cap = if Prefs.get("lowDetail") then near.low else math.clamp(near.total - #seen, near.min, near.max)
		for i = 1, math.min(#seen, cap) do
			want[seen[i]] = true
		end
	end
	for _, o in list do
		if o.hl and not want[o] then
			takeRim(o)
		end
	end
	for o in want do
		local hl = if o.hl then nil else table.remove(freeRims)
		if hl then
			hl.OutlineColor = T.element[o.element].bright
			hl.Adornee = o.model
			hl.Enabled = true
			o.hl = hl
		end
	end
end

local function rimsShow()
	local on = partRimsOn()
	for _, o in list do
		if o.rim then
			o.rim.Transparency = if on then PERF.oniRimPart.transparency else 1
		end
	end
	assignRims()
end
player:GetAttributeChangedSignal("DevNoOniOutlines"):Connect(rimsShow)
Prefs.onChange(function(key)
	if key == "lowDetail" then
		rimsShow()
	end
end)

local function makeRims()
	local folder = Instance.new("Folder")
	folder.Name = "OniRims"
	for _ = 1, PERF.oniRimNear.max do
		local hl = Instance.new("Highlight")
		hl.Name = "OniRim"
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillTransparency = 1
		hl.OutlineTransparency = 0
		hl.Enabled = false
		hl.Parent = folder
		table.insert(freeRims, hl)
	end
	folder.Parent = workspace
end

-- The fallback: a Neon Block a little larger than the torso, welded to it on this client only.
local function rimPart(o: Oni)
	local torso = o.model:FindFirstChild("UpperTorso") :: BasePart?
	if not torso then
		return
	end
	local p = Instance.new("Part")
	p.Name = "OniRim"
	p.Size = torso.Size * PERF.oniRimPart.grow
	p.Material = Enum.Material.Neon
	p.Color = T.element[o.element].bright
	p.Transparency = if partRimsOn() then PERF.oniRimPart.transparency else 1
	p.CastShadow, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
	p.CFrame = torso.CFrame
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.Parent = torso, p, p
	p.Parent = o.model
	o.rim = p
end

---------------------------------------------------------------------------
-- Arrivals

-- Arashi's Tailwind (m6-spec 6.2): wind streaks off him from the M3 pool, 4 bursts a second.
local function tailwind(model: Model, head: BasePart)
	task.spawn(function()
		while model.Parent and not model:GetAttribute("Dying") and not model:GetAttribute("Leaked") do
			if not FxPool.reduced() then
				local cf = head.CFrame * CFrame.new(0, -1.5, 1.5) * CFrame.Angles(math.rad(-90), 0, 0)
				FxPool.emit("streak", cf, 3, { Color = ColorSequence.new(Color3.fromRGB(220, 255, 240), T.element.Wind.bright) })
			end
			task.wait(0.25)
		end
	end)
end

local function attach(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local head = model:WaitForChild("Head", 5) :: BasePart?
	if not head or not model.Parent or model:GetAttribute("Dying") then
		return
	end
	local kind = model:GetAttribute("Type") or ""
	if kind == "boss" and model.Name == "Arashi" then
		tailwind(model, head)
	end
	local o: Oni = {
		model = model,
		head = head,
		kind = if model:GetAttribute("Boss") then "boss" elseif LARGE[kind] then "large" else "small",
		element = model:GetAttribute("Element") or "Fire",
		bar = nil,
		row = nil,
		rim = nil,
		hl = nil,
		d = 0,
		cam = 0,
		gone = false,
	}
	table.insert(list, o)
	lendBar(o)
	if PERF.oniRim == "part" then
		rimPart(o)
	end
	assignRims() -- a rim from the first frame, like the bar
	model.Destroying:Connect(function()
		release(o)
	end)
	for _, name in { "Hp", "Shield", "ShieldMax" } do
		model:GetAttributeChangedSignal(name):Connect(function()
			fillBar(o)
		end)
	end
	for _, s in STATUS do
		model:GetAttributeChangedSignal(s.attr):Connect(function()
			marks(o)
		end)
	end
	-- A dead or leaked oni stays a moment for its effect; its bar goes at once.
	for _, name in { "Dying", "Leaked" } do
		model:GetAttributeChangedSignal(name):Connect(function()
			release(o)
		end)
	end
end

if PERF.oniRim == "highlight" then
	makeRims()
end
CollectionService:GetInstanceAddedSignal("Oni"):Connect(function(m)
	task.spawn(attach, m)
end)
for _, m in CollectionService:GetTagged("Oni") do
	task.spawn(attach, m)
end

---------------------------------------------------------------------------
-- Budget pass, 4 times a second: marks to the nearest, late bars out, and once a second the draw
-- order (the oni furthest along its lane on top).

local lanes: { [string]: { Vector3 } } = {}
local lanesFor = ""
local function laneDistance(o: Oni): number
	local id = workspace:GetAttribute("MapId") or Maps.first
	if id ~= lanesFor then
		lanesFor = id
		lanes = {}
		for _, lane in Maps.lanes(Maps.data(id)) do
			lanes[lane.id] = lane.points
		end
	end
	local points = lanes[o.model:GetAttribute("Lane") or "main"]
	if not points then
		return 0
	end
	local at = o.head.Position
	local best, bestD, walked = math.huge, 0, 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local ex, ez = b.X - a.X, b.Z - a.Z
		local len2 = ex * ex + ez * ez
		if len2 > 0 then
			local t = math.clamp(((at.X - a.X) * ex + (at.Z - a.Z) * ez) / len2, 0, 1)
			local dx, dz = at.X - (a.X + ex * t), at.Z - (a.Z + ez * t)
			local off = dx * dx + dz * dz
			if off < best then
				best, bestD = off, walked + math.sqrt(len2) * t
			end
			walked += math.sqrt(len2)
		end
	end
	return bestD
end

local acc, orderAcc = 0, 0
local passSum, passN = 0, 0
local function budget(dt: number)
	local cam = workspace.CurrentCamera.CFrame.Position
	for i = #list, 1, -1 do
		local o = list[i]
		if o.gone or not o.model.Parent then
			release(o)
			table.remove(list, i)
		else
			o.cam = (o.head.Position - cam).Magnitude
			if not o.bar then
				lendBar(o)
			end
		end
	end
	table.sort(list, function(a, b)
		return a.cam < b.cam
	end)
	assignRims()
	local near = if Prefs.get("lowDetail") then PERF.oniMarks.low else PERF.oniMarks.full
	for i, o in list do
		if i > near then
			takeRow(o)
		end
	end
	for i, o in list do
		if i <= near and not o.row and o.bar then
			local row = table.remove(rows)
			if row then
				lendRow(o, row)
			end
		end
	end
	orderAcc += dt
	if orderAcc >= 1 then
		orderAcc = 0
		for _, o in list do
			o.d = laneDistance(o)
		end
		local order = table.clone(list)
		table.sort(order, function(a, b)
			return a.d < b.d
		end)
		for i, o in order do
			if o.bar then
				o.bar.root.ZIndex = i
			end
		end
	end
	if passN > 0 then
		gui:SetAttribute("PassMs", passSum / passN * 1000) -- WO4
		passSum, passN = 0, 0
	end
end
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.25 then
		return
	end
	budget(acc)
	acc = 0
end)

Ui.onLayout(function()
	for _, o in list do
		sizeBar(o)
	end
end)

-- After the camera moves, so bars do not trail it by a frame.
RunService:BindToRenderStep("OniBars", Enum.RenderPriority.Camera.Value + 1, function()
	if #list == 0 or not gui.Enabled then
		return
	end
	local t0 = os.clock()
	local cam = workspace.CurrentCamera
	local size = gui.AbsoluteSize
	for _, o in list do
		local bar = o.bar
		if bar and not o.gone and o.model.Parent then
			local v = cam:WorldToViewportPoint(o.head.Position + LIFT)
			local on = v.Z > 0 and v.X > -60 and v.X < size.X + 60 and v.Y > -20 and v.Y < size.Y + 20
			if on then
				local x, y = math.floor(v.X + 0.5), math.floor(v.Y + 0.5)
				if x ~= o.x or y ~= o.y then
					o.x, o.y = x, y
					bar.root.Position = UDim2.fromOffset(x, y)
				end
			end
			if bar.root.Visible ~= on then
				bar.root.Visible = on
			end
		end
	end
	passSum += os.clock() - t0
	passN += 1
end)
