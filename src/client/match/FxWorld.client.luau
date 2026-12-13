-- World set pieces (m3-spec S9, art-direction 4.3): portal idle and oni spawn, boss preview
-- and arrival, shrine hit and its lanterns, chevron pulse. Gate effects live in Gates.client,
-- the boss death with the other deaths in Fx.client. All client side, no remotes added.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FxPool = require(script.Parent.FxPool)
local Prefs = require(script.Parent.Parent.Core.Prefs)
local Ui = require(script.Parent.Parent.Core.Ui)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Road = require(ReplicatedStorage.Shared.Road)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local _player = Players.LocalPlayer

local run, after, emit = FxPool.run, FxPool.after, FxPool.emit
local ns, cs = FxPool.ns, FxPool.cs
local WHITE = Color3.new(1, 1, 1)
local INK = FxPool.INK
local PURPLE = Color3.fromRGB(70, 50, 90)
local VERMILION_WHITE = Color3.fromRGB(255, 214, 200)

local function E(element: string?): Color3
	local t = element and Ui.T.element[element]
	return if t then t.bright else WHITE
end

local function groundY(): number
	return workspace:GetAttribute("GroundY") or 0
end

-- Current map pieces, found again whenever the match is rebuilt.
type Map = {
	rift: BasePart?,
	riftColor: Color3,
	light: PointLight?,
	lightBase: number,
	shards: { { part: BasePart, cf: CFrame } },
	idle: ParticleEmitter?,
	hut: BasePart?,
	lanterns: { { glow: BasePart, light: PointLight?, color: Color3, transparency: number } },
	chevrons: { any }, -- { parts, cf, step, d, lane, road?, rel? }
}
local map: Map = {
	riftColor = WHITE,
	lightBase = 1.2,
	shards = {},
	lanterns = {},
	chevrons = {},
}

---------------------------------------------------------------------------
-- Portal idle: a slow swirl on the rift disc. Rate 8, Low detail 4.

local function idleRate(): number
	return if FxPool.low() then 4 else 8
end

local function makeIdle(rift: BasePart): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = "PortalIdle"
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Rate = idleRate()
	e.Lifetime = NumberRange.new(1.2, 1.8)
	e.Speed = NumberRange.new(0.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = ns(2, 3.5, 0)
	e.Color = cs(Color3.fromRGB(190, 120, 255), Color3.fromRGB(80, 30, 140))
	e.RotSpeed = NumberRange.new(120)
	e.Rotation = NumberRange.new(0, 360)
	e.LightEmission = 0.7
	e.Transparency = ns(0.4, 1)
	e.ZOffset = 0.5
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume -- the default box over the 0.2 x 8 x 8 disc
	e.Parent = rift
	return e
end

---------------------------------------------------------------------------
-- Oni spawn: the rift light goes 1.2 to 3 to 1.2 over 400 ms and a short purple puff.

local lastPuff = -1
local function spawnFx()
	local rift, light = map.rift, map.light
	if not rift then
		return
	end
	if light then
		run(0.4, function(k)
			local w = if k < 0.5 then k * 2 else (1 - k) * 2
			light.Brightness = map.lightBase + (3 - map.lightBase) * w
		end)
	end
	local now = FxPool.now()
	if now - lastPuff > 0.15 then
		lastPuff = now
		emit("smoke", rift.CFrame, 4, {
			Color = cs(Color3.fromRGB(150, 90, 220), Color3.fromRGB(60, 30, 90)),
			Size = ns(1.5, 3, 0),
		})
	end
end

---------------------------------------------------------------------------
-- Boss preview: 10 s before the boss, the shards rise 1 stud and the rift pulses in the
-- boss element colour every 1.0 s. Ends when the boss arrives.

local preview = { token = 0, active = false }

local function shardsTo(lift: number, time: number)
	for _, s in map.shards do
		local from = s.part.CFrame
		local to = s.cf + Vector3.new(0, lift, 0)
		run(time, function(k)
			local e = 1 - (1 - k) * (1 - k)
			s.part.CFrame = from:Lerp(to, e)
		end)
	end
end

local function endPreview()
	preview.token += 1
	if preview.active then
		preview.active = false
		shardsTo(0, 0.4)
	end
	if map.rift then
		map.rift.Color = map.riftColor
	end
end

local function bossPreview(element: string, seconds: number?)
	preview.token += 1
	local my = preview.token
	preview.active = true
	shardsTo(1, 0.5)
	local color = E(element)
	local dur = math.max(1, seconds or 10)
	run(dur, function(k)
		if preview.token ~= my or not map.rift then
			return
		end
		local t = k * dur
		local w = 0.5 - 0.5 * math.cos(t * 2 * math.pi) -- one pulse per second
		map.rift.Color = map.riftColor:Lerp(color, w)
	end, function()
		if preview.token == my then
			endPreview()
		end
	end)
end

---------------------------------------------------------------------------
-- Boss arrival: rift flares white (light 6 for 120 ms), black ink ring 2 to 30 studs from
-- 80 ms, smoke wall from 150 ms, ember aura on the boss. FOV dip 70 to 66 to 70 unless
-- Reduce motion is on.

local function aura(model: Model, element: string?)
	if FxPool.low() then
		return
	end
	local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("HumanoidRootPart")
	if not torso then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "BossAura"
	e.Rate = 10
	e.Lifetime = NumberRange.new(0.8)
	e.Speed = NumberRange.new(2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = ns(0.5, 0)
	e.Color = cs(E(element))
	e.LightEmission = 1
	e.Parent = torso
	-- Gone with the boss; off when it starts dying.
	model:GetAttributeChangedSignal("Dying"):Connect(function()
		e.Enabled = false
	end)
end

local function fovDip()
	if FxPool.reduced() then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local base = cam.FieldOfView
	run(0.6, function(k)
		local w = math.sin(k * math.pi)
		cam.FieldOfView = base - 4 * w
	end, function()
		cam.FieldOfView = base
	end)
end

local function bossArrival(model: Model?)
	endPreview()
	local rift, light = map.rift, map.light
	if rift then
		local c0 = map.riftColor
		run(0.12, function(k)
			rift.Color = WHITE:Lerp(c0, k)
			if light then
				light.Brightness = if k < 1 then 6 else map.lightBase
			end
		end, function()
			rift.Color = c0
			if light then
				light.Brightness = map.lightBase
			end
		end)
		local g = Vector3.new(rift.Position.X, groundY(), rift.Position.Z)
		after(0.08, function()
			FxPool.ring(g, 2, 30, 0.6, INK, 0.05, 0)
		end)
		after(0.15, function()
			-- A flat ring pushed outward reads as a wall; lighter than the death puff so it
			-- shows against the dark scorch disc.
			emit("smoke", CFrame.new(g + Vector3.new(0, 1.5, 0)), 30, {
				Color = cs(Color3.fromRGB(200, 175, 225), Color3.fromRGB(110, 80, 140)),
				Transparency = ns(0, 1),
				LightEmission = 0.25,
				Size = ns(3, 7, 0),
				Lifetime = NumberRange.new(0.8, 1.2),
				Speed = NumberRange.new(10, 16),
				SpreadAngle = Vector2.new(180, 0),
				Drag = 2.5,
			})
		end)
	end
	fovDip()
	if model then
		aura(model, model:GetAttribute("Element"))
	end
end

---------------------------------------------------------------------------
-- Shrine hit: the hut's paper panels flash vermilion-white 80 ms. One lantern goes dark
-- per 25% of shrine HP lost.

local function shrineHit()
	local hut = map.hut
	if hut then
		FxPool.tint({ hut }, VERMILION_WHITE:Lerp(Color3.fromRGB(226, 60, 40), 0.35), 0.08)
	end
end

local function updateLanterns()
	local hp, max = workspace:GetAttribute("BaseHP"), workspace:GetAttribute("BaseMax")
	local lost = 0
	if typeof(hp) == "number" and typeof(max) == "number" and max > 0 then
		lost = 1 - math.clamp(hp / max, 0, 1)
	end
	local dark = math.floor(lost / 0.25 + 1e-6)
	for i, l in map.lanterns do
		local off = i <= dark
		l.glow.Transparency = if off then 0.85 else l.transparency
		l.glow.Color = if off then Color3.fromRGB(60, 50, 40) else l.color
		if l.light then
			l.light.Enabled = not off
		end
	end
end
workspace:GetAttributeChangedSignal("BaseHP"):Connect(updateLanterns)
workspace:GetAttributeChangedSignal("BaseMax"):Connect(updateLanterns)

---------------------------------------------------------------------------
-- Chevrons: transparency 0.15 to 0.5 over 1.2 s, each step a little after the last, and a
-- 1 stud slide along the road toward the gate, round its bends. The slide is off in Low detail
-- and with Reduce motion. Updated at 30 Hz.

local PERIOD = 1.2

-- The road's frame at distance d, at the chevron's height.
local function roadFrame(lane: any, d: number, y: number): CFrame
	local pos, dir = Road.pose(lane, d)
	local foot = Vector3.new(pos.X, y, pos.Z)
	return CFrame.lookAt(foot, foot + dir)
end

-- The lane a chevron group was built on, with each part's place in that frame. nil until the map
-- id that matches the parts has arrived: the group holds still until then.
local function onRoad(c: any): any
	local id = workspace:GetAttribute("MapId")
	if c.road or not (c.d and Maps.row(id)) then
		return c.road
	end
	for _, lane in Maps.data(id).lanes do
		if lane.id == c.lane then
			local frame = roadFrame(lane, c.d, c.cf[1].Position.Y)
			-- the parts of a V sit 1.1 studs behind its point
			if (frame.Position - c.cf[1].Position).Magnitude < 2 then
				c.rel = {}
				for i, cf in c.cf do
					c.rel[i] = frame:ToObjectSpace(cf)
				end
				c.road = lane
			end
		end
	end
	return c.road
end

local acc = 0
RunService.RenderStepped:Connect(function(dt)
	acc += dt
	if acc < 1 / 30 then
		return
	end
	acc = 0
	if #map.chevrons == 0 then
		return
	end
	local slide = not FxPool.low() and not FxPool.reduced()
	local t = os.clock()
	for _, c in map.chevrons do
		local ph = ((t / PERIOD) - c.step * 0.18) % 1
		local tr = 0.15 + 0.35 * (0.5 - 0.5 * math.cos(ph * 2 * math.pi))
		local road = slide and onRoad(c)
		local frame = if road then roadFrame(road, c.d + ph, c.cf[1].Position.Y) else nil
		for i, p in c.parts do
			p.Transparency = tr
			p.CFrame = if frame then frame * c.rel[i] else c.cf[i]
		end
	end
end)

---------------------------------------------------------------------------
-- Finding the pieces

local function bind(match: Instance)
	local art = match:WaitForChild("Art", 20)
	if not art then
		return
	end
	local portal = art:WaitForChild("Portal", 10)
	local rift = portal and portal:WaitForChild("Rift", 10) :: BasePart?
	map.rift = rift
	map.riftColor = if rift then rift.Color else WHITE
	map.light = rift and rift:FindFirstChild("PortalLight") :: PointLight?
	map.lightBase = if map.light then map.light.Brightness else 1.2
	map.shards = {}
	if portal then
		for _, s in portal:GetChildren() do
			if s.Name == "Shard" and s:IsA("BasePart") then
				table.insert(map.shards, { part = s, cf = s.CFrame })
			end
		end
	end
	if rift then
		map.idle = makeIdle(rift)
	end

	map.hut = match:WaitForChild("Shrine", 10) :: BasePart?
	map.lanterns = {}
	local yard = art:WaitForChild("Shrine", 10)
	if yard then
		for _, g in yard:GetChildren() do
			if g.Name == "LanternGlow" and g:IsA("BasePart") then
				local box: BasePart? = nil
				for _, b in yard:GetChildren() do
					if b.Name == "LanternBox" and b:IsA("BasePart") and (b.Position - g.Position).Magnitude < 0.5 then
						box = b
					end
				end
				table.insert(map.lanterns, {
					glow = g,
					light = box and box:FindFirstChildOfClass("PointLight"),
					color = g.Color,
					transparency = g.Transparency,
				})
			end
		end
		table.sort(map.lanterns, function(a, b)
			return a.glow.Position.X < b.glow.Position.X
		end)
	end
	updateLanterns()

	map.chevrons = {}
	local chev = art:WaitForChild("Chevrons", 10)
	if chev then
		local groups: { [string]: { BasePart } } = {}
		for _, c in chev:GetChildren() do
			if c:IsA("BasePart") then
				local key = `{c:GetAttribute("Set")}:{c:GetAttribute("Step")}`
				groups[key] = groups[key] or {}
				table.insert(groups[key], c)
			end
		end
		for _, parts in groups do
			local cfs = {}
			for i, p in parts do
				cfs[i] = p.CFrame
			end
			table.insert(map.chevrons, {
				parts = parts,
				cf = cfs,
				step = parts[1]:GetAttribute("Step") or 0,
				d = parts[1]:GetAttribute("D"),
				lane = parts[1]:GetAttribute("Lane"),
			})
		end
	end
end

-- Spawns, by tag: oni sit under one Model per element (world-pass 3.7.1).
CollectionService:GetInstanceAddedSignal("Oni"):Connect(function(m: Instance)
	if not m:IsA("Model") then
		return
	end
	if m:GetAttribute("Boss") then
		bossArrival(m)
	else
		spawnFx()
	end
end)

Prefs.onChange(function(key)
	if key == "lowDetail" and map.idle then
		map.idle.Rate = idleRate()
	end
end)

remotes:WaitForChild("BossWarn").OnClientEvent:Connect(function(_bossId: string, element: string, spawnsAt: number?)
	local left = 10
	if typeof(spawnsAt) == "number" then
		left = math.clamp(spawnsAt - workspace:GetServerTimeNow(), 1, 12)
	end
	bossPreview(element, left)
end)
remotes:WaitForChild("BaseHit").OnClientEvent:Connect(shrineHit)

local match = workspace:FindFirstChild("Match")
if match then
	task.spawn(bind, match)
end
workspace.ChildAdded:Connect(function(c)
	if c.Name == "Match" then
		task.spawn(bind, c)
	end
end)

-- Dev bridge (X1, X2).
FxPool.effects.spawn = spawnFx
FxPool.effects.bossPreview = bossPreview
FxPool.effects.bossArrival = function()
	local boss: Model? = nil
	for _, m in CollectionService:GetTagged("Oni") do
		if m:GetAttribute("Boss") then
			boss = m
		end
	end
	bossArrival(boss)
end
FxPool.effects.shrineHit = shrineHit
