--!strict
-- Pools and the frame loop for every client effect (m3-spec 6.1, art-direction 4.1).
--
-- * Emitters: 8 invisible anchors, each with 6 emitters (ember, streak, droplet, smoke, spark,
--   gold), all Enabled = false. Effects only ever call Emit(n). Round robin over the anchors.
-- * Debris: up to 40 small Parts thrown and shrunk by the frame loop. None in Low detail.
-- * Beams (ink slashes): 6, parented to nil while idle so nothing counts them.
-- * Rings: 6 flat parts with a SurfaceGui circle (3 in Low detail).
-- * Jobs: every timed change runs through FxPool.run, so FxPool.timeScale slows all of it
--   (and the emitters) for frame-by-frame captures (X2).
local RunService = game:GetService("RunService")

local Prefs = require(script.Parent.Parent.Core.Prefs)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Ui = require(script.Parent.Parent.Core.Ui)

local FxPool = {}

local folder = workspace:FindFirstChild("Fx") or Instance.new("Folder")
folder.Name = "Fx"
folder.Parent = workspace
FxPool.folder = folder

FxPool.timeScale = 1
FxPool.emitted = 0 -- particles sent by emit(), for the Low detail check (X5)
FxPool.INK = Color3.fromRGB(16, 16, 22)
FxPool.effects = {} :: { [string]: (...any) -> () } -- filled by Fx.client; Dev bridge calls them

local HIDE = CFrame.new(0, -500, 0)

function FxPool.low(): boolean
	return Prefs.get("lowDetail") == true
end

function FxPool.reduced(): boolean
	return Ui.reducedMotion()
end

-- Emit counts halve (rounded up) in Low detail.
function FxPool.n(count: number): number
	return if FxPool.low() then math.ceil(count / 2) else count
end

---------------------------------------------------------------------------
-- Jobs: fn(k) with k from 0 to 1 over `duration` seconds of effect time.

type Job = { t0: number, dur: number, fn: (number) -> (), done: (() -> ())? }
local jobs: { Job } = {}
local clock = 0 -- effect time, advanced by dt * timeScale

function FxPool.run(duration: number, fn: (number) -> (), done: (() -> ())?)
	fn(0)
	table.insert(jobs, { t0 = clock, dur = math.max(duration, 1e-3), fn = fn, done = done })
end

-- Runs fn after `seconds` of effect time.
function FxPool.after(seconds: number, fn: () -> ())
	table.insert(jobs, { t0 = clock + seconds, dur = 1e-3, fn = function(k)
		if k >= 1 then
			fn()
		end
	end })
end

function FxPool.now(): number
	return clock
end

---------------------------------------------------------------------------
-- Emitters

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local function ns(a: number, b: number?, c: number?): NumberSequence
	if c then
		return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.5, b :: number), NumberSequenceKeypoint.new(1, c) })
	end
	return NumberSequence.new(a, b or a)
end
FxPool.ns = ns

local function cs(a: Color3, b: Color3?, c: Color3?): ColorSequence
	if c then
		return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.5, b :: Color3), ColorSequenceKeypoint.new(1, c) })
	end
	return ColorSequence.new(a, b or a)
end
FxPool.cs = cs

-- Base settings per kind (art-direction 4.2 and 4.3). Effects override what they need.
local KINDS: { [string]: { [string]: any } } = {
	ember = { Texture = SPARKLE, Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(10, 18), SpreadAngle = Vector2.new(180, 180),
		Size = ns(0.5, 0), Color = cs(Color3.fromRGB(255, 230, 150), Color3.fromRGB(226, 98, 42), Color3.fromRGB(120, 30, 20)), LightEmission = 1,
		Acceleration = Vector3.new(0, 14, 0), Drag = 4, Transparency = ns(0, 0.2), Squash = ns(0), RotSpeed = NumberRange.new(0), EmissionDirection = Enum.NormalId.Top },
	streak = { Texture = SPARKLE, Lifetime = NumberRange.new(0.2, 0.3), Speed = NumberRange.new(22, 30), SpreadAngle = Vector2.new(25, 25),
		Size = ns(0.35, 0), Squash = ns(2.5), Color = cs(Color3.new(1, 1, 1), Color3.fromRGB(52, 178, 150)), LightEmission = 0.8, Drag = 6,
		Acceleration = Vector3.zero, Transparency = ns(0, 0.3), RotSpeed = NumberRange.new(0), EmissionDirection = Enum.NormalId.Front },
	droplet = { Texture = SPARKLE, Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(8, 14), SpreadAngle = Vector2.new(60, 60),
		Size = ns(0.4, 0.1), Color = cs(Color3.fromRGB(220, 240, 255), Color3.fromRGB(54, 118, 214)), Acceleration = Vector3.new(0, -40, 0),
		LightEmission = 0.4, Drag = 0, Transparency = ns(0, 0.3), Squash = ns(0), RotSpeed = NumberRange.new(0), EmissionDirection = Enum.NormalId.Top },
	smoke = { Texture = SMOKE, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(180, 180),
		Size = ns(1.2, 3.0, 0), Transparency = ns(0.2, 1), Color = cs(Color3.fromRGB(90, 90, 100), Color3.fromRGB(40, 40, 48)),
		RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360), Drag = 3, LightEmission = 0, Acceleration = Vector3.zero, Squash = ns(0),
		EmissionDirection = Enum.NormalId.Top },
	spark = { Texture = SPARKLE, Lifetime = NumberRange.new(0.3), Speed = NumberRange.new(9), SpreadAngle = Vector2.new(180, 0),
		Size = ns(0.5, 0), Color = cs(Color3.new(1, 1, 1)), LightEmission = 1, Drag = 0, Acceleration = Vector3.zero, Transparency = ns(0),
		Squash = ns(0), RotSpeed = NumberRange.new(0), EmissionDirection = Enum.NormalId.Top },
	gold = { Texture = SPARKLE, Lifetime = NumberRange.new(0.4), Speed = NumberRange.new(10), SpreadAngle = Vector2.new(180, 180),
		Size = ns(0.5, 0), Color = cs(Color3.fromRGB(245, 196, 64)), LightEmission = 1, Drag = 0, Acceleration = Vector3.zero, Transparency = ns(0),
		Squash = ns(0), RotSpeed = NumberRange.new(0), EmissionDirection = Enum.NormalId.Top },
}
local KIND_LIST = { "ember", "streak", "droplet", "smoke", "spark", "gold" }

type Anchor = { part: Part, em: { [string]: ParticleEmitter } }
local anchors: { Anchor } = {}
for i = 1, Config.PERF.fxAnchors do
	local p = Instance.new("Part")
	p.Name = "FxAnchor" .. i
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.4, 0.4, 0.4)
	p.CFrame = HIDE
	local em = {}
	for _, kind in KIND_LIST do
		local e = Instance.new("ParticleEmitter")
		e.Name = kind
		e.Enabled = false
		e.Rate = 0
		for k, v in KINDS[kind] do
			(e :: any)[k] = v
		end
		e.Parent = p
		em[kind] = e
	end
	p.Parent = folder
	anchors[i] = { part = p, em = em }
end
local nextAnchor = 0

-- (A new emitter's default texture is the sparkle; an empty Texture draws nothing.)
-- Emit `count` particles of `kind` at `cf` (a CFrame or a position; the emitter's Top face
-- points along the CFrame's up vector). Overrides set any emitter property for this burst.
function FxPool.emit(kind: string, at: CFrame | Vector3, count: number, over: { [string]: any }?)
	count = FxPool.n(count)
	if count <= 0 then
		return
	end
	nextAnchor = nextAnchor % #anchors + 1
	local a = anchors[nextAnchor]
	a.part.CFrame = if typeof(at) == "Vector3" then CFrame.new(at) else at
	local e = a.em[kind]
	for k, v in KINDS[kind] do
		(e :: any)[k] = v
	end
	if over then
		for k, v in over do
			(e :: any)[k] = v
		end
	end
	e.TimeScale = FxPool.timeScale
	e:Emit(count)
	FxPool.emitted += count
end

-- Effect speed for captures (dev bridge): also retimes particles already in the air.
function FxPool.setTimeScale(s: number)
	FxPool.timeScale = s
	for _, a in anchors do
		for _, e in a.em do
			e.TimeScale = s
		end
	end
end
FxPool.effects.emit = FxPool.emit

---------------------------------------------------------------------------
-- Simple part pools (stars, discs, flecks). Parts wait far below the map.

local pools: { [string]: { BasePart } } = {}

function FxPool.part(kind: string, make: () -> BasePart): BasePart
	local list = pools[kind]
	if list and #list > 0 then
		local p = table.remove(list) :: BasePart
		return p
	end
	local p = make()
	p:SetAttribute("Pool", kind)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = folder
	return p
end

function FxPool.free(p: BasePart)
	p.CFrame = HIDE
	local kind = p:GetAttribute("Pool") :: string
	pools[kind] = pools[kind] or {}
	table.insert(pools[kind], p)
end

---------------------------------------------------------------------------
-- Debris: thrown parts that spin, fall and shrink to 0. At most 40 alive; none in Low detail.

local MAX_DEBRIS = Config.PERF.maxDebris
local debrisAlive = 0

function FxPool.debris(pos: Vector3, count: number, size: Vector3, color: Color3, speed: NumberRange, life: number, up: number?)
	if FxPool.low() then
		return
	end
	for _ = 1, count do
		if debrisAlive >= MAX_DEBRIS then
			return
		end
		debrisAlive += 1
		local p = FxPool.part("debris", function()
			local d = Instance.new("Part")
			d.Material = Enum.Material.SmoothPlastic
			return d
		end)
		p.Size = size
		p.Color = color
		p.Transparency = 0
		local ang = math.random() * math.pi * 2
		local sp = speed.Min + math.random() * (speed.Max - speed.Min)
		local v = Vector3.new(math.cos(ang) * sp * 0.6, sp * (up or 0.8), math.sin(ang) * sp * 0.6)
		local spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 20
		FxPool.run(life, function(k)
			local t = k * life
			local at = pos + v * t + Vector3.new(0, -30 * t * t, 0)
			p.CFrame = CFrame.new(at) * CFrame.Angles(spin.X * t, spin.Y * t, spin.Z * t)
			p.Size = size * math.max(0.01, 1 - k)
		end, function()
			debrisAlive -= 1
			FxPool.free(p)
		end)
	end
end

---------------------------------------------------------------------------
-- Ink slash: a Beam between two attachments on the Terrain, 5 studs apart, curved,
-- tapered from Width0 0.9 to 0. Transparency 0 to 1 over the slash time.

type Slash = { beam: Beam, a0: Attachment, a1: Attachment }
local slashes: { Slash } = {}
local slashBusy = 0
for _ = 1, Config.PERF.slashes do
	local a0 = Instance.new("Attachment")
	local a1 = Instance.new("Attachment")
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0 = 0.9
	b.Width1 = 0
	b.CurveSize0 = 1.5
	b.CurveSize1 = 0
	b.FaceCamera = true
	b.LightInfluence = 0
	b.Segments = 12
	b.Texture = ""
	table.insert(slashes, { beam = b, a0 = a0, a1 = a1 })
end

function FxPool.slash(center: Vector3, angle: number, color: Color3, duration: number, length: number?, width: number?)
	local s = table.remove(slashes)
	if not s then
		return
	end
	slashBusy += 1
	local half = (length or 5) / 2
	local cam = workspace.CurrentCamera
	local right = cam and cam.CFrame.RightVector or Vector3.xAxis
	local up = cam and cam.CFrame.UpVector or Vector3.yAxis
	local dir = right * math.cos(angle) + up * math.sin(angle)
	-- Parent first, then move: a pooled beam whose attachments moved while unparented keeps
	-- drawing at its last place (seen in Studio, X1).
	s.a0.Parent = workspace.Terrain
	s.a1.Parent = workspace.Terrain
	s.a0.WorldPosition = center - dir * half
	s.a1.WorldPosition = center + dir * half
	s.beam.Color = ColorSequence.new(color)
	s.beam.Width0 = width or 0.9
	s.beam.Parent = workspace.Terrain
	FxPool.run(duration, function(k)
		s.beam.Transparency = NumberSequence.new(k)
	end, function()
		s.beam.Parent = nil
		s.a0.Parent = nil
		s.a1.Parent = nil
		slashBusy -= 1
		table.insert(slashes, s)
	end)
end

---------------------------------------------------------------------------
-- Ground rings: a flat invisible part with a SurfaceGui circle on top. The ring grows from
-- d0 to d1 studs, the stroke is `stroke` of the diameter, transparency t0 to 1, Quad Out.

local PPS = 40
type Ring = { part: Part, frame: Frame, stroke: UIStroke }
local rings: { Ring } = {}
local ringBusy = 0

local function newRing(): Ring
	local p = Instance.new("Part")
	p.Name = "FxRing"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 0.05, 1)
	p.CFrame = HIDE
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = PPS
	g.LightInfluence = 0
	g.AlwaysOnTop = false
	g.Parent = p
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
	s.Parent = f
	p.Parent = folder
	return { part = p, frame = f, stroke = s }
end

-- A ring part and its circle for a caller that animates it (unit rings use their own).
FxPool.newRing = newRing

function FxPool.ring(pos: Vector3, d0: number, d1: number, duration: number, color: Color3, stroke: number?, t0: number?, rise: number?)
	local cap = if FxPool.low() then Config.PERF.rings.low else Config.PERF.rings.full
	if ringBusy >= cap then
		return
	end
	local r = table.remove(rings) or newRing()
	ringBusy += 1
	r.stroke.Color = color
	local strokeFrac = stroke or 0.18
	local tr0 = t0 or 0
	-- Reduce motion: rings fade in place at their final size.
	if FxPool.reduced() then
		d0 = d1
	end
	FxPool.run(duration, function(k)
		local e = 1 - (1 - k) * (1 - k) -- Quad Out
		local d = d0 + (d1 - d0) * e
		r.part.Size = Vector3.new(d, 0.05, d)
		r.part.CFrame = CFrame.new(pos + Vector3.new(0, 0.12 + (rise or 0) * e, 0))
		local th = math.max(1, d * strokeFrac * PPS)
		r.stroke.Thickness = th
		-- A Border stroke is drawn outside the frame; inset it so the canvas edge does not clip it.
		r.frame.Size = UDim2.new(1, -2 * th, 1, -2 * th)
		r.stroke.Transparency = tr0 + (1 - tr0) * k
	end, function()
		r.part.CFrame = HIDE
		ringBusy -= 1
		table.insert(rings, r)
	end)
end

---------------------------------------------------------------------------
-- Colour flash on map or model parts: lerp each part toward `color` by `peak`, hold to
-- half time, ease back. Original colours are remembered once, so a flash that starts
-- during another one still returns to the true colour.

-- Ordinary tables, never weak (see core/Motion): a dropped entry mid tint leaves the part tinted.
-- Both entries go when a part's last tint ends.
local baseColor: { [BasePart]: Color3 } = {}
local tinting: { [BasePart]: number } = {}

function FxPool.tint(parts: { BasePart }, color: Color3, duration: number, peak: number?)
	local amount = peak or 1
	for _, p in parts do
		if not baseColor[p] then
			baseColor[p] = p.Color
		end
		tinting[p] = (tinting[p] or 0) + 1
	end
	FxPool.run(duration, function(k)
		local w = (if k < 0.5 then 1 else 1 - (k - 0.5) * 2) * amount
		for _, p in parts do
			local c0 = baseColor[p]
			if c0 and p.Parent then
				p.Color = c0:Lerp(color, w)
			end
		end
	end, function()
		for _, p in parts do
			tinting[p] = (tinting[p] or 1) - 1
			if tinting[p] <= 0 and baseColor[p] then
				p.Color = baseColor[p]
				tinting[p], baseColor[p] = nil, nil
			end
		end
	end)
end

---------------------------------------------------------------------------
-- Counts for the dev bridge (X4).

function FxPool.stats(): { [string]: number }
	return { debris = debrisAlive, slashes = slashBusy, rings = ringBusy, jobs = #jobs }
end

-- Heartbeat, not RenderStepped: RenderStepped stops while the window is minimized, and then no
-- job ever ends, so pooled parts never come back and every new effect builds more (M3 S13 F5).
RunService.Heartbeat:Connect(function(dt)
	clock += dt * FxPool.timeScale
	local i = 1
	while i <= #jobs do
		local j = jobs[i]
		local k = (clock - j.t0) / j.dur
		if k >= 1 then
			jobs[i] = jobs[#jobs]
			jobs[#jobs] = nil
			local ok, err = pcall(j.fn, 1)
			if not ok then
				warn("[fx] " .. tostring(err))
			end
			if j.done then
				-- Guarded (L4): one failing callback must not skip the other jobs or strand a pooled part.
				local okDone, errDone = pcall(j.done)
				if not okDone then
					warn("[fx] " .. tostring(errDone))
				end
			end
		else
			if k >= 0 then
				local ok, err = pcall(j.fn, k)
				if not ok then
					warn("[fx] " .. tostring(err))
					j.dur = 0
				end
			end
			i += 1
		end
	end
end)

return FxPool
