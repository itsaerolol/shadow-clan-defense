-- The one runner for world motion (world-pass 3.1), in the match and the lobby (3.8). The server builds anchored parts and tags them
-- "Ambient" with a Kind (shared/Motion says what may be set); cloth tails on characters are tagged
-- "Sway" by Rig. This moves the client's copy only, so the rules never see it.
--
-- One Heartbeat. A part budget (Config.MOTION.maxParts): the runner sorts what is in range by tier
-- then distance and moves what fits, the rest ease back to their base pose. Low detail and Reduce
-- motion stop everything that moves; only the quiet fades (colour, light) stay.
--
-- Attributes on this script for DevClient `motion`: Groups, Parts, MeanMs, P95Ms, Writes, Fades.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Motion = require(ReplicatedStorage.Shared.Motion)
local Ui = require(script.Parent.Ui)
local Prefs = require(script.Parent.Prefs)

local CFG = Config.MOTION
local TAU = math.pi * 2
local TAIL_FAR = Config.PERF.swayDistance -- studs: beyond this nobody sees a tail move

type Group = {
	inst: Instance,
	row: Motion.Row,
	anc: Instance?, -- the nearest tagged ancestor: this group rides it
	depth: number,
	pivot: CFrame,
	parts: { BasePart },
	base: { CFrame },
	wrote: { Vector3 }, -- rows with `adopt`: where we last put each part
	boost: number, -- attribute Boost: a moment of wider swing (a level 5 gate's banners)
	busy: boolean, -- attribute Busy: another script is moving it, leave it alone
	amp: number,
	period: number,
	phase: number,
	total: CFrame,
}

type Tail = { part: BasePart, weld: Weld, base: CFrame, deg: number, half: number, phase: number }

-- What the budget chooses between: one root instance with everything riding it, the parts that
-- share a Unit name, or one cloth tail.
type Unit = {
	key: any,
	groups: { Group },
	tail: Tail?,
	n: number,
	tier: number,
	pos: Vector3,
	w: number, -- 0 at rest, 1 moving
	chosen: boolean,
	dist: number,
}

local units: { [any]: Unit } = {}
local groupOf: { [Instance]: Group } = {}
local unitOf: { [Instance]: Unit } = {}
local named: { [Instance]: { [string]: any } } = {} -- parent -> Unit name -> key
local warned: { [string]: boolean } = {}

-- Fades run on their own, slower, outside the budget.
type Fade = { inst: Instance, row: Motion.Row, pivot: Vector3, phase: number, parts: { BasePart }, base: { any }, wrote: { any } }
local fades: { [Instance]: Fade } = {}

local windDir = Vector3.xAxis
local windAxis = Vector3.yAxis:Cross(windDir)

local function readWind()
	local w = workspace.GlobalWind
	local flat = Vector3.new(w.X, 0, w.Z)
	windDir = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.xAxis
	windAxis = Vector3.yAxis:Cross(windDir)
end
readWind()
workspace:GetPropertyChangedSignal("GlobalWind"):Connect(readWind)

local function lively(): boolean
	return Prefs.get("lowDetail") ~= true and not Ui.reducedMotion()
end

---------------------------------------------------------------------------
-- Registering

local function tagged(i: Instance): boolean
	return CollectionService:HasTag(i, "Ambient")
end

-- The instance's own parts and those under it, less what a tagged child moves itself.
local function collect(inst: Instance, out: { BasePart })
	if inst:IsA("BasePart") then
		table.insert(out, inst)
	end
	for _, c in inst:GetChildren() do
		if not tagged(c) then
			collect(c, out)
		end
	end
end

local function pivotOf(inst: Instance): CFrame
	local p = inst:GetAttribute("Pivot")
	if typeof(p) == "CFrame" then
		return p
	end
	return (inst :: any):GetPivot()
end

-- A water glint that is not moving: hidden in Low detail, held faint under Reduce motion.
local function restGlint(g: Group)
	if g.row.mode == "glint" then
		local a = if Prefs.get("lowDetail") then 1 else g.row.hold or 0.8
		for _, p in g.parts do
			p.Transparency = a
		end
	end
end

local function refit(u: Unit)
	table.sort(u.groups, function(a, b)
		return a.depth < b.depth
	end)
	local n, tier = 0, math.huge
	for _, g in u.groups do
		n += #g.parts
		tier = math.min(tier, g.row.tier or 3)
	end
	u.n, u.tier = n, tier
	u.pos = u.groups[1].pivot.Position
end

local function addFade(inst: Instance, row: Motion.Row)
	local parts = {}
	collect(inst, parts)
	if #parts == 0 then
		return
	end
	local pivot = pivotOf(inst).Position
	fades[inst] = { inst = inst, row = row, pivot = pivot, phase = tonumber(inst:GetAttribute("Phase")) or Motion.phase(pivot), parts = parts, base = {}, wrote = {} }
end

local function add(inst: Instance)
	if groupOf[inst] or fades[inst] or not inst:IsDescendantOf(workspace) or not (inst:IsA("BasePart") or inst:IsA("Model")) then
		return
	end
	local also = inst:GetAttribute("Fade")
	if type(also) == "string" and Motion.kinds[also] then
		addFade(inst, Motion.kinds[also])
	end
	local kind = inst:GetAttribute("Kind")
	local row = if type(kind) == "string" then Motion.kinds[kind] else nil
	if not row or row.mode == "tail" then
		local name = tostring(kind)
		if not warned[name] then
			warned[name] = true
			warn(`[Ambient] no motion row for kind {name}`)
		end
		return
	end
	if row.fade then
		addFade(inst, row)
		return
	end
	local root, anc, depth = inst, nil :: Instance?, 0
	local a = inst.Parent
	while a and a ~= workspace do
		if tagged(a) then
			anc = anc or a
			root = a
			depth += 1
		end
		a = a.Parent
	end
	local parts = {}
	collect(inst, parts)
	if #parts == 0 then
		return
	end
	-- If the group this one rides registered first, it took these parts too: give them back.
	local holder = anc and groupOf[anc]
	if holder then
		local mine = {}
		for _, p in parts do
			mine[p] = true
		end
		for i = #holder.parts, 1, -1 do
			if mine[holder.parts[i]] then
				table.remove(holder.parts, i)
				table.remove(holder.base, i)
			end
		end
		-- `wrote` follows the same index; clear it so adopt rows re-read next tick.
		table.clear(holder.wrote)
		refit(unitOf[anc :: Instance])
	end
	local pivot = pivotOf(inst)
	local base = table.create(#parts)
	-- A late child of a moving group reads a displaced pose: undo the holder's motion.
	local undo = if holder then holder.total:Inverse() else CFrame.identity
	for i, p in parts do
		base[i] = undo * p.CFrame
	end
	local g: Group = {
		inst = inst,
		row = row,
		anc = anc,
		depth = depth,
		pivot = pivot,
		parts = parts,
		base = base,
		wrote = {},
		boost = tonumber(inst:GetAttribute("Boost")) or 1,
		busy = inst:GetAttribute("Busy") == true,
		amp = tonumber(inst:GetAttribute("Amp")) or row.amp or 0,
		period = tonumber(inst:GetAttribute("Period")) or row.period or 3,
		phase = (tonumber(inst:GetAttribute("Phase")) or Motion.phase(pivot.Position)) + (tonumber(inst:GetAttribute("Lag")) or 0),
		total = CFrame.identity,
	}
	local key: any = root
	local unitName = root:GetAttribute("Unit")
	if type(unitName) == "string" and root.Parent then
		local names = named[root.Parent]
		if not names then
			names = {}
			named[root.Parent] = names
		end
		names[unitName] = names[unitName] or {}
		key = names[unitName]
	end
	local u = units[key]
	if not u then
		u = { key = key, groups = {}, n = 0, tier = 5, pos = pivot.Position, w = 0, chosen = false, dist = 0 }
		units[key] = u
	end
	inst:GetAttributeChangedSignal("Boost"):Connect(function()
		g.boost = tonumber(inst:GetAttribute("Boost")) or 1
	end)
	inst:GetAttributeChangedSignal("Busy"):Connect(function()
		g.busy = inst:GetAttribute("Busy") == true
	end)
	table.insert(u.groups, g)
	groupOf[inst] = g
	unitOf[inst] = u
	refit(u)
	if not lively() then
		restGlint(g)
	end
end

local function remove(inst: Instance)
	fades[inst] = nil
	local g, u = groupOf[inst], unitOf[inst]
	if not g or not u then
		return
	end
	groupOf[inst], unitOf[inst] = nil, nil
	-- Still in the world (only the tag went): put it back.
	if inst:IsDescendantOf(workspace) then
		for i, p in g.parts do
			p.CFrame = g.base[i]
		end
	end
	table.remove(u.groups, table.find(u.groups, g) :: number)
	if #u.groups == 0 then
		units[u.key] = nil
	else
		refit(u)
	end
end

local function addTail(part: Instance)
	if not part:IsA("BasePart") or not part:IsDescendantOf(workspace) or units[part] then
		return
	end
	local weld = part:FindFirstChild("SwayWeld")
	if not weld or not weld:IsA("Weld") then
		return
	end
	local tail: Tail = {
		part = part,
		weld = weld,
		base = weld.C0,
		deg = tonumber(part:GetAttribute("Sway")) or 6,
		half = part.Size.Y / 2,
		-- Different phase per piece so a row of oni does not wave in step.
		phase = Motion.phase(part.Position),
	}
	units[part] = { key = part, groups = {}, tail = tail, n = 1, tier = Motion.kinds.tail.tier or 3, pos = part.Position, w = 0, chosen = false, dist = 0 }
end

local function removeTail(part: Instance)
	local u = units[part]
	if u and u.tail then
		if u.tail.weld.Parent then
			u.tail.weld.C0 = u.tail.base
		end
		units[part] = nil
	end
end

CollectionService:GetInstanceAddedSignal("Ambient"):Connect(function(i)
	task.defer(add, i)
end)
CollectionService:GetInstanceRemovedSignal("Ambient"):Connect(remove)
CollectionService:GetInstanceAddedSignal("Sway"):Connect(function(p)
	task.defer(addTail, p) -- after the clone is parented and its weld set
end)
CollectionService:GetInstanceRemovedSignal("Sway"):Connect(removeTail)
for _, i in CollectionService:GetTagged("Ambient") do
	task.defer(add, i)
end
for _, p in CollectionService:GetTagged("Sway") do
	addTail(p)
end

---------------------------------------------------------------------------
-- Moving

local function about(p: Vector3, axis: Vector3, angle: number): CFrame
	return CFrame.new(p) * CFrame.fromAxisAngle(axis, angle) * CFrame.new(-p)
end

-- The group's own movement in world space, `w` of the way from rest.
local function motion(g: Group, t: number, w: number): CFrame
	local row = g.row
	local at = g.pivot.Position
	local cycle = t / g.period * TAU + g.phase
	local amp = w * g.boost
	if row.gust then
		amp *= Motion.gust(t, at:Dot(windDir), CFG.gustPeriod, CFG.gustSpan)
	end
	if row.mode == "swing" then
		local axis = if row.axis == "x" then g.pivot.XVector elseif row.axis == "y" then g.pivot.YVector elseif row.axis == "z" then g.pivot.ZVector else windAxis
		local swing = if row.out then 0.5 + 0.5 * math.sin(cycle) else math.sin(cycle)
		return about(at, axis, math.rad(g.amp) * swing * amp)
	end
	-- bob and glint: up and down with a little turn.
	local move = Vector3.new(0, (row.rise or 0) * math.sin(cycle) * amp, 0)
	if row.slide then
		move += windDir * row.slide * ((cycle / TAU) % 1 - 0.5) * w
	end
	local yaw = math.rad(row.yaw or 0) * math.cos(cycle) * amp
	return CFrame.new(move) * about(at, Vector3.yAxis, yaw)
end

local outParts: { BasePart } = {}
local outCfs: { CFrame } = {}

local function apply(u: Unit, t: number)
	local tail = u.tail
	if tail then
		if tail.weld.Parent then
			local a = math.rad(tail.deg * math.sin(t * TAU / (Motion.kinds.tail.period or 1.6) + tail.phase)) * u.w
			-- Pivot about the piece's top edge so tails swing, not spin.
			tail.weld.C0 = tail.base * CFrame.new(0, tail.half, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, -tail.half, 0)
		end
		return
	end
	for _, g in u.groups do
		local own = motion(g, t, u.w)
		local parent = g.anc and groupOf[g.anc]
		local total = if parent then parent.total * own else own
		g.total = total
		if g.busy then
			continue
		end
		local clear = g.row.mode == "glint" and g.row.clear
		for i, p in g.parts do
			if g.row.adopt then
				local last = g.wrote[i]
				if last and (p.Position - last).Magnitude > 0.01 then
					g.base[i] = p.CFrame
				end
				g.wrote[i] = (total * g.base[i]).Position
			end
			table.insert(outParts, p)
			table.insert(outCfs, total * g.base[i])
			if clear then
				p.Transparency = clear[1] + (clear[2] - clear[1]) * u.w * math.max(0, math.sin(t / g.period * TAU + g.phase))
			end
		end
	end
end

local function flush()
	if #outParts > 0 then
		workspace:BulkMoveTo(outParts, outCfs, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(outParts)
		table.clear(outCfs)
	end
end

-- Everything back to its base pose at once: a setting turned motion off.
local function rest()
	for _, u in units do
		if u.w > 0 then
			u.w = 0
			apply(u, 0)
		end
		u.chosen = false
		for _, g in u.groups do
			restGlint(g)
		end
	end
	flush()
end

---------------------------------------------------------------------------
-- Choosing what moves

local order: { Unit } = {}
local moving = 0 -- parts in the chosen set
local groupCount = 0

local function choose(camPos: Vector3, on: boolean, max: number)
	table.clear(order)
	for key, u in units do
		local tail = u.tail
		if tail then
			if not tail.part.Parent or not tail.weld.Parent then
				units[key] = nil
				continue
			end
			u.pos = tail.part.Position
		end
		u.chosen = false
		u.dist = (u.pos - camPos).Magnitude
		if on and u.dist <= (if tail then TAIL_FAR else CFG.cullDistance) then
			table.insert(order, u)
		end
	end
	table.sort(order, function(a, b)
		if a.tier ~= b.tier then
			return a.tier < b.tier
		end
		return a.dist < b.dist
	end)
	moving, groupCount = 0, 0
	for _, u in order do
		if moving + u.n <= max then
			u.chosen = true
			moving += u.n
			groupCount += math.max(1, #u.groups)
		end
	end
end

---------------------------------------------------------------------------
-- Fades: colour, light and transparency at CFG.fadeHz. Another script may darken a lantern
-- (the shrine's lanterns go out with its HP): a value we did not write becomes the new base.

local function baseOf(f: Fade, i: any, current: any): any
	local wrote = f.wrote[i]
	if f.base[i] == nil or (wrote ~= nil and current ~= wrote) then
		f.base[i] = current
		if typeof(i) == "Instance" and i:IsA("Light") then
			-- Others read the steady value here, never a flickered one.
			i:SetAttribute("Lit", current)
		end
	end
	return f.base[i]
end

local puffAt, puffNext = 0, 1
local vents: { Fade } = {}

local function fade(f: Fade, t: number, on: boolean)
	local row = f.row
	if row.mode == "flicker" then
		local share = 1
		if on then
			local step = math.floor(t * (row.steps or 5))
			share = 1 + (row.depth or 0.12) * math.clamp(math.noise(step * 0.73, f.phase * 1.7, 0.31) * 2, -1, 1)
		end
		for i, p in f.parts do
			if p:GetAttribute("Busy") then
				continue -- another script owns it for now; its last value becomes the base
			end
			if p.Material == Enum.Material.Neon then
				local base = baseOf(f, p, p.Transparency)
				p.Transparency = math.clamp(1 - (1 - base) * share, 0, 1)
				f.wrote[p] = p.Transparency
			end
			local light = p:FindFirstChildOfClass("PointLight")
			if light then
				local base = baseOf(f, light, light.Brightness)
				light.Brightness = base * share
				f.wrote[light] = light.Brightness
			end
		end
	elseif row.mode == "breathe" then
		local k = if on then 0.5 - 0.5 * math.cos(t / (row.period or 2.4) * TAU + f.phase) else 0
		local range = row.light or { 1, 1 }
		for _, p in f.parts do
			local base = baseOf(f, p, p.Color)
			p.Color = if row.to then base:Lerp(row.to, k) else base
			f.wrote[p] = p.Color
			local light = p:FindFirstChildOfClass("PointLight")
			if light then
				local b = baseOf(f, light, light.Brightness)
				light.Brightness = b * (if on then range[1] + (range[2] - range[1]) * k else 1)
				f.wrote[light] = light.Brightness
			end
		end
	elseif row.mode == "ripple" then
		local clear, grow = row.clear or { 0.5, 1 }, row.grow or { 1, 3 }
		local k = (t / (row.period or 2.8) + f.phase / TAU) % 1
		local d = grow[1] + (grow[2] - grow[1]) * k
		for _, p in f.parts do
			if on then
				p.Size = Vector3.new(p.Size.X, d, d) -- a flat Cylinder: X is its thickness
				p.Transparency = clear[1] + (clear[2] - clear[1]) * k
			else
				p.Transparency = 1
			end
		end
	end
end

-- Ember vents: one vent puffs at a time, from the match's pooled emitters (no Rate).
local pool: any = nil
local function puff(t: number)
	if #vents == 0 or Ui.reducedMotion() then
		return
	end
	local row = vents[1].row
	local every = (row.period or 1.2) * (if Prefs.get("lowDetail") then 2 else 1)
	if t - puffAt < every then
		return
	end
	puffAt = t
	if not pool then
		local matchFolder = script.Parent.Parent:FindFirstChild("Match")
		local mod = matchFolder and matchFolder:FindFirstChild("FxPool")
		pool = if mod then require(mod) else nil
	end
	if pool then
		puffNext = puffNext % #vents + 1
		pool.emit("ember", CFrame.new(vents[puffNext].pivot), row.count or 4)
	end
end

---------------------------------------------------------------------------
-- The loop

local times: { number } = {} -- ms per tick, the last 300
local timeAt = 0
local writes, fadeRuns = 0, 0
local acc, fadeAcc, sortAcc, statAcc = 0, 0, math.huge, 0
local was = true

local function publish()
	local sum = 0
	for _, v in times do
		sum += v
	end
	local sorted = table.clone(times)
	table.sort(sorted)
	local n = #sorted
	script:SetAttribute("Groups", groupCount)
	script:SetAttribute("Parts", moving)
	script:SetAttribute("MeanMs", if n > 0 then sum / n else 0)
	script:SetAttribute("P95Ms", if n > 0 then sorted[math.max(1, math.ceil(n * 0.95))] else 0)
	script:SetAttribute("Writes", writes)
	script:SetAttribute("Fades", fadeRuns)
end

RunService.Heartbeat:Connect(function(dt)
	acc += dt
	fadeAcc += dt
	sortAcc += dt
	statAcc += dt
	local touch = Ui.input() == "Touch"
	local step = 1 / (if touch then CFG.hz.touch else CFG.hz.mouse)
	local camera = workspace.CurrentCamera
	local camPos = if camera then camera.CFrame.Position else Vector3.zero
	local t = os.clock()

	if fadeAcc >= 1 / CFG.fadeHz then
		fadeAcc = 0
		local on = lively()
		table.clear(vents)
		for inst, f in fades do
			if (f.pivot - camPos).Magnitude <= CFG.cullDistance then
				if f.row.mode == "puff" then
					table.insert(vents, f)
				else
					fade(f, t, on)
					fadeRuns += 1
				end
			elseif not inst.Parent then
				fades[inst] = nil
			end
		end
		puff(t)
	end

	local on = lively()
	if on ~= was then
		was = on
		sortAcc = math.huge
		if not on then
			rest()
			moving, groupCount = 0, 0
		end
	end

	if sortAcc >= CFG.sortEvery then
		sortAcc = 0
		choose(camPos, on, if touch then CFG.maxParts.touch else CFG.maxParts.mouse)
	end

	if acc >= step then
		local d = math.min(acc, 0.25)
		acc = 0
		if on then
			local max = if touch then CFG.maxParts.touch else CFG.maxParts.mouse
			local used = 0
			local t0 = os.clock()
			local ramp = d / CFG.easeSeconds
			-- Units going back to rest first: a new one starts only when the budget has room.
			for _, u in units do
				if not u.chosen and u.w > 0 then
					u.w = math.max(0, u.w - ramp)
					used += u.n
					apply(u, t)
				end
			end
			for _, u in order do
				if u.chosen and (u.w > 0 or used + u.n <= max) then
					u.w = math.min(1, u.w + ramp)
					used += u.n
					apply(u, t)
				end
			end
			writes += used
			flush()
			timeAt = timeAt % 300 + 1
			times[timeAt] = (os.clock() - t0) * 1000
		end
	end

	if statAcc >= 1 then
		statAcc = 0
		publish()
	end
end)
