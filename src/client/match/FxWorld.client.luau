-- World set pieces (m3-spec S9, art-direction 4.3): portal idle and oni spawn, boss preview
-- and arrival, shrine hit and its lanterns. Every rift of the map, each on its lane. The chevron
-- pulse moved to the Ambient runner (core/Ambient.client). Gate effects live in Gates.client,
-- the boss death with the other deaths in Fx.client. All client side, no remotes added.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

-- One rift per lane (Ember Pass has two). `lane` is read from the part, else from the nearest
-- lane start once the map id has arrived.
type Rift = {
	part: BasePart,
	color: Color3,
	light: PointLight?,
	lightBase: number,
	shards: { { part: BasePart, cf: CFrame } },
	idle: ParticleEmitter?,
	lane: string?,
}

-- Current map pieces, found again whenever the map is rebuilt.
type Map = {
	rifts: { Rift },
	hut: BasePart?,
	lanterns: { { glow: BasePart, light: PointLight?, color: Color3, transparency: number } },
}
local map: Map = {
	rifts = {},
	lanterns = {},
}

local function laneOf(r: Rift): string?
	if r.lane then
		return r.lane
	end
	local id = workspace:GetAttribute("MapId")
	if not Maps.row(id) then
		return nil
	end
	local best, bestD = nil, math.huge
	for _, lane in Maps.data(id).lanes do
		local at = Road.pose(lane, 0)
		local d = Vector3.new(at.X - r.part.Position.X, 0, at.Z - r.part.Position.Z).Magnitude
		if d < bestD then
			best, bestD = lane.id, d
		end
	end
	r.lane = best
	return best
end

-- The rifts of a lane; nil means the map's first lane (where the server sends a boss with none).
-- With no match, every rift: better a warning on both than on neither.
local function riftsFor(lane: string?): { Rift }
	if not lane then
		local id = workspace:GetAttribute("MapId")
		local lanes = if Maps.row(id) then Maps.data(id).lanes else nil
		lane = lanes and lanes[1] and lanes[1].id
	end
	local out = {}
	for _, r in map.rifts do
		if lane and laneOf(r) == lane then
			table.insert(out, r)
		end
	end
	return if #out > 0 then out else map.rifts
end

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

local lastPuff: { [BasePart]: number } = {}
local function spawnFx(lane: string?)
	for _, r in riftsFor(lane) do
		local rift, light = r.part, r.light
		if light then
			run(0.4, function(k)
				local w = if k < 0.5 then k * 2 else (1 - k) * 2
				light.Brightness = r.lightBase + (3 - r.lightBase) * w
			end)
		end
		local now = FxPool.now()
		if now - (lastPuff[rift] or -1) > 0.15 then
			lastPuff[rift] = now
			emit("smoke", rift.CFrame, 4, {
				Color = cs(Color3.fromRGB(150, 90, 220), Color3.fromRGB(60, 30, 90)),
				Size = ns(1.5, 3, 0),
			})
		end
	end
end

---------------------------------------------------------------------------
-- Boss preview: 10 s before the boss, the shards rise 1 stud and the rift pulses in the
-- boss element colour every 1.0 s. Ends when the boss arrives.

local preview = { token = 0, rifts = {} :: { Rift } }

local function shardsTo(rifts: { Rift }, lift: number, time: number)
	for _, r in rifts do
		for _, s in r.shards do
			local from = s.part.CFrame
			local to = s.cf + Vector3.new(0, lift, 0)
			run(time, function(k)
				local e = 1 - (1 - k) * (1 - k)
				s.part.CFrame = from:Lerp(to, e)
			end)
		end
	end
end

local function endPreview()
	preview.token += 1
	shardsTo(preview.rifts, 0, 0.4)
	for _, r in preview.rifts do
		r.part.Color = r.color
	end
	preview.rifts = {}
end

local function bossPreview(element: string, seconds: number?, lane: string?)
	endPreview()
	local my = preview.token
	local rifts = riftsFor(lane)
	preview.rifts = rifts
	shardsTo(rifts, 1, 0.5)
	local color = E(element)
	local dur = math.max(1, seconds or 10)
	run(dur, function(k)
		if preview.token ~= my then
			return
		end
		local t = k * dur
		local w = 0.5 - 0.5 * math.cos(t * 2 * math.pi) -- one pulse per second
		for _, r in rifts do
			if r.part.Parent then
				r.part.Color = r.color:Lerp(color, w)
			end
		end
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
	local lane = model and model:GetAttribute("Lane")
	for _, r in riftsFor(if type(lane) == "string" then lane else nil) do
		local rift, light = r.part, r.light
		local c0 = r.color
		run(0.12, function(k)
			rift.Color = WHITE:Lerp(c0, k)
			if light then
				light.Brightness = if k < 1 then 6 else r.lightBase
			end
		end, function()
			rift.Color = c0
			if light then
				light.Brightness = r.lightBase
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
-- Finding the pieces

-- Map.build keeps the Match folder and builds a new Art folder in it on every map change, so
-- each new Art is bound again; an older bind still waiting gives way.
local bindToken = 0

local function addRift(art: Instance, rift: Instance)
	if not rift:IsA("BasePart") or not rift:GetAttribute("Portal") then
		return
	end
	for _, r in map.rifts do
		if r.part == rift then
			return
		end
	end
	local light = rift:FindFirstChild("PortalLight") :: PointLight?
	local lane = rift:GetAttribute("Lane")
	local r: Rift = {
		part = rift,
		color = rift.Color,
		light = light,
		lightBase = if light then light.Brightness else 1.2,
		shards = {},
		lane = if type(lane) == "string" then lane else nil,
	}
	local home = rift.Parent
	if home and home ~= art then
		for _, s in home:GetChildren() do
			if s.Name == "Shard" and s:IsA("BasePart") then
				table.insert(r.shards, { part = s, cf = s.CFrame })
			end
		end
	end
	r.idle = makeIdle(rift)
	table.insert(map.rifts, r)
end

local function bind(match: Instance, art: Instance)
	bindToken += 1
	local my = bindToken
	endPreview()
	map.rifts = {}
	table.clear(lastPuff)
	-- A rift is a part marked Portal: Art/Portal/Rift, Art/PortalEast/Rift, a graybox Portal.
	-- Ones that replicate later (or a light or shard after its rift) are picked up as they come.
	art.DescendantAdded:Connect(function(d)
		if my ~= bindToken then
			return
		end
		if d:IsA("BasePart") and d:GetAttribute("Portal") then
			addRift(art, d)
		elseif d.Name == "PortalLight" and d:IsA("PointLight") then
			for _, r in map.rifts do
				if r.part == d.Parent and not r.light then
					r.light, r.lightBase = d, d.Brightness
				end
			end
		elseif d.Name == "Shard" and d:IsA("BasePart") then
			for _, r in map.rifts do
				if r.part.Parent == d.Parent then
					table.insert(r.shards, { part = d, cf = d.CFrame })
				end
			end
		end
	end)
	for _, d in art:GetDescendants() do
		addRift(art, d)
	end
	if my ~= bindToken then
		return
	end

	local hut = match:WaitForChild("Shrine", 10) :: BasePart?
	local yard = art:WaitForChild("Shrine", 10)
	if my ~= bindToken then
		return
	end
	map.hut = hut
	map.lanterns = {}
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
end

local function watch(match: Instance)
	match.ChildAdded:Connect(function(c)
		if c.Name == "Art" then
			task.spawn(bind, match, c)
		end
	end)
	-- No wait here: an Art added later comes through ChildAdded, and binding it twice would give
	-- every rift two idle emitters.
	local art = match:FindFirstChild("Art")
	if art then
		bind(match, art)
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
		local lane = m:GetAttribute("Lane")
		spawnFx(if type(lane) == "string" then lane else nil)
	end
end)

Prefs.onChange(function(key)
	if key == "lowDetail" then
		for _, r in map.rifts do
			if r.idle then
				r.idle.Rate = idleRate()
			end
		end
	end
end)

remotes:WaitForChild("BossWarn").OnClientEvent:Connect(function(_bossId: string, element: string, spawnsAt: number?, lane: string?)
	local left = 10
	if typeof(spawnsAt) == "number" then
		left = math.clamp(spawnsAt - workspace:GetServerTimeNow(), 1, 12)
	end
	bossPreview(element, left, if type(lane) == "string" then lane else nil)
end)
remotes:WaitForChild("BaseHit").OnClientEvent:Connect(shrineHit)

local match = workspace:FindFirstChild("Match")
if match then
	task.spawn(watch, match)
end
workspace.ChildAdded:Connect(function(c)
	if c.Name == "Match" then
		task.spawn(watch, c)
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
