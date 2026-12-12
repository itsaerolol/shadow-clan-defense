-- Effects: damage numbers, thrown shuriken, coins paid into the gate pad, element hits, place
-- flash, unit rings, upgrade, sell, oni death (art-direction 4.2 and 4.3, m3-spec 6.1).
-- All client-side; the server only says what happened. Pools and timing live in FxPool.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ui = require(script.Parent.Ui)

local FxPool = require(script.Parent.FxPool)
local fx = FxPool.folder

local GOLD = Color3.fromRGB(245, 196, 64)

local function anchor(pos: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(pos)
	p.Parent = fx
	return p
end

-- Pools: shuriken and coins are reused, never destroyed. Hidden parts wait far below the map.
local HIDE = CFrame.new(0, -500, 0)
local pools = {} -- [kind] = { Part }

local function take(kind: string, make: () -> Part): Part
	local pool = pools[kind]
	if pool and #pool > 0 then
		return table.remove(pool)
	end
	local part = make()
	part:SetAttribute("Pool", kind)
	part.Parent = fx
	return part
end

local function give(part: Part)
	part.CFrame = HIDE
	local kind = part:GetAttribute("Pool")
	pools[kind] = pools[kind] or {}
	table.insert(pools[kind], part)
end

-- Arcs in flight, all moved by one Heartbeat connection (Heartbeat keeps running while the window
-- is minimized; RenderStepped does not, and stalled arcs never return their parts).
local arcs = {} -- { part, a, getB, height, time, t0, done }

RunService.Heartbeat:Connect(function()
	if #arcs == 0 then
		return
	end
	local now = os.clock()
	local i = 1
	while i <= #arcs do
		local f = arcs[i]
		local k = math.min(1, (now - f.t0) / f.time)
		local e = k * k
		local pos = f.a:Lerp(f.getB(), e) + Vector3.new(0, math.sin(e * math.pi) * f.height, 0)
		f.part.CFrame = CFrame.new(pos) * CFrame.Angles(0, k * 12, math.pi / 2)
		if k >= 1 then
			arcs[i] = arcs[#arcs]
			arcs[#arcs] = nil
			give(f.part)
			if f.done then
				f.done()
			end
		else
			i += 1
		end
	end
end)

-- Arc a pooled part from a to b over `time` seconds, easing in, then return it and call done.
local function arc(part: BasePart, a: Vector3, getB: () -> Vector3, height: number, time: number, done: (() -> ())?)
	part.CFrame = CFrame.new(a)
	table.insert(arcs, { part = part, a = a, getB = getB, height = height, time = time, t0 = os.clock(), done = done })
end

local function newCoin(): Part
	local c = Instance.new("Part")
	c.Shape = Enum.PartType.Cylinder
	c.Size = Vector3.new(0.2, 1.0, 1.0)
	c.Color = GOLD
	c.Material = Enum.Material.SmoothPlastic
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.CastShadow = false
	c.CFrame = HIDE
	return c
end

local function newShuriken(): Part
	local s = Instance.new("Part")
	s.Size = Vector3.new(0.6, 0.08, 0.6)
	s.Color = Color3.fromRGB(60, 62, 70)
	s.Material = Enum.Material.Metal
	s.Anchored = true
	s.CanCollide = false
	s.CanQuery = false
	s.CanTouch = false
	s.CastShadow = false
	s.CFrame = HIDE
	return s
end

local function rootPos(p: Player?): Vector3?
	local char = p and p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root and root.Position + Vector3.new(0, 1.5, 0)
end

-- Damage numbers (ui-system 2.9): size and colour by matchup. Pop in ~130 ms, float up, fade, gone at ~0.9 s.
-- Strong hits are large and gold, normal white, weak small and muted. At most MAX_NUMBERS on screen.
local MAX_NUMBERS = 12
local STYLE = {
	strong = { size = 26, color = Color3.fromRGB(255, 196, 48), font = Enum.Font.LuckiestGuy, w = 110 },
	normal = { size = 20, color = Color3.new(1, 1, 1), font = Enum.Font.LuckiestGuy, w = 90 },
	weak = { size = 15, color = Color3.fromRGB(200, 200, 210), font = Enum.Font.LuckiestGuy, w = 70 },
}
local live = {}
local recent = {} -- [oniId] = { at, label, total }

local Prefs = require(script.Parent.Prefs)
local function number(pos: Vector3, amount: number, matchup: string, element: string?, oniId: number?)
	if not Prefs.get("damageNumbers") then
		return
	end
	-- Extra hits on the same oni within 0.1 s merge into one number.
	local r = oniId and oniId ~= 0 and recent[oniId]
	if r and os.clock() - r.at <= 0.1 and r.label.Parent then
		r.total += amount
		r.label.Text = tostring(r.total)
		return
	end
	while #live > 0 and #live >= math.min(MAX_NUMBERS, Ui.maxHitNumbers()) do
		local old = table.remove(live, 1)
		if old then
			old:Destroy()
		end
	end
	local st = STYLE[matchup] or STYLE.normal
	local a = anchor(pos + Vector3.new(math.random(-6, 6) / 10, 0, 0))
	table.insert(live, a)
	local g = Instance.new("BillboardGui")
	g.Name = "HitNumber"
	g.Size = UDim2.fromOffset(st.w, st.size * 1.6)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Adornee = a
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = st.font
	t.TextSize = st.size
	t.TextColor3 = st.color
	t.Text = tostring(amount)
	t.Parent = g
	if oniId and oniId ~= 0 then
		-- Drop stale merge entries so the table stays small over a long match.
		for id, old in recent do
			if os.clock() - old.at > 0.1 then
				recent[id] = nil
			end
		end
		recent[oniId] = { at = os.clock(), label = t, total = amount }
	end
	if matchup == "strong" and element and Ui.T.element[element] then
		-- The attacker's element mark beside a strong hit.
		t.Size = UDim2.new(1, -16, 1, 0)
		Ui.mark(g, element, 14, Ui.T.element[element].bright, { Position = UDim2.new(1, -16, 0.5, -7) })
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(12, 12, 16)
	stroke.Thickness = if st.size >= 26 then 3 elseif st.size >= 18 then 2.5 else 1.6
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = t
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = t
	g.Parent = a
	TweenService:Create(scale, TweenInfo.new(0.13, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(a, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = a.CFrame + Vector3.new(0, 2, 0) }):Play()
	task.delay(0.6, function()
		TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	end)
	task.delay(0.95, function()
		local i = table.find(live, a)
		if i then
			table.remove(live, i)
		end
		a:Destroy()
	end)
end

local hitEffect -- defined with the M3 effects below
remotes.Hits.OnClientEvent:Connect(function(batch)
	for _, h in batch do
		number(h[1], h[2], h[3], h[4], h[5])
		hitEffect(h[1], h[4], h[3])
	end
end)

-- Shuriken from a ninja post to its target.
remotes.Shot.OnClientEvent:Connect(function(batch)
	for _, shot in batch do
		local from, target = shot[1], shot[2]
		if typeof(target) == "Instance" and target.Parent then
			local last = from
			arc(take("shuriken", newShuriken), from, function()
				local root = target.Parent and target:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					last = root.Position + Vector3.new(0, 0.8, 0)
				end
				return last
			end, 1.0, 0.15)
		end
	end
end)

-- Coins from a player to the gate pad they stand on. A batch holds the chunks paid since
-- the last one; up to 3 coins are drawn per player, a little apart.
remotes.Pay.OnClientEvent:Connect(function(batch)
	for _, pay in batch do
		local p, to, n = pay[1], pay[2], pay[3]
		for k = 1, math.min(n, 3) do
			task.delay((k - 1) * 0.04, function()
				local from = rootPos(p)
				if from then
					arc(take("coin", newCoin), from, function()
						return to + Vector3.new(0, 0.5, 0)
					end, 3, 0.2)
				end
			end)
		end
	end
end)

-- Shrine hit (an oni leaked): FxWorld.client flashes the hut and dims its lanterns.

---------------------------------------------------------------------------
-- M3 effects (S8). Colour keys: E = the element colour, E+ = E lerped 50% to white.

local run, after, emit = FxPool.run, FxPool.after, FxPool.emit
local ns, cs = FxPool.ns, FxPool.cs
local WHITE = Color3.new(1, 1, 1)
local INK = FxPool.INK
local CYAN = Color3.fromRGB(70, 230, 255)

local function E(element: string?): Color3
	local t = element and Ui.T.element[element]
	return if t then t.bright else WHITE
end
local function Eplus(element: string?): Color3
	return E(element):Lerp(WHITE, 0.5)
end

local function groundY(): number
	return workspace:GetAttribute("GroundY") or 0
end

local function onGround(pos: Vector3): Vector3
	return Vector3.new(pos.X, groundY(), pos.Z)
end

-- Hit star: 4 thin white Neon bars crossed at 0, 45, 90, 135 degrees, facing the camera.
-- Scale 0.4 to 1.0 to 0 over 100 ms.
local function newStar(): BasePart
	local m = Instance.new("Part")
	m.Transparency = 1
	m.Size = Vector3.new(0.1, 0.1, 0.1)
	for i = 0, 3 do
		local bar = Instance.new("Part")
		bar.Name = "Bar" .. i
		bar.Material = Enum.Material.Neon
		bar.Anchored = true
		bar.CanCollide = false
		bar.CanQuery = false
		bar.CanTouch = false
		bar.CastShadow = false
		bar.Size = Vector3.new(0.12, 2.4, 0.12)
		bar.CFrame = CFrame.new(0, -500, 0)
		bar.Parent = m
	end
	return m
end

local function star(pos: Vector3, tint: Color3, scale: number)
	local m = FxPool.part("star", newStar)
	local bars = m:GetChildren()
	for _, b in bars do
		(b :: BasePart).Color = tint
	end
	run(0.1, function(k)
		local s = if k < 0.3 then 0.4 + 0.6 * (k / 0.3) else 1 - (k - 0.3) / 0.7
		s *= scale
		local cam = workspace.CurrentCamera
		local face = if cam then CFrame.lookAt(pos, cam.CFrame.Position) else CFrame.new(pos)
		for i, b in bars do
			local bar = b :: BasePart
			bar.Size = Vector3.new(0.12 * scale, 2.4 * math.max(s, 0.01), 0.12 * scale)
			bar.CFrame = face * CFrame.Angles(0, 0, math.rad((i - 1) * 45))
		end
	end, function()
		for _, b in bars do
			(b :: BasePart).CFrame = CFrame.new(0, -500, 0)
		end
		FxPool.free(m)
	end)
end

-- At most 12 hit effects started per 0.5 s (6 in Low detail). Extra hits show the number only.
local hitTimes: { number } = {}
local function hitAllowed(): boolean
	local now = os.clock()
	while hitTimes[1] and now - hitTimes[1] > 0.5 do
		table.remove(hitTimes, 1)
	end
	if #hitTimes >= (if FxPool.low() then 6 else 12) then
		return false
	end
	table.insert(hitTimes, now)
	return true
end

local HIT = {}
-- Fire: tinted star, ember burst, tiny scorch disc on the ground. Gone by 450.
function HIT.Fire(pos: Vector3, size: number, starScale: number?)
	if starScale then
		star(pos, Color3.fromRGB(255, 220, 140), starScale)
	end
	emit("ember", pos, math.max(1, math.round(12 * size)), { Size = ns(0.5 * size, 0) })
	local g = onGround(pos)
	local disc = FxPool.part("scorch", function()
		local d = Instance.new("Part")
		d.Shape = Enum.PartType.Cylinder
		d.Material = Enum.Material.SmoothPlastic
		d.Color = Color3.fromRGB(40, 30, 28)
		return d
	end)
	run(0.45, function(k)
		disc.Size = Vector3.new(0.05, 1.4 * size, 1.4 * size)
		disc.CFrame = CFrame.new(g + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		disc.Transparency = 0.35 + 0.65 * k
	end, function()
		FxPool.free(disc)
	end)
end
-- Wind: two crescent slashes in E+, crossed at 60 degrees, 40 ms apart. Streak burst.
function HIT.Wind(pos: Vector3, size: number, _starScale: number?)
	local c = Eplus("Wind")
	local base = math.random() * math.pi
	FxPool.slash(pos, base, c, 0.16, 5 * size)
	after(0.04, function()
		FxPool.slash(pos, base + math.rad(60), c, 0.16, 5 * size)
	end)
	local cam = workspace.CurrentCamera
	local dir = if cam then cam.CFrame.RightVector else Vector3.xAxis
	if math.random() < 0.5 then
		dir = -dir
	end
	emit("streak", CFrame.lookAt(pos, pos + dir), math.max(1, math.round(8 * size)), { Size = ns(0.35 * size, 0) })
end
-- Earth: ochre star, 5 rock chips, dust puff and a dust ring 1 to 5 studs in 300. Gone by 500.
function HIT.Earth(pos: Vector3, size: number, starScale: number?)
	if starScale then
		star(pos, Color3.fromRGB(232, 176, 62), starScale)
	end
	local chip = 0.3 + math.random() * 0.2
	FxPool.debris(pos, math.max(1, math.round(5 * size)), Vector3.new(chip, chip, chip) * size, Color3.fromRGB(150, 120, 80), NumberRange.new(12, 18), 0.45)
	local g = onGround(pos)
	emit("smoke", g + Vector3.new(0, 0.5, 0), 6, { Color = cs(Color3.fromRGB(200, 176, 130)), Size = ns(1.2 * size, 3.0 * size, 0) })
	FxPool.ring(g, 1 * size, 5 * size, 0.3, Color3.fromRGB(200, 176, 130), 0.18, 0.2)
end
-- Water: droplet splash, blue ground ring 1 to 4 in 280, one white arc.
function HIT.Water(pos: Vector3, size: number, _starScale: number?)
	emit("droplet", pos, math.max(1, math.round(14 * size)), { Size = ns(0.4 * size, 0.1 * size) })
	FxPool.ring(onGround(pos), 1 * size, 4 * size, 0.28, E("Water"), 0.18, 0.1)
	FxPool.slash(pos + Vector3.new(0, 0.6, 0), math.rad(-20 + math.random() * 40), WHITE, 0.16, 3.5 * size)
end

-- Strong (1.5x): the element hit plus a second, larger star. Weak (0.75x): 60% size, no star.
hitEffect = function(pos: Vector3, element: string?, matchup: string?)
	local f = element and HIT[element]
	if not f or not hitAllowed() then
		return
	end
	if matchup == "weak" then
		f(pos, 0.6, nil)
	else
		f(pos, 1, 1)
		if matchup == "strong" then
			star(pos, WHITE, 1.6)
		end
	end
end

-- Gold "+N" that rises 2 studs and fades over 0.5 s (D7: no ground coins).
local function goldNumber(pos: Vector3, n: number, big: boolean?)
	local a = anchor(pos)
	local size = if big then 30 else 22
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(120, size * 1.6)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Adornee = a
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextSize = size
	t.TextColor3 = GOLD
	t.Text = "+" .. tostring(n)
	t.Parent = g
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(12, 12, 16)
	stroke.Thickness = 2.5
	stroke.Parent = t
	g.Parent = a
	run(0.5, function(k)
		a.CFrame = CFrame.new(pos + Vector3.new(0, 2 * (1 - (1 - k) ^ 2), 0))
		local fade = math.max(0, (k - 0.6) / 0.4)
		t.TextTransparency = fade
		stroke.Transparency = fade
	end, function()
		a:Destroy()
	end)
end

---------------------------------------------------------------------------
-- Unit rings: a cyan circle under every placed unit, diameter 4.4, stroke 0.06, transparency
-- 0.15, permanent. Drawn on the server's Ring part (which stays as the tap target).

type UnitRing = { gui: SurfaceGui, stroke: UIStroke }
local unitRings: { [Model]: UnitRing } = {}

local function ringFor(model: Model): UnitRing?
	local have = unitRings[model]
	if have then
		return have
	end
	local part = model:FindFirstChild("Ring") :: BasePart?
	if not part then
		return nil
	end
	local g = Instance.new("SurfaceGui")
	g.Name = "UnitRing"
	-- The Ring part is a Cylinder turned on its side: its round faces are Left and Right.
	g.Face = Enum.NormalId.Right
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundTransparency = 1
	f.Parent = g
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = CYAN
	s.Thickness = 4.4 * 0.06 * 40
	s.Transparency = 0.15
	f.Size = UDim2.new(1, -2 * s.Thickness, 1, -2 * s.Thickness) -- the stroke draws outside the frame
	s.Parent = f
	g.Parent = part
	local r = { gui = g, stroke = s }
	unitRings[model] = r
	model.Destroying:Connect(function()
		unitRings[model] = nil
	end)
	return r
end

local function unitFrame(r: UnitRing): Frame
	return (r.stroke.Parent :: Frame)
end

---------------------------------------------------------------------------
-- Place flash (Aether's measured beat, our ink slash instead of their streak):
-- 0 to 60 white beam at peak, unit appears inside it at 30. 30 to 200 black slash across it.
-- 160 to 300 white ring 1 to 6 studs with 6 sparks. 400 all gone. Unit ring fades in 300 to 500.

local function newBeam(): BasePart
	local b = Instance.new("Part")
	b.Material = Enum.Material.Neon
	b.Color = WHITE
	return b
end

local placedAt: { [string]: number } = {} -- position key -> effect time, so the ring fade can find it
local function key(pos: Vector3): string
	return string.format("%d,%d", math.round(pos.X), math.round(pos.Z))
end

local function placeFlash(pos: Vector3)
	local g = onGround(pos)
	placedAt[key(g)] = FxPool.now()
	local beam = FxPool.part("placeBeam", newBeam)
	run(0.4, function(k)
		local t = k * 0.4
		-- full until 60 ms, then thins to 0.1 wide and fades by 300
		local f = if t <= 0.06 then 0 else math.min(1, (t - 0.06) / 0.24)
		local w = 1.2 + (0.1 - 1.2) * f
		beam.Size = Vector3.new(w, 14, w)
		beam.CFrame = CFrame.new(g + Vector3.new(0, 7, 0))
		beam.Transparency = 0.2 + 0.8 * f
	end, function()
		FxPool.free(beam)
	end)
	after(0.03, function()
		FxPool.slash(g + Vector3.new(0, 3, 0), math.rad(-25), INK, 0.17, 5)
	end)
	after(0.16, function()
		FxPool.ring(g, 1, 6, 0.14, WHITE, 0.18, 0)
		emit("spark", CFrame.new(g + Vector3.new(0, 0.3, 0)), 6)
	end)
end

-- Fade the unit ring in over 300 to 500 ms after its flash (now if no flash was seen).
local function ringIn(model: Model)
	local r = ringFor(model)
	if not r then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local t0 = root and placedAt[key(onGround(root.Position))]
	if not t0 or FxPool.now() - t0 > 0.5 then
		r.stroke.Transparency = 0.15
		return
	end
	r.stroke.Transparency = 1
	after(math.max(0, 0.3 - (FxPool.now() - t0)), function()
		run(0.2, function(k)
			r.stroke.Transparency = 1 - 0.85 * k
		end)
	end)
end

remotes.Placed.OnClientEvent:Connect(placeFlash)

---------------------------------------------------------------------------
-- Upgrade: a ring in E rises from the feet to the head over 300 and fades at the top.
-- 10 sparks in E+ at the top at 300. The unit ring flashes white.

local function upgradeFx(model: Model)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local element = model:GetAttribute("Element") :: string?
	local g = onGround(root.Position)
	FxPool.ring(g, 4.4, 4.4, 0.3, E(element), 0.06, 0, 5)
	after(0.3, function()
		emit("spark", CFrame.new(g + Vector3.new(0, 5, 0)), 10, {
			Color = cs(Eplus(element)), Speed = NumberRange.new(6), SpreadAngle = Vector2.new(40, 40), Lifetime = NumberRange.new(0.4),
		})
	end)
	local r = ringFor(model)
	if r then
		run(0.25, function(k)
			r.stroke.Color = WHITE:Lerp(CYAN, k)
		end)
	end
end

-- Sell: grey smoke puff, the unit sinks 1 stud and fades by 250, its ring shrinks to 0 in 200,
-- gold "+N" rises.
local function sellFx(model: Model)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local g = onGround(root.Position)
	emit("smoke", g + Vector3.new(0, 1.5, 0), 8, { Color = cs(Color3.fromRGB(150, 150, 158), Color3.fromRGB(90, 90, 100)) })
	local refund = model:GetAttribute("Refund")
	if typeof(refund) == "number" and refund > 0 then
		goldNumber(g + Vector3.new(0, 5, 0), refund)
	end
	local start = model:GetPivot()
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	run(0.25, function(k)
		if model.Parent then
			model:PivotTo(start - Vector3.new(0, k, 0))
		end
		for _, p in parts do
			p.LocalTransparencyModifier = k
		end
	end)
	local r = ringFor(model)
	if r then
		local f = unitFrame(r)
		run(0.2, function(k)
			local th = 4.4 * 0.06 * 40 * (1 - k)
			r.stroke.Thickness = th
			f.Size = UDim2.new(1 - k, -2 * th, 1 - k, -2 * th)
		end)
	end
end

local function watchUnit(model: Instance)
	if not model:IsA("Model") then
		return
	end
	task.defer(ringIn, model)
	local level = model:GetAttribute("Level") or 1
	model:GetAttributeChangedSignal("Level"):Connect(function()
		local now = model:GetAttribute("Level") or 1
		if now > level then
			upgradeFx(model)
		end
		level = now
	end)
	model:GetAttributeChangedSignal("Sold"):Connect(function()
		if model:GetAttribute("Sold") then
			sellFx(model)
		end
	end)
end

---------------------------------------------------------------------------
-- Oni death: the body flashes white 60 ms, then shrinks to 0.6 and fades by 350. A dark
-- purple smoke puff and 3 ink flecks at 60. Gold "+N" rises 0.5 s. Runner at 70% size;
-- Dozan at 160% with an 8-stud dust ring and Emit(18). A leak (Leaked) has no effect.

local DEATH = { kakeri = 0.7, dozan = 1.6, boss = 1.6 }

-- Boss death: white flash 100 ms, three ink slashes across the body at 0, 120 and 240,
-- then at 400 a big smoke burst, embers in the element colour and an 18 stud ring, while the
-- body shrinks and fades. Large gold number. Clear by 1,100 (the server linger).
local function bossDeathFx(model: Model, root: BasePart)
	local pos = root.Position
	local g = onGround(pos)
	local element = model:GetAttribute("Element") :: string?
	local parts: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(parts, d)
		end
	end
	FxPool.tint(parts, WHITE, 0.1)
	-- The slashes sit in front of the body toward the camera; at the root they are hidden inside it.
	-- Sized from the bounding box: the boss's size is built into its parts (GetScale is 1).
	local box = model:GetExtentsSize()
	local depth = math.max(box.X, box.Z) * 0.6
	for i, ang in { 35, -40, 80 } do
		after((i - 1) * 0.12, function()
			local cam = workspace.CurrentCamera
			local toCam = if cam then (cam.CFrame.Position - pos).Unit else Vector3.zAxis
			FxPool.slash(pos + Vector3.new(0, box.Y * 0.1, 0) + toCam * depth, math.rad(ang), INK, 0.2, box.Y * 0.7, box.Y * 0.075)
		end)
	end
	after(0.4, function()
		emit("smoke", CFrame.new(pos), 40, {
			Color = cs(Color3.fromRGB(70, 50, 90), Color3.fromRGB(30, 24, 40)),
			Size = ns(3, 8, 0),
			Lifetime = NumberRange.new(0.6, 0.9),
			Speed = NumberRange.new(5, 10),
		})
		emit("ember", CFrame.new(pos + Vector3.new(0, 2, 0)), 30, {
			Color = cs(Eplus(element), E(element)),
			Speed = NumberRange.new(12, 22),
		})
		FxPool.ring(g, 3, 18, 0.5, INK, 0.05, 0)
		local start = model:GetPivot()
		local scale0 = model:GetScale()
		run(0.4, function(k)
			if not model.Parent then
				return
			end
			pcall(function()
				model:ScaleTo(scale0 * (1 - 0.4 * k))
			end)
			model:PivotTo(start)
			for _, p in parts do
				p.LocalTransparencyModifier = k
			end
		end)
	end)
	local reward = model:GetAttribute("Reward")
	if typeof(reward) == "number" and reward > 0 then
		goldNumber(pos + Vector3.new(0, 6, 0), reward, true)
	end
end

local function deathFx(model: Model)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	if model:GetAttribute("Boss") then
		bossDeathFx(model, root)
		return
	end
	local typeId = model:GetAttribute("Type") :: string?
	local m = DEATH[typeId or ""] or 1
	local pos = root.Position
	local g = onGround(pos)
	local parts: { BasePart } = {}
	local colors: { Color3 } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(parts, d)
			table.insert(colors, d.Color)
		end
	end
	-- 0 to 60: white flash (a colour tween on the parts, not a Highlight).
	run(0.06, function(k)
		local w = if k < 0.5 then 1 else 1 - (k - 0.5) * 2
		for i, p in parts do
			p.Color = colors[i]:Lerp(WHITE, w)
		end
	end)
	after(0.06, function()
		emit("smoke", CFrame.new(pos), if m > 1 then 18 else 10, {
			Color = cs(Color3.fromRGB(70, 50, 90), Color3.fromRGB(30, 24, 40)),
			Size = ns(1.2 * m, 3.0 * m, 0),
		})
		FxPool.debris(pos + Vector3.new(0, 1, 0), 3, Vector3.new(0.25, 0.25, 0.25) * m, INK, NumberRange.new(10, 16), 0.3)
		if typeId == "dozan" then
			FxPool.ring(g, 2, 8, 0.4, Color3.fromRGB(200, 176, 130), 0.12, 0.2)
		end
		local start = model:GetPivot()
		local scale0 = model:GetScale()
		run(0.29, function(k)
			if not model.Parent then
				return
			end
			pcall(function()
				model:ScaleTo(scale0 * (1 - 0.4 * k))
			end)
			model:PivotTo(start)
			for _, p in parts do
				p.LocalTransparencyModifier = k
			end
		end)
	end)
	local reward = model:GetAttribute("Reward")
	if typeof(reward) == "number" and reward > 0 then
		goldNumber(pos + Vector3.new(0, 3 * m, 0), reward, m > 1)
	end
end

local function watchOni(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local fired = false
	local function check()
		if not fired and model:GetAttribute("Dying") and not model:GetAttribute("Leaked") then
			fired = true
			deathFx(model)
		end
	end
	model:GetAttributeChangedSignal("Dying"):Connect(check)
	check()
end

local function watchMatch(match: Instance)
	local oni = match:WaitForChild("Oni", 10)
	if oni then
		oni.ChildAdded:Connect(watchOni)
		for _, m in oni:GetChildren() do
			watchOni(m)
		end
	end
	local units = match:WaitForChild("Towers", 10)
	if units then
		units.ChildAdded:Connect(watchUnit)
		for _, m in units:GetChildren() do
			watchUnit(m)
		end
	end
end

local match = workspace:FindFirstChild("Match")
if match then
	task.spawn(watchMatch, match)
end
workspace.ChildAdded:Connect(function(c)
	if c.Name == "Match" then
		task.spawn(watchMatch, c)
	end
end)

-- For the dev bridge (X1, X2): fire any effect by name.
FxPool.effects.hit = function(pos: Vector3, element: string, matchup: string?)
	hitEffect(pos, element, matchup or "normal")
end
FxPool.effects.place = placeFlash
FxPool.effects.star = function(pos: Vector3, scale: number?)
	star(pos, WHITE, scale or 1)
end
FxPool.effects.gold = goldNumber
