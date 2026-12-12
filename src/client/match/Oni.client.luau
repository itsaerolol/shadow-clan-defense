-- Oni readability (ui-system 2.8, playtest G2 and G5, v1 grill Q9). Every oni shows, from spawn:
-- a health bar above its head, an element disc left of the bar, and a glow outline in the element
-- colour. The bar fill is the element colour too. Status marks sit after the bar.
--
-- Bars are flat frames in one ScreenGui, moved each frame (A155): a BillboardGui per bar costs
-- draw calls (m3-spec 7.4 fix 4), flat untextured frames in one ScreenGui batch. So no UIStroke
-- and no UIGradient here: both break the batch. Screen bars draw over walls and under the HUD.
-- Outlines are one Highlight per oni, the nearest Config.PERF.maxOniOutlines (bosses first).
-- Roblox shows 255 Highlights at once, so all 60 oni fit (A156).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Parent.Core.Ui)
local FxPool = require(script.Parent.FxPool)
local T = Ui.T

local player = Players.LocalPlayer
local layer = Ui.screen("World", "Match")

local DISC, GAP = 18, 3
local LARGE = { dozan = true, boss = true, kanabo = true }
local STATUS = {
	{ attr = "Slowed", mark = "Slow", color = T.element.Water.bright },
	{ attr = "Burning", mark = "Burn", color = T.element.Fire.bright },
	{ attr = "Stunned", mark = "Stun", color = T.element.Earth.bright },
	{ attr = "Soaked", mark = "Soak", color = T.element.Water.bright },
	{ attr = "Leaping", mark = "Leap", color = T.element.Wind.bright }, -- M6 Tobi over a gate
	{ attr = "Hasted", mark = "Haste", color = T.element.Wind.bright }, -- M6 Arashi's Tailwind
}

type Oni = {
	model: Model,
	head: BasePart,
	lift: Vector3, -- world offset from the head to the bar
	boss: boolean,
	element: string,
	bar: Frame,
	scale: UIScale,
	k: number,
	outline: Highlight?,
	dead: boolean,
	d: number, -- studs to the camera, for the outline budget and the draw order
}
local list: { Oni } = {}
local dirty = false -- a new oni waits for the next budget pass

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

local function flat(name: string, color: Color3, props: { [string]: any }): Frame
	local f = Ui.new("Frame", { Name = name, BackgroundColor3 = color })
	for k, v in props do
		(f :: any)[k] = v
	end
	return f
end

local function round(f: Frame, r: UDim)
	Ui.new("UICorner", { CornerRadius = r, Parent = f })
end

-- Disc (element colour, INK rim and mark), then the track with its fill.
local function makeBar(element: string, w: number, h: number): (Frame, Frame)
	local bright = T.element[element].bright
	local bar = Ui.new("Frame", { Name = "Bar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(DISC + GAP + w, DISC), Visible = false })
	local rim = flat("Disc", T.color.INK, { Size = UDim2.fromOffset(DISC, DISC), Parent = bar })
	round(rim, UDim.new(1, 0))
	local face = flat("Face", bright, { Size = UDim2.new(1, -3, 1, -3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = rim })
	round(face, UDim.new(1, 0))
	Ui.mark(face, element, DISC - 6, T.color.INK, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, bright)
	local back = flat("Back", T.color.INK, { Size = UDim2.fromOffset(w + 3, h + 3), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, DISC + GAP - 1, 0.5, 0), Parent = bar })
	round(back, UDim.new(0, 4))
	local track = flat("Track", T.health.oniTrack, { Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, DISC + GAP, 0.5, 0), Parent = bar })
	round(track, UDim.new(0, 3))
	local fill = flat("Fill", bright, { Size = UDim2.fromScale(1, 1), Parent = track })
	round(fill, UDim.new(0, 3))
	return bar, fill
end

local function remove(o: Oni)
	o.dead = true
	o.bar:Destroy()
	if o.outline then
		o.outline:Destroy()
		o.outline = nil
	end
end

-- Moves one bar over its oni. Bars shrink with distance so a far crowd stays readable.
local function placeBar(o: Oni, cam: Camera, size: Vector2, s: number)
	local v = cam:WorldToViewportPoint(o.head.Position + o.lift)
	if v.Z <= 0 or v.X < -60 or v.X > size.X + 60 or v.Y < -20 or v.Y > size.Y + 20 then
		o.bar.Visible = false
		return
	end
	local k = s * math.clamp(Config.PERF.oniBarFullAt / v.Z, Config.PERF.oniBarMinScale, 1)
	if math.abs(k - o.k) > 0.02 then
		o.k = k
		o.scale.Scale = k
	end
	o.bar.Position = UDim2.fromOffset(math.floor(v.X + 0.5), math.floor(v.Y + 0.5))
	o.bar.Visible = player:GetAttribute("DevNoOniBars") ~= true -- Studio perf A/B (DevClient)
end

local function attach(model: Model)
	local head = model:WaitForChild("Head", 5) :: BasePart?
	if not head or not model.Parent or model:GetAttribute("Dying") then
		return
	end
	local kind = model:GetAttribute("Type") or ""
	if kind == "boss" and model.Name == "Arashi" then
		tailwind(model, head)
	end
	local large = LARGE[kind] == true
	local w, h = if large then 88 else 64, if large then 10 else 8
	local element = model:GetAttribute("Element") or "Fire"
	local bar, fill = makeBar(element, w, h)
	bar.Name = `Oni{model:GetAttribute("OniId")}`
	bar:SetAttribute("Element", element)
	local scale = Ui.new("UIScale", { Parent = bar })
	bar.Parent = layer
	local o: Oni = { model = model, head = head, lift = Vector3.new(0, head.Size.Y / 2 + 1.6, 0), boss = model:GetAttribute("Boss") == true, element = element, bar = bar, scale = scale, k = 0, outline = nil, dead = false, d = 0 }
	table.insert(list, o)
	dirty = true
	placeBar(o, workspace.CurrentCamera, layer.AbsoluteSize, Ui.scale())
	model.Destroying:Connect(function()
		remove(o)
	end)

	-- Status marks after the bar, made on first use, visible ones packed left (m5-spec 9.5).
	local row: Frame? = nil
	local marks = {}
	local function refresh()
		if o.dead then
			return
		end
		local hp, max = model:GetAttribute("Hp") or 1, model:GetAttribute("MaxHp") or 1
		TweenService:Create(fill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1) }):Play()
		for i, s in STATUS do
			local on = model:GetAttribute(s.attr) == true
			if on and not marks[s.attr] then
				if not row then
					row = Ui.new("Frame", { Name = "Marks", BackgroundTransparency = 1, Size = UDim2.fromOffset(6 * 14, 12), Position = UDim2.new(0, DISC + GAP + w + 3, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), Parent = bar })
					Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
				end
				marks[s.attr] = Ui.mark(row :: Frame, s.mark, 12, s.color, { LayoutOrder = i })
			end
			if marks[s.attr] then
				marks[s.attr].Visible = on
			end
		end
	end
	model:GetAttributeChangedSignal("Hp"):Connect(refresh)
	for _, s in STATUS do
		model:GetAttributeChangedSignal(s.attr):Connect(refresh)
	end
	-- A dead or leaked oni stays a moment for its effect; its bar and outline go at once.
	for _, name in { "Dying", "Leaked" } do
		model:GetAttributeChangedSignal(name):Connect(function()
			remove(o)
		end)
	end
	refresh()
end

local function watch(folder: Instance)
	folder.ChildAdded:Connect(function(m)
		if m:IsA("Model") then
			task.spawn(attach, m)
		end
	end)
	for _, m in folder:GetChildren() do
		if m:IsA("Model") then
			task.spawn(attach, m)
		end
	end
end

local match = workspace:WaitForChild("Match")
watch(match:WaitForChild("Oni"))
workspace.ChildAdded:Connect(function(c)
	if c.Name == "Match" then
		watch(c:WaitForChild("Oni"))
	end
end)

-- Outline budget and draw order, 4 times a second, plus on the next frame after a spawn. Sorts the
-- list in place: no tables per tick.
local function budget()
	local cam = workspace.CurrentCamera.CFrame.Position
	for i = #list, 1, -1 do
		local o = list[i]
		if o.dead or not o.model.Parent then
			remove(o)
			table.remove(list, i)
		else
			o.d = (o.head.Position - cam).Magnitude
		end
	end
	table.sort(list, function(x, y)
		if x.boss ~= y.boss then
			return x.boss
		end
		return x.d < y.d
	end)
	local max = if player:GetAttribute("DevNoOniOutlines") then 0 else Config.PERF.maxOniOutlines
	for i, o in list do
		o.bar.ZIndex = #list - i + 1 -- nearer bars draw over farther ones
		if i <= max and not o.outline then
			local hl = Instance.new("Highlight")
			hl.Name = "OniOutline"
			hl.Adornee = o.model
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.FillTransparency = 1
			hl.OutlineColor = T.element[o.element].bright
			hl.OutlineTransparency = 0
			hl.Parent = o.model
			o.outline = hl
		elseif i > max and o.outline then
			o.outline:Destroy()
			o.outline = nil
		end
	end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.25 and not dirty then
		return
	end
	acc, dirty = 0, false
	budget()
end)

-- After the camera moves, so bars do not trail it by a frame.
RunService:BindToRenderStep("OniBars", Enum.RenderPriority.Camera.Value + 1, function()
	if #list == 0 then
		return
	end
	local cam, size, s = workspace.CurrentCamera, layer.AbsoluteSize, Ui.scale()
	for _, o in list do
		if not o.dead and o.model.Parent then
			placeBar(o, cam, size, s)
		end
	end
end)
