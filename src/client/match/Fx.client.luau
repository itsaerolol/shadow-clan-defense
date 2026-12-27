-- Effects: damage numbers, thrown shuriken, element hits, place
-- flash, unit rings, upgrade, sell, oni death (art-direction 4.2 and 4.3, m3-spec 6.1).
-- All client-side; the server only says what happened. Pools and timing live in FxPool.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Parent.Core.Ui)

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

-- Pools: shuriken are reused, never destroyed. Hidden parts wait far below the map.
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

-- Damage numbers (ui-system 2.9): size and colour by matchup. Pop in ~130 ms, float up, fade, gone at ~0.9 s.
-- Strong hits are large and gold, normal white, weak small and muted. At most Ui.maxHitNumbers() on
-- screen (Config.PERF.hitNumbers). The numbers are a fixed pool of slots driven by one FxPool job each:
-- no Part, BillboardGui or Tween is made per hit (m3 review M1).
local STYLE = {
	strong = { size = 26, color = Color3.fromRGB(255, 196, 48), font = Enum.Font.LuckiestGuy, w = 110 },
	normal = { size = 20, color = Color3.new(1, 1, 1), font = Enum.Font.LuckiestGuy, w = 90 },
	weak = { size = 15, color = Color3.fromRGB(200, 200, 210), font = Enum.Font.LuckiestGuy, w = 70 },
}
local HIDE_NUMBER = CFrame.new(0, -500, 0)
type Slot = {
	a: Part,
	g: BillboardGui,
	t: TextLabel,
	stroke: UIStroke,
	scale: UIScale,
	marks: { [string]: GuiObject },
	token: number,
	busy: boolean,
	born: number,
}
local slots: { Slot } = {}
local recent = {} -- [oniId] = { at, slot, token, total }

local function newSlot(): Slot
	local a = anchor(Vector3.zero)
	a.CFrame = HIDE_NUMBER
	local g = Instance.new("BillboardGui")
	g.Name = "HitNumber"
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Adornee = a
	g.Enabled = false
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Parent = g
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(12, 12, 16)
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = t
	local scale = Instance.new("UIScale")
	scale.Parent = t
	g.Parent = a
	return { a = a, g = g, t = t, stroke = stroke, scale = scale, marks = {}, token = 0, busy = false, born = 0 }
end

-- A free slot, a new one while under the cap, or the oldest busy one.
local function takeSlot(): Slot
	local max = Ui.maxHitNumbers()
	local busy, oldest = 0, nil
	for i, sl in slots do
		if i > max then
			break
		end
		if not sl.busy then
			return sl
		end
		busy += 1
		if not oldest or sl.born < oldest.born then
			oldest = sl
		end
	end
	if #slots < max then
		local sl = newSlot()
		table.insert(slots, sl)
		return sl
	end
	return oldest :: Slot
end

local Prefs = require(script.Parent.Parent.Core.Prefs)
local function number(pos: Vector3, amount: number, matchup: string, element: string?, oniId: number?)
	if not Prefs.get("damageNumbers") then
		return
	end
	-- Extra hits on the same oni within 0.1 s merge into one number.
	local r = oniId and oniId ~= 0 and recent[oniId]
	if r and os.clock() - r.at <= 0.1 and r.slot.token == r.token then
		r.total += amount
		r.slot.t.Text = tostring(r.total)
		return
	end
	local st = STYLE[matchup] or STYLE.normal
	local sl = takeSlot()
	sl.token += 1
	local token = sl.token
	sl.busy = true
	sl.born = os.clock()
	local start = CFrame.new(pos + Vector3.new(math.random(-6, 6) / 10, 0, 0))
	sl.a.CFrame = start
	sl.g.Size = UDim2.fromOffset(st.w, st.size * 1.6)
	sl.t.Font = st.font
	sl.t.TextSize = st.size
	sl.t.TextColor3 = st.color
	sl.t.TextTransparency = 0
	sl.t.Text = tostring(amount)
	sl.t.Size = UDim2.fromScale(1, 1)
	sl.stroke.Thickness = if st.size >= 26 then 3 elseif st.size >= 18 then 2.5 else 1.6
	sl.stroke.Transparency = 0
	sl.scale.Scale = 0
	for _, m in sl.marks do
		m.Visible = false
	end
	if matchup == "strong" and element and Ui.T.element[element] then
		-- The attacker's element mark beside a strong hit (one per element per slot, made once).
		sl.t.Size = UDim2.new(1, -16, 1, 0)
		local m = sl.marks[element]
		if not m then
			m = Ui.mark(sl.g, element, 14, Ui.T.element[element].bright, { Position = UDim2.new(1, -16, 0.5, -7) })
			sl.marks[element] = m
		end
		m.Visible = true
	end
	sl.g.Enabled = true
	if oniId and oniId ~= 0 then
		-- Drop stale merge entries so the table stays small over a long match.
		for id, old in recent do
			if os.clock() - old.at > 0.1 then
				recent[id] = nil
			end
		end
		recent[oniId] = { at = os.clock(), slot = sl, token = token, total = amount }
	end
	-- 0 to 0.13 s pop (Back out), 0 to 0.9 s rise 2 studs (Quad out), 0.6 to 0.9 s fade, gone at 0.95 s.
	FxPool.run(0.95, function(k)
		if sl.token ~= token then
			return
		end
		local s = k * 0.95
		sl.scale.Scale = TweenService:GetValue(math.min(1, s / 0.13), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		sl.a.CFrame = start + Vector3.new(0, 2 * TweenService:GetValue(math.min(1, s / 0.9), Enum.EasingStyle.Quad, Enum.EasingDirection.Out), 0)
		local fade = math.clamp((s - 0.6) / 0.3, 0, 1)
		sl.t.TextTransparency = fade
		sl.stroke.Transparency = fade
	end, function()
		if sl.token ~= token then
			return
		end
		sl.busy = false
		sl.g.Enabled = false
		sl.a.CFrame = HIDE_NUMBER
	end)
end

local hitEffect -- defined with the M3 effects below
remotes.Hits.OnClientEvent:Connect(function(batch)
	-- Only the last few entries can show a number before the cap recycles them, so only those try.
	local first = math.max(1, #batch - Ui.maxHitNumbers() + 1)
	for i, h in batch do
		if i >= first then
			number(h[1], h[2], h[3], h[4], h[5])
		end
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
	if #hitTimes >= (if FxPool.low() then Config.PERF.hitEffects.low else Config.PERF.hitEffects.full) then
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
-- Gold reward numbers: a pool of Config.PERF.goldNumbers slots (m3 review M2), oldest reused.
type GoldSlot = { a: Part, t: TextLabel, stroke: UIStroke, g: BillboardGui, token: number, busy: boolean, born: number }
local goldSlots: { GoldSlot } = {}
local function goldSlot(): GoldSlot
	local oldest
	for _, sl in goldSlots do
		if not sl.busy then
			return sl
		end
		if not oldest or sl.born < oldest.born then
			oldest = sl
		end
	end
	if #goldSlots < Config.PERF.goldNumbers then
		local a = anchor(Vector3.zero)
		local g = Instance.new("BillboardGui")
		g.AlwaysOnTop = true
		g.LightInfluence = 0
		g.Adornee = a
		g.Enabled = false
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.LuckiestGuy
		t.TextColor3 = GOLD
		t.Parent = g
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(12, 12, 16)
		stroke.Thickness = 2.5
		stroke.Parent = t
		g.Parent = a
		local sl = { a = a, t = t, stroke = stroke, g = g, token = 0, busy = false, born = 0 }
		table.insert(goldSlots, sl)
		return sl
	end
	return oldest
end

local function goldNumber(pos: Vector3, n: number, big: boolean?)
	local sl = goldSlot()
	sl.token += 1
	local token = sl.token
	sl.busy, sl.born = true, os.clock()
	local size = if big then 30 else 22
	sl.g.Size = UDim2.fromOffset(120, size * 1.6)
	sl.t.TextSize = size
	sl.t.Text = "+" .. tostring(n)
	sl.g.Enabled = true
	run(0.5, function(k)
		if sl.token ~= token then
			return
		end
		sl.a.CFrame = CFrame.new(pos + Vector3.new(0, 2 * (1 - (1 - k) ^ 2), 0))
		local fade = math.max(0, (k - 0.6) / 0.4)
		sl.t.TextTransparency = fade
		sl.stroke.Transparency = fade
	end, function()
		if sl.token ~= token then
			return
		end
		sl.busy = false
		sl.g.Enabled = false
		sl.a.CFrame = CFrame.new(0, -500, 0)
	end)
end

---------------------------------------------------------------------------
-- Unit rings: a cyan circle under every placed unit, diameter 4.4, stroke 0.06, transparency
-- 0.15, permanent. Drawn on the server's Ring part (which stays as the tap target).

type UnitRing = { gui: SurfaceGui, stroke: UIStroke, color: Color3 }
local unitRings: { [Model]: UnitRing } = {}
local Cosmetics = require(game:GetService("ReplicatedStorage").Shared.Cosmetics)
local BEADS = {
	wave = { n = 10, size = 0.34, round = true },
	thorn = { n = 12, size = 0.3, round = false },
	sun = { n = 8, size = 0.46, round = false },
	ink = { n = 5, size = 0.52, round = true },
	brush = { n = 6, size = 0.42, round = false },
	seal = { n = 4, size = 0.56, round = false },
}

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
	-- M7 deploy mark (m7-spec 10.3): same ring size and brightness, the mark's colour and beads.
	local mark = Cosmetics.byId[model:GetAttribute("Mark") or ""]
	if mark and mark.color then
		local h, sat, v = mark.color:ToHSV()
		s.Color = Color3.fromHSV(h, sat, math.max(v, 0.85))
		local beads = BEADS[mark.shape or ""] or { n = 8, size = 0.34, round = true }
		for i = 1, beads.n do
			local a = (i - 1) / beads.n * math.pi * 2
			local bead = Instance.new("Frame")
			bead.AnchorPoint = Vector2.new(0.5, 0.5)
			bead.Position = UDim2.fromScale(0.5 + 0.53 * math.cos(a), 0.5 + 0.53 * math.sin(a))
			bead.Size = UDim2.fromOffset(beads.size * 40, beads.size * 40)
			bead.Rotation = math.deg(a) + 45
			bead.BackgroundColor3 = s.Color
			bead.BorderSizePixel = 0
			if beads.round then
				local round = Instance.new("UICorner")
				round.CornerRadius = UDim.new(0.5, 0)
				round.Parent = bead
			end
			bead.BackgroundTransparency = s.Transparency
			s:GetPropertyChangedSignal("Transparency"):Connect(function()
				bead.BackgroundTransparency = s.Transparency
			end)
			bead.Parent = f -- so it shrinks with the ring on sell
		end
	end
	g.Parent = part
	local r = { gui = g, stroke = s, color = s.Color }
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
	local k0 = root and key(onGround(root.Position))
	local t0 = k0 and placedAt[k0]
	if k0 then
		placedAt[k0] = nil -- read once (L5)
	end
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
			r.stroke.Color = WHITE:Lerp(r.color, k)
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

---------------------------------------------------------------------------
-- Moving (MV-2): the ninja vanishes in a smoke puff and appears in one at the new spot. Puffs
-- start a few a frame, so a flag on a whole army costs no spike. Reduce motion: fades only.

local puffs: { Vector3 } = {}
RunService.Heartbeat:Connect(function()
	for _ = 1, math.min(Config.MOVE.puffsPerFrame, #puffs) do
		local at = table.remove(puffs, 1) :: Vector3
		emit("smoke", CFrame.new(at + Vector3.new(0, 2.5, 0)), Config.MOVE.puffParticles, {
			Color = cs(Color3.fromRGB(160, 160, 174), Color3.fromRGB(78, 78, 92)),
			Size = ns(3, 5, 2),
			Transparency = ns(0, 0.15, 1), -- dense enough to read on a phone
			Speed = NumberRange.new(2, 5),
			Lifetime = NumberRange.new(0.45, 0.7),
		})
	end
end)

local function setFade(model: Model, k: number)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = k
		end
	end
end

local function watchMove(model: Model)
	local from: Vector3? = nil
	local to: Vector3? = nil
	model:GetAttributeChangedSignal("Moving"):Connect(function()
		local going = model:GetAttribute("Moving")
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if going then
			to = going
			from = root and onGround(root.Position)
			if FxPool.reduced() then
				run(Config.MOVE.seconds, function(k)
					if model:GetAttribute("Moving") and not model:GetAttribute("Sold") then
						setFade(model, k)
					end
				end)
			end
		elseif from and to then
			if not FxPool.reduced() then
				table.insert(puffs, from)
				table.insert(puffs, to)
			end
			-- It appears out of the smoke, or (Reduce motion) simply fades in.
			setFade(model, 1)
			run(0.2, function(k)
				if not model:GetAttribute("Moving") and not model:GetAttribute("Sold") then
					setFade(model, 1 - k)
				end
			end)
			from, to = nil, nil
		end
	end)
end

local function watchUnit(model: Instance)
	if not model:IsA("Model") then
		return
	end
	watchMove(model)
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

local deathWindow = { at = 0, n = 0 }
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
	local reward = model:GetAttribute("Reward")
	if typeof(reward) == "number" and reward > 0 then
		goldNumber(pos + Vector3.new(0, 3 * m, 0), reward, m > 1)
	end
	-- Budget (m3 review M2): at most Config.PERF.fullDeathsPerTenth full deaths each 0.1 s. The rest,
	-- and every death in Low detail, only fade: no flash, smoke or Model:ScaleTo, which rescales
	-- every part and joint each frame.
	local now = os.clock()
	if now - deathWindow.at > 0.1 then
		deathWindow.at, deathWindow.n = now, 0
	end
	deathWindow.n += 1
	if FxPool.low() or deathWindow.n > Config.PERF.fullDeathsPerTenth then
		run(0.29, function(k)
			for _, p in parts do
				p.LocalTransparencyModifier = k
			end
		end)
		return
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
	local units = match:WaitForChild("Towers", 10)
	if units then
		units.ChildAdded:Connect(watchUnit)
		for _, m in units:GetChildren() do
			watchUnit(m)
		end
	end
end

-- Oni by tag: they sit under one Model per element (world-pass 3.7.1).
CollectionService:GetInstanceAddedSignal("Oni"):Connect(watchOni)
for _, m in CollectionService:GetTagged("Oni") do
	task.spawn(watchOni, m)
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
