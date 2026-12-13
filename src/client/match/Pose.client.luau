-- Poses on ninjas and oni (world-pass 3.6, 3.7, W23), and the Tier pieces a ninja wears (3.6, W34).
-- Client only. Offsets ride on joint `Transform` in PreSimulation, over the stock idle or walk.
-- Joints are found by name, never by class, and a joint's C0 and C1 are never written (Avatar Joint
-- Upgrade). Only the cloth pieces' own SwayWeld has its C0 set, as Rig does.
--
-- What plays: a ninja's throw for its element on each Shot, its waist turned toward the target;
-- its smoke bomb when it moves (MV-2);
-- an oni's overhead swing while it stands at a gate (AtGate); Tobi's tuck while Leaping; a flinch
-- on a hit. At most Config.MOTION.poses rigs pose at once, nearest the camera first.
-- Reduce motion keeps throws, aim, swings and the tuck (they show what a body does, W33) and drops
-- the flinch. Low detail drops the flinch and the tuck.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Poses = require(ReplicatedStorage.Shared.Poses)
local OniData = require(ReplicatedStorage.Shared.Oni)
local UnitLooks = require(ReplicatedStorage.Shared.UnitLooks)
local Ui = require(script.Parent.Parent.Core.Ui)
local Prefs = require(script.Parent.Parent.Core.Prefs)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local AIM = Poses.aim
local MAX_RIGS = Config.MOTION.poses
local JOINTS = { "Waist", "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "RightHip", "LeftHip", "RightKnee", "LeftKnee" }

local function low(): boolean
	return Prefs.get("lowDetail") == true
end

type Play = { rows: { Poses.Row }, t0: number, len: number }
type Rig = {
	model: Model,
	joints: { [string]: any },
	animator: Animator?,
	plays: { Play },
	aim: { target: Instance?, yaw: number, last: number, from: number }?,
	hold: string?, -- a Poses.holds name
	holdW: number,
	swingEvery: number?,
	nextSwing: number,
	written: { [any]: CFrame },
	base: { [any]: CFrame },
}

local rigs: { [Model]: Rig } = {}

local function rigFor(model: Model): Rig?
	local r = rigs[model]
	if r then
		return r
	end
	local joints = {}
	for _, name in JOINTS do
		local j = model:FindFirstChild(name, true)
		if j then
			local ok = pcall(function()
				return (j :: any).Transform
			end)
			if ok then
				joints[name] = j
			end
		end
	end
	if not joints.Waist then
		return nil
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	r = {
		model = model,
		joints = joints,
		animator = hum and hum:FindFirstChildOfClass("Animator"),
		plays = {},
		aim = nil,
		hold = nil,
		holdW = 0,
		swingEvery = nil,
		nextSwing = 0,
		written = {},
		base = {},
	}
	rigs[model] = r
	model.Destroying:Connect(function()
		rigs[model] = nil
	end)
	return r
end

local function busy(r: Rig): boolean
	return #r.plays > 0 or r.aim ~= nil or r.hold ~= nil or r.holdW > 0 or r.swingEvery ~= nil
end

local function camPos(): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end

-- A rig may start posing if fewer than MAX_RIGS are posing, or if it is nearer the camera than the
-- farthest one, which then stops.
local function room(r: Rig): boolean
	if busy(r) then
		return true
	end
	local at = camPos()
	local n, far, farD = 0, nil :: Rig?, -1
	for _, o in rigs do
		if busy(o) then
			n += 1
			local d = (o.model:GetPivot().Position - at).Magnitude
			if d > farD then
				far, farD = o, d
			end
		end
	end
	if n < MAX_RIGS then
		return true
	end
	if far and (r.model:GetPivot().Position - at).Magnitude < farD then
		table.clear(far.plays)
		far.aim, far.hold, far.holdW, far.swingEvery = nil, nil, 0, nil
		return true
	end
	return false
end

local function play(model: Model, rows: { Poses.Row }?)
	if not rows or not model.Parent or model:GetAttribute("Far") then -- the far build is still
		return
	end
	local r = rigFor(model)
	if not r or not room(r) then
		return
	end
	table.insert(r.plays, { rows = rows, t0 = os.clock(), len = Poses.length(rows) })
end

---------------------------------------------------------------------------
-- The frame: add up every offset per joint, then lay it over what the animator wrote.

local function ease(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

local deg: { [string]: Vector3 } = {}

local function add(joint: string, axis: string, d: number)
	local v = deg[joint] or Vector3.zero
	deg[joint] = v + (if axis == "X" then Vector3.new(d, 0, 0) elseif axis == "Y" then Vector3.new(0, d, 0) else Vector3.new(0, 0, d))
end

local function apply(r: Rig)
	for name, joint in r.joints do
		local d = deg[name]
		local now = joint.Transform :: CFrame
		local written = r.written[joint]
		-- What the animator left this frame. If it did not touch the joint, it still holds what we
		-- wrote last frame: take the base from then, so nothing piles up.
		local base = if written and now:FuzzyEq(written, 1e-5) then r.base[joint] or now else now
		if d then
			local out = CFrame.Angles(math.rad(d.X), math.rad(d.Y), math.rad(d.Z)) * base
			joint.Transform = out
			r.written[joint], r.base[joint] = out, base
		elseif written then
			if now:FuzzyEq(written, 1e-5) then
				joint.Transform = base
			end
			r.written[joint], r.base[joint] = nil, nil
		end
	end
end

local function throttled(r: Rig): boolean
	local a = r.animator
	if not a then
		return false
	end
	local ok, v = pcall(function()
		return (a :: any).EvaluationThrottled
	end)
	return ok and v == true
end

local last = os.clock()
RunService.PreSimulation:Connect(function()
	local now = os.clock()
	local dt = now - last
	last = now
	for model, r in rigs do
		if not model.Parent then
			rigs[model] = nil
			continue
		end
		if not busy(r) and next(r.written) == nil then
			continue
		end
		table.clear(deg)
		-- Gate swings on their own clock.
		if r.swingEvery and now >= r.nextSwing then
			r.nextSwing = now + r.swingEvery / (workspace:GetAttribute("MatchSpeed") or 1)
			table.insert(r.plays, { rows = Poses.poses.gateSwing, t0 = now, len = Poses.length(Poses.poses.gateSwing) })
		end
		for i = #r.plays, 1, -1 do
			local p = r.plays[i]
			local t = now - p.t0
			if t >= p.len then
				table.remove(r.plays, i)
			else
				for _, row in p.rows do
					local t0, t1 = row[4] :: number, row[5] :: number
					add(row[1] :: string, row[2] :: string, (row[3] :: number) * ease((t - t0) / math.max(t1 - t0, 1e-3)))
				end
			end
		end
		local aim = r.aim
		if aim then
			local since = now - aim.last
			local w = if since < AIM.hold then ease(since / AIM.rise) else 1 - ease((since - AIM.hold) / AIM.back)
			local target = aim.target
			if target and target.Parent then
				local root = (target :: any):FindFirstChild("HumanoidRootPart")
				local pos = if root then root.Position else (target :: any):GetPivot().Position
				local o = model:GetPivot():PointToObjectSpace(pos)
				aim.yaw = math.clamp(math.deg(math.atan2(-o.X, -o.Z)), -AIM.max, AIM.max)
			end
			if since >= AIM.hold + AIM.back then
				r.aim = nil
			else
				add(AIM.joint, "Y", aim.yaw * math.max(w, 0))
			end
		end
		local want = if r.hold and not low() then 1 else 0
		local h = Poses.holds.tuck
		r.holdW = if want == 1
			then math.min(1, r.holdW + dt / h.ease)
			else math.max(0, r.holdW - dt / h.ease)
		if r.holdW > 0 then
			for _, row in h.rows do
				add(row[1] :: string, row[2] :: string, (row[3] :: number) * ease(r.holdW))
			end
		end
		if not throttled(r) then
			apply(r)
		end
	end
end)

---------------------------------------------------------------------------
-- Ninjas: the throw and aim on each Shot (the shot starts 1.5 studs above the unit's pivot).

local function towersFolder(): Instance?
	local m = workspace:FindFirstChild("Match")
	return m and m:FindFirstChild("Towers")
end

local function shooter(from: Vector3): Model?
	local best, bestD = nil, 1.5
	for _, m in (towersFolder() or Instance.new("Folder")):GetChildren() do
		if m:IsA("Model") then
			local d = (m:GetPivot().Position + Vector3.new(0, 1.5, 0) - from).Magnitude
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	return best
end

remotes:WaitForChild("Shot").OnClientEvent:Connect(function(batch)
	for _, shot in batch do
		local from, target = shot[1], shot[2]
		if typeof(from) ~= "Vector3" then
			continue
		end
		local model = shooter(from)
		if not model then
			continue
		end
		local element = model:GetAttribute("Element") or shot[3]
		play(model, Poses.poses[element])
		local r = rigs[model]
		if r and typeof(target) == "Instance" then
			local now = os.clock()
			r.aim = { target = target, yaw = if r.aim then r.aim.yaw else 0, last = now, from = now }
		end
	end
end)

---------------------------------------------------------------------------
-- Oni: flinch on a hit, swing at a gate, tuck in a leap.

local oniById: { [number]: Model } = {}
local flinches: { number } = {}

local function flinch(model: Model)
	if low() or Ui.reducedMotion() then
		return
	end
	-- Counted inside the hit effect budget (Config.PERF.hitEffects per 0.5 s).
	local now = os.clock()
	for i = #flinches, 1, -1 do
		if now - flinches[i] > 0.5 then
			table.remove(flinches, i)
		end
	end
	if #flinches >= Config.PERF.hitEffects.full then
		return
	end
	table.insert(flinches, now)
	play(model, Poses.poses.flinch)
end

remotes:WaitForChild("Hits").OnClientEvent:Connect(function(batch)
	for _, h in batch do
		local model = oniById[h[5]]
		if model and model.Parent and not model:GetAttribute("Dying") then
			flinch(model)
		end
	end
end)

local function gateEvery(model: Model): number
	local t = model:GetAttribute("Type")
	local def = OniData.types[t] or (OniData.bosses and OniData.bosses[t])
	return (def and def.gateEvery) or 1.0
end

local function watchOni(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local id = model:GetAttribute("OniId")
	if typeof(id) == "number" then
		oniById[id] = model
	end
	local function atGate()
		local on = model:GetAttribute("AtGate") == true
		local r = if on then rigFor(model) else rigs[model]
		if not r then
			return
		end
		if on and room(r) then
			r.swingEvery = gateEvery(model)
			r.nextSwing = os.clock()
		elseif not on then
			r.swingEvery = nil
		end
	end
	local function leap()
		local on = model:GetAttribute("Leaping") == true
		local r = if on then rigFor(model) else rigs[model]
		if r and (not on or room(r)) then
			r.hold = if on then "tuck" else nil
		end
	end
	model:GetAttributeChangedSignal("AtGate"):Connect(atGate)
	model:GetAttributeChangedSignal("Leaping"):Connect(leap)
	model:GetAttributeChangedSignal("Dying"):Connect(function()
		local r = rigs[model]
		if r then
			r.swingEvery, r.hold = nil, nil
		end
	end)
	model.Destroying:Connect(function()
		if typeof(id) == "number" and oniById[id] == model then
			oniById[id] = nil
		end
	end)
	atGate()
end

CollectionService:GetInstanceAddedSignal("Oni"):Connect(watchOni)
for _, m in CollectionService:GetTagged("Oni") do
	watchOni(m)
end

---------------------------------------------------------------------------
-- Tier pieces: built here on the unit in play, welded like Rig's pieces, popping in on upgrade
-- as the upgrade ring passes (Reduce motion: a fade).

local function addPiece(model: Model, spec: any, made: { [string]: BasePart }): BasePart?
	local parent = made[spec.on] or model:FindFirstChild(spec.on)
	if not parent or not parent:IsA("BasePart") then
		return nil
	end
	local part = Instance.new("Part")
	local at = spec.at or CFrame.identity
	part.Name = spec.name
	part.Size = if spec.fit then parent.Size * spec.size else spec.size
	part.CFrame = parent.CFrame * CFrame.new(parent.Size * at.Position) * at.Rotation
	part.Color = spec.color
	part.Material = (Enum.Material :: any)[spec.mat or "SmoothPlastic"]
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part:SetAttribute("TierPiece", true)
	if spec.sway then
		local weld = Instance.new("Weld")
		weld.Name = "SwayWeld"
		weld.Part0 = parent
		weld.Part1 = part
		weld.C0 = parent.CFrame:ToObjectSpace(part.CFrame)
		weld.Parent = part
		part:SetAttribute("Sway", spec.sway)
	else
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = parent
		weld.Part1 = part
		weld.Parent = part
	end
	part.Parent = model
	if spec.sway then
		CollectionService:AddTag(part, "Sway")
	end
	made[spec.name] = part
	return part
end

local function popIn(parts: { BasePart })
	if #parts == 0 then
		return
	end
	local sizes = {}
	for i, p in parts do
		sizes[i] = p.Size
	end
	local reduced = Ui.reducedMotion()
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - t0) / 0.2, 0, 1)
		for i, p in parts do
			if reduced then
				p.LocalTransparencyModifier = 1 - k
			else
				local c1, c3 = 1.70158, 2.70158
				local e = 1 + c3 * (k - 1) ^ 3 + c1 * (k - 1) ^ 2 -- Back Out
				p.Size = sizes[i] * (0.6 + 0.4 * e)
			end
		end
		if k >= 1 then
			conn:Disconnect()
			for i, p in parts do
				p.Size = sizes[i]
				p.LocalTransparencyModifier = 0
			end
		end
	end)
end

local function dressTier(model: Model, animate: boolean)
	local element = model:GetAttribute("Element")
	local tier = math.clamp(model:GetAttribute("Level") or 1, 1, 4)
	if type(element) ~= "string" then
		return
	end
	local made: { [string]: BasePart } = {}
	for _, c in model:GetChildren() do
		if c:IsA("BasePart") and c:GetAttribute("TierPiece") then
			made[c.Name] = c
		end
	end
	local new = {}
	for _, spec in UnitLooks.tierPieces(element, tier) do
		local have = made[spec.name]
		if have then
			have.Color = spec.color -- Tier 4 edges the guards in gold
		else
			local p = addPiece(model, spec, made)
			if p then
				if animate then
					p.LocalTransparencyModifier = 1
				end
				table.insert(new, p)
			end
		end
	end
	if animate and #new > 0 then
		-- The upgrade ring rises from the feet in 300 ms: the pieces pop as it reaches them.
		task.delay(0.15, function()
			for _, p in new do
				p.LocalTransparencyModifier = 0
			end
			popIn(new)
		end)
	end
end

local function watchUnit(model: Instance)
	if not model:IsA("Model") then
		return
	end
	task.defer(function()
		if not model:FindFirstChild("Head") then
			model.ChildAdded:Wait()
		end
		dressTier(model :: Model, false)
	end)
	local level = model:GetAttribute("Level") or 1
	model:GetAttributeChangedSignal("Level"):Connect(function()
		local now = model:GetAttribute("Level") or 1
		dressTier(model :: Model, now > level)
		level = now
	end)
	-- The smoke bomb (MV-2). Reduce motion fades only (Fx.client). Deferred: a far ninja gets its
	-- full build back first (FarUnits).
	model:GetAttributeChangedSignal("Moving"):Connect(function()
		if model:GetAttribute("Moving") and not Ui.reducedMotion() then
			task.defer(function()
				local r = rigs[model :: Model]
				if r then
					r.aim = nil
					table.clear(r.plays)
				end
				play(model :: Model, Poses.poses.smokeBomb)
			end)
		end
	end)
end

local function bindTowers(match: Instance)
	local towers = match:WaitForChild("Towers", 20)
	if not towers then
		return
	end
	towers.ChildAdded:Connect(watchUnit)
	for _, m in towers:GetChildren() do
		watchUnit(m)
	end
end

local match = workspace:FindFirstChild("Match")
if match then
	task.spawn(bindTowers, match)
end
workspace.ChildAdded:Connect(function(c)
	if c.Name == "Match" then
		task.spawn(bindTowers, c)
	end
end)
