-- Small life at the edges of the map (world-pass 3.2, 3.3, A1 W32): one flock of birds (ash crows
-- on Ember Pass), falling leaves from canopies, and dragonflies over lilies on the Marsh. All
-- client-built and pooled, never within Config.MOTION.edgeClear of a lane, none in Low detail or
-- with Reduce motion.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Ui = require(script.Parent.Parent.Core.Ui)
local Prefs = require(script.Parent.Parent.Core.Prefs)

local CFG = Config.MOTION
local TAU = math.pi * 2
local C = Color3.fromRGB

local LEAF = {
	crow_pine_pass = { C(150, 206, 60), C(96, 170, 64) },
	bamboo_marsh = { C(120, 176, 72), C(148, 190, 84) },
	ember_pass = { C(214, 84, 48), C(232, 170, 60) },
}
local BIRD = { crow_pine_pass = C(44, 46, 58), bamboo_marsh = C(236, 236, 228), ember_pass = C(30, 28, 32) }
local SOURCES = { canopy = true, pad = true, stalk = true }

local folder = Instance.new("Folder")
folder.Name = "Life"
folder.Parent = workspace

local function block(size: Vector3, colour: Color3, wedge: boolean?): BasePart
	local p: BasePart = if wedge then Instance.new("WedgePart") else Instance.new("Part")
	p.Size = size
	p.Color = colour
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = folder
	return p
end

local HIDE = CFrame.new(0, -500, 0)

local function on(): boolean
	return Prefs.get("lowDetail") ~= true and not Ui.reducedMotion()
end

local function touch(): boolean
	return Ui.input() == "Touch"
end

---------------------------------------------------------------------------
-- The map in play: id, lanes, ground, bounds.

local map = { id = "crow_pine_pass", lanes = {} :: { { Vector3 } }, y = 0, bounds = Config.PLACE.bounds }

local function read()
	local id = workspace:GetAttribute("MapId")
	map.id = if type(id) == "string" and Maps.row(id) then id else Maps.first
	local data = Maps.data(map.id)
	map.lanes = {}
	for _, l in Maps.lanes(data) do
		table.insert(map.lanes, l.points)
	end
	map.bounds = data.bounds or Config.PLACE.bounds
	map.y = workspace:GetAttribute("GroundY") or 0
end
read()
workspace:GetAttributeChangedSignal("MapId"):Connect(read)

local function laneDistance(x: number, z: number): number
	local best = math.huge
	for _, pts in map.lanes do
		for i = 2, #pts do
			local a, b = pts[i - 1], pts[i]
			local dx, dz = b.X - a.X, b.Z - a.Z
			local t = math.clamp(((x - a.X) * dx + (z - a.Z) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
			best = math.min(best, math.sqrt((x - a.X - dx * t) ^ 2 + (z - a.Z - dz * t) ^ 2))
		end
	end
	return best
end

local function wind(): Vector3
	local w = workspace.GlobalWind
	local flat = Vector3.new(w.X, 0, w.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else Vector3.xAxis
end

---------------------------------------------------------------------------
-- Falling leaves: one every 2.5 s from a canopy well away from the road.

type Leaf = { part: BasePart, t0: number, from: CFrame, spin: number }
local leaves: { Leaf } = {}
local leafPool: { BasePart } = {}
local nextLeaf = 0

local function sources(): { Vector3 }
	local out = {}
	for _, m in CollectionService:GetTagged("Ambient") do
		if m:IsA("Model") and SOURCES[m:GetAttribute("Kind") or ""] and m:IsDescendantOf(workspace) then
			local p = m:GetPivot().Position
			if laneDistance(p.X, p.Z) >= CFG.edgeClear then
				table.insert(out, p)
			end
		end
	end
	return out
end

local rng = Random.new()
local function dropLeaf(now: number)
	local max = if touch() then CFG.leaves.touch else CFG.leaves.full
	if #leaves >= max then
		return
	end
	local from = sources()
	if #from == 0 then
		return
	end
	local p = from[rng:NextInteger(1, #from)] + Vector3.new(rng:NextNumber(-1.5, 1.5), rng:NextNumber(-0.5, 1), rng:NextNumber(-1.5, 1.5))
	local colours = LEAF[map.id] or LEAF.crow_pine_pass
	local part = table.remove(leafPool) or block(Vector3.new(0.5, 0.05, 0.3), colours[1], true)
	part.Color = colours[rng:NextInteger(1, #colours)]
	part.Transparency = 0
	table.insert(leaves, { part = part, t0 = now, from = CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, TAU), 0), spin = rng:NextNumber(2, 4) })
end

local function stepLeaves(now: number)
	local drift = wind() * 3
	for i = #leaves, 1, -1 do
		local l = leaves[i]
		local k = (now - l.t0) / 3
		if k >= 1 then
			l.part.CFrame = HIDE
			table.insert(leafPool, l.part)
			table.remove(leaves, i)
		else
			local sway = math.sin(k * TAU * 1.5) * 0.8
			local pos = l.from.Position + drift * k + Vector3.new(sway, -8 * k, 0)
			l.part.CFrame = CFrame.new(pos) * l.from.Rotation * CFrame.Angles(math.sin(k * TAU * l.spin) * 0.9, k * l.spin * 2, math.cos(k * TAU) * 0.5)
			l.part.Transparency = math.clamp((k - 5 / 6) * 6, 0, 1) -- fades in the last 0.5 s
		end
	end
end

local function clearLeaves()
	for _, l in leaves do
		l.part.CFrame = HIDE
		table.insert(leafPool, l.part)
	end
	table.clear(leaves)
end

---------------------------------------------------------------------------
-- The flock: 3 birds on a slow oval 40 studs up, outside the cliff ring. Wings flap 35 degrees.

type Bird = { body: BasePart, wings: { BasePart }, offset: Vector3, phase: number }
local birds: { Bird } = {}

local function makeBirds()
	local colour = BIRD[map.id] or BIRD.crow_pine_pass
	for i = 1, 3 do
		local body = block(Vector3.new(0.6, 0.45, 1.5), colour)
		local wings = {}
		for _, side in { -1, 1 } do
			local w = block(Vector3.new(0.12, 1.6, 0.8), colour, true)
			w:SetAttribute("Side", side)
			table.insert(wings, w)
		end
		birds[i] = { body = body, wings = wings, offset = Vector3.new((i - 2) * 2.6, (i % 2) * 1.2, -math.abs(i - 2) * 2.4), phase = i * 1.3 }
	end
end

local function hideBirds()
	for _, b in birds do
		b.body.CFrame = HIDE
		for _, w in b.wings do
			w.CFrame = HIDE
		end
	end
end

local function stepBirds(now: number)
	if #birds == 0 then
		makeBirds()
	end
	local b = map.bounds
	local cx, cz = (b.minX + b.maxX) / 2, (b.minZ + b.maxZ) / 2
	-- The cliff ring stands 8 to 28 studs outside the bounds; the oval clears it.
	local rx, rz = (b.maxX - b.minX) / 2 + 34, (b.maxZ - b.minZ) / 2 + 34
	local a = now / 24 * TAU
	local centre = Vector3.new(cx + math.cos(a) * rx, map.y + 40, cz + math.sin(a) * rz)
	local ahead = Vector3.new(-math.sin(a) * rx, 0, math.cos(a) * rz).Unit
	local frame = CFrame.lookAt(centre, centre + ahead)
	for _, bird in birds do
		local at = frame * CFrame.new(bird.offset + Vector3.new(0, math.sin(now * 0.7 + bird.phase) * 0.6, 0))
		bird.body.CFrame = at
		local flap = math.rad(35) * math.sin(now * TAU * 3 + bird.phase)
		for _, w in bird.wings do
			local side = w:GetAttribute("Side") :: number
			-- A wedge lying flat out to the side, hinged on the body.
			w.CFrame = at * CFrame.new(side * 0.3, 0.1, 0) * CFrame.Angles(0, 0, side * flap) * CFrame.new(side * 0.8, 0, 0) * CFrame.Angles(0, 0, math.rad(90) * -side)
		end
	end
end

---------------------------------------------------------------------------
-- Dragonflies (Bamboo Marsh): over lilies 14 studs or more from the walkway, a dart every 2 s.

type Fly = { body: BasePart, wings: BasePart, home: Vector3, from: Vector3, to: Vector3, t0: number }
local flies: { Fly } = {}
local nextLook = 0

local function lilies(): { Vector3 }
	local out = {}
	for _, p in CollectionService:GetTagged("Ambient") do
		if p:GetAttribute("Kind") == "lily" and p:IsDescendantOf(workspace) then
			local at = (p :: any):GetPivot().Position
			if laneDistance(at.X, at.Z) >= CFG.edgeClear then
				table.insert(out, at)
			end
		end
	end
	return out
end

local function stepFlies(now: number)
	local max = if touch() then CFG.dragonflies.touch else CFG.dragonflies.full
	if #flies == 0 and now >= nextLook then
		-- Scanning every Ambient tag is not free: with no lilies, look again in 2 s.
		nextLook = now + 2
		local homes = lilies()
		for i = 1, math.min(max, #homes) do
			local home = homes[i] + Vector3.new(0, 1.2, 0)
			table.insert(flies, {
				body = block(Vector3.new(0.12, 0.12, 0.9), C(52, 160, 190)),
				wings = block(Vector3.new(1.1, 0.04, 0.3), C(220, 240, 245)),
				home = home, from = home, to = home, t0 = now - i * 0.5,
			})
		end
	end
	for _, f in flies do
		local k = (now - f.t0) / 2
		if k >= 1 then
			f.from = f.to
			local a = rng:NextNumber(0, TAU)
			f.to = f.home + Vector3.new(math.cos(a) * 2, rng:NextNumber(-0.3, 0.6), math.sin(a) * 2)
			f.t0, k = now, 0
		end
		local e = math.min(k * 4, 1) -- a dart, then a hover
		e = 1 - (1 - e) ^ 3
		local p = f.from:Lerp(f.to, e) + Vector3.new(0, math.sin(now * 9) * 0.05, 0)
		local dir = f.to - f.from
		local at = if dir.Magnitude > 0.05 then CFrame.lookAt(p, p + Vector3.new(dir.X, 0, dir.Z)) else CFrame.new(p) * f.body.CFrame.Rotation
		f.body.CFrame = at
		f.wings.CFrame = at * CFrame.new(0, 0.06, -0.15) * CFrame.Angles(0, 0, math.sin(now * 60) * 0.3)
	end
end

local function clearFlies()
	for _, f in flies do
		f.body:Destroy()
		f.wings:Destroy()
	end
	table.clear(flies)
end

---------------------------------------------------------------------------

local acc = 0
local was = false
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 1 / 30 then
		return
	end
	acc = 0
	local now = os.clock()
	local live = on() and workspace:FindFirstChild("Match") ~= nil
	if not live then
		if was then
			clearLeaves()
			hideBirds()
			clearFlies()
		end
		was = false
		return
	end
	was = true
	if now >= nextLeaf then
		nextLeaf = now + 2.5
		dropLeaf(now)
	end
	stepLeaves(now)
	stepBirds(now)
	if map.id == "bamboo_marsh" then
		stepFlies(now)
	elseif #flies > 0 then
		clearFlies()
	end
end)

workspace:GetAttributeChangedSignal("MapId"):Connect(function()
	clearLeaves()
	clearFlies()
	for _, b in birds do
		b.body:Destroy()
		for _, w in b.wings do
			w:Destroy()
		end
	end
	table.clear(birds)
end)
