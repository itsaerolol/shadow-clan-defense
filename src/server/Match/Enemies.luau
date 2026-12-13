-- Oni that walk the lane. The server moves them along the path by distance `d` (no physics).
-- Each oni model (tag "Oni", under workspace.Match.Oni.<Element>) carries attributes the client reads for bars and marks:
-- Type, Element, Hp, MaxHp, Slowed, Burning, Stunned, Soaked, Boss, Lane.
-- M6 S3: a map may have several lanes; each oni walks its own (`e.lane`). Branches have equal
-- length up to the join, so `d` means the same on every lane past it (m6-spec 3).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage.Shared.Config)
local Looks = require(ReplicatedStorage.Shared.Looks)
local Oni = require(ReplicatedStorage.Shared.Oni)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Rig = require(script.Parent.Parent.Core.Rig)
local Omens = require(ReplicatedStorage.Shared.Omens)
local Road = require(ReplicatedStorage.Shared.Road)

local Enemies = {}
Enemies.list = {}
Enemies.time = 0 -- match time (scaled), for slows and gate hits
Enemies.frozen = false -- Studio tests only: oni hold still
Enemies.failNext = 0 -- Studio tests only: the next n spawns throw
Enemies.onDeath = function(_e) end
Enemies.onLeak = function(_e) end
Enemies.onHit = function(_pos: Vector3, _amount: number, _matchup: string, _element: string?, _oniId: number?) end
-- Gates: returns the stop distance ahead of an oni about to move by `step`, and a callback
-- for when it gets there; or nil. Set by the gate module. Default: no gates.
Enemies.stopAt = function(_e, _step: number): (number?, ((any) -> ())?)
	return nil, nil
end
Enemies.onGateHit = function(_e) end
Enemies.omens = {} :: { [string]: boolean } -- omens in play (Waves.applyOmens, m6-spec 7.3)
-- Gates: the d of each standing gate on this oni's lane (Tobi leaps them, m6-spec 6.1).
Enemies.gatesOnLane = function(_e): { number }
	return {}
end
local LEAP = { before = 2.5, after = 4, height = 3.5 }
Enemies.LEAP_BEFORE = LEAP.before -- a Net Gate holds a Tobi here, where its arc would start
-- Set by GatePowers: (e, step) -> stop d, seconds, gate id; and whether that gate still holds.
Enemies.netAt = function(_e, _step: number): (number?, number?, string?)
	return nil, nil, nil
end
Enemies.netHolds = function(_gateId: string): boolean
	return false
end

local total = 0 -- the first lane's length
local lanes = {} -- [id] = { points, step, total }
local firstLane = "main"
local folder: Instance
local templates: Folder
local ready = false
local nextId = 0

-- A lane laid from a road keeps its `step` and `total`, so `d` is true road distance. A bare point
-- list (setPath) is measured along its segments.
local function makeLane(l)
	local len = l.total
	if not len then
		len = 0
		for i = 2, #l.points do
			len += (l.points[i] - l.points[i - 1]).Magnitude
		end
	end
	return { points = l.points, step = l.step, total = len }
end

-- lanes: { { id, points, step?, total? } }. The first is the default for groups that name no lane.
function Enemies.setLanes(list)
	table.clear(lanes)
	for _, l in list do
		lanes[l.id] = makeLane(l)
	end
	firstLane = list[1].id
	total = lanes[firstLane].total
end

function Enemies.setPath(p)
	Enemies.setLanes({ { id = "main", points = p } })
end

function Enemies.laneIds(): { string }
	local out = {}
	for id in lanes do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end

function Enemies.length(): number
	return total
end

-- Constant time on a road lane (by `d / step`); the direction turns smoothly between samples.
local function sample(d: number, laneId: string?): (Vector3, Vector3)
	return Road.sample(lanes[laneId or firstLane] or lanes[firstLane], d)
end
Enemies.sample = sample

local function templateName(typeId: string, element: string): string
	return typeId .. "_" .. element
end

-- Builds one still template per type and element (yields a frame each).
function Enemies.setup(oniFolder: Instance)
	folder = oniFolder
	-- One Model per element, so one Highlight rims every oni of that element (world-pass 3.7.1).
	-- Oni carry the "Oni" tag: list them by it, not by the folder's children.
	for _, element in Elements.LIST do
		local group = Instance.new("Model")
		group.Name = element
		group.Parent = oniFolder
	end
	templates = Instance.new("Folder")
	templates.Name = "OniTemplates"
	templates.Parent = ServerStorage
	task.spawn(function()
		for _, typeId in { "gaki", "kakeri", "dozan", "boss", "tobi", "kanabo" } do
			local def = Oni.types[typeId]
			for _, element in Elements.LIST do
				local look = Looks.oni(typeId, def.name, element)
				look.scale = def.scale -- gameplay size lives in Oni data
				local model = Rig.trySpawn(look, Vector3.new(0, 0, 0), 0, templates, { label = false, still = true })
				if model then
					model.Name = templateName(typeId, element)
					model:SetAttribute("StandY", model:GetPivot().Y)
				else
					warn(`[oni] no template for {typeId} {element}; another element's model stands in`)
				end
			end
		end
		ready = true -- even with missing templates: spawn falls back, waves never stall
	end)
end

function Enemies.ready(): boolean
	return ready
end

local function attr(e)
	local m = e.model
	m:SetAttribute("Hp", math.max(0, e.hp))
	m:SetAttribute("MaxHp", e.maxHp)
	m:SetAttribute("Reward", e.reward)
	if e.shieldMax > 0 then
		m:SetAttribute("Shield", math.max(0, math.ceil(e.shield)))
		m:SetAttribute("ShieldMax", e.shieldMax)
	end
end

-- The one shell system (m6-spec 6.3, 7.3): Uzu's Tide Shell and the Ironhide omen. Damage goes
-- to the shell first; the overflow reaches HP. regrow: seconds without damage after which the
-- shell returns to full at once, or nil for a shell that never comes back.
function Enemies.addShell(e, amount: number, regrow: number?)
	amount = math.floor(amount + 0.5)
	if amount <= 0 then
		return
	end
	e.shield, e.shieldMax, e.shieldRegrow = amount, amount, regrow
	attr(e)
end

-- spec: { type, element, hp (whole, after scaling), reward?, leak?, boss?, name?, wave? }
-- Returns the oni record at once.
function Enemies.spawn(spec)
	local def = Oni.types[spec.type]
	assert(def, `unknown oni type {spec.type}`)
	if Enemies.failNext > 0 and RunService:IsStudio() then
		Enemies.failNext -= 1
		error("forced test failure")
	end
	while not ready do
		task.wait()
	end
	nextId += 1
	-- Difficulty (m4-spec 5.3, 7.6): HP (bosses too) and speed factors at spawn.
	local diff = Difficulties.get(workspace:GetAttribute("Difficulty")) or Difficulties.byId.normal
	local hp = math.max(1, math.floor(spec.hp * diff.hp + 0.5))
	local e = {
		id = nextId,
		def = def,
		type = spec.type,
		element = spec.element,
		hp = hp,
		maxHp = hp,
		speedFactor = diff.speed,
		reward = spec.reward or def.reward,
		leak = spec.leak or def.leak,
		boss = def.boss == true,
		name = spec.name or def.name,
		wave = spec.wave,
		d = 0,
		lane = if spec.lane and lanes[spec.lane] then spec.lane else firstLane,
		shield = 0, -- the shell (Enemies.addShell)
		shieldMax = 0,
		shieldRegrow = nil,
		lastHurt = Enemies.time, -- match time of the last damage (shell regrow)
		aura = spec.aura, -- { kind = "haste", radius, factor } (Arashi, m6-spec 6.2)
		gateHitMult = spec.gateHitMult or 1, -- Gan on Ember Pass hits gates x2 (6.4)
		haste = 1, -- speed factor from auras and omens, capped at Config.HASTE_CAP
		side = (math.random() * 2 - 1) * Config.SIDE_OFFSET,
		slow = 0,
		slowUntil = 0,
		burn = nil, -- { base, untilT, nextT, by, element, matchup }: one burn per oni (m5-spec 3.3)
		fixedPos = nil, -- Studio dummies: a flat spot off the lane
		stunUntil = 0, -- does not move or hit a gate until then (m5-spec 3.3)
		immuneUntil = 0, -- cannot be stunned again until then
		mark = 0, -- soak: takes x (1 + mark) from every hit and burn tick
		markUntil = 0,
		stopped = nil, -- gate id while stopped
		gateTimer = 0,
		alive = true,
		dead = false,
	}
	-- Missing template (failed build): same type in another element, else any oni.
	local template = templates:FindFirstChild(templateName(spec.type, spec.element))
	if not template then
		for _, other in Elements.LIST do
			template = templates:FindFirstChild(templateName(spec.type, other))
			if template then
				break
			end
		end
	end
	template = template or templates:FindFirstChildOfClass("Model")
	if not template then
		error(`no oni template at all for {spec.type}`)
	end
	local model = template:Clone()
	-- StreamingEnabled sends a model in pieces otherwise: the Head, and so the bar, came 1 to 4
	-- frames after the oni (world-pass 3.7.1: a bar from the first frame).
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	-- Nightfall oni have red eyes (m6-spec 7.2).
	if diff.eyes then
		for _, name in { "EyeL", "EyeR" } do
			local eye = model:FindFirstChild(name, true)
			if eye and eye:IsA("BasePart") then
				eye.Color = diff.eyes
			end
		end
	end
	e.standY = model:GetAttribute("StandY")
	model.Name = e.name
	model:SetAttribute("OniId", e.id)
	model:SetAttribute("Type", spec.type)
	model:SetAttribute("Element", spec.element)
	model:SetAttribute("Boss", e.boss)
	model:SetAttribute("Slowed", false)
	model:SetAttribute("Burning", false)
	model:SetAttribute("Stunned", false)
	model:SetAttribute("Soaked", false)
	model:SetAttribute("Lane", e.lane)
	e.model = model
	attr(e)
	if spec.shield then
		-- Scaled like HP: the boss factor in the spec (Waves), difficulty here.
		Enemies.addShell(e, spec.shield * diff.hp, spec.shieldRegenDelay)
	end
	-- Omens at spawn (m6-spec 7.3). Swift: haste on small oni (capped with Tailwind). Siege: every
	-- gate hit x1.5. Ironhide: a shell of 20% of max HP that never regrows; a boss with his own
	-- shell (Uzu) gains nothing.
	local swift, ironhide = Omens.byId.swift, Omens.byId.ironhide
	if Enemies.omens.swift and swift.types[spec.type] then
		e.omenHaste = swift.speed
		e.haste = math.min(swift.speed, Config.HASTE_CAP)
	end
	if Enemies.omens.siege then
		e.gateHitMult *= Omens.byId.siege.gateHit
	end
	if Enemies.omens.ironhide and ironhide.types[spec.type] and e.shieldMax == 0 then
		Enemies.addShell(e, e.maxHp * ironhide.shell, nil)
	end
	local pos, dir = sample(0, e.lane)
	local right = dir:Cross(Vector3.yAxis)
	local at = pos + right * e.side + Vector3.new(0, e.standY, 0)
	model:PivotTo(CFrame.lookAt(at, at + dir))
	CollectionService:AddTag(model, "Oni")
	model.Parent = folder[spec.element]
	Rig.animate(model, Rig.WALK_ANIM, (def.animSpeed or (if def.brute then 0.8 else 1.1)) * (workspace:GetAttribute("MatchSpeed") or 1))
	table.insert(Enemies.list, e)
	return e
end

-- The walk track's speed: the oni's own, times the match speed (2x Speed pass).
local function walkRate(def: any): number
	return (def.animSpeed or (if def.brute then 0.8 else 1.1)) * (workspace:GetAttribute("MatchSpeed") or 1)
end

local function setWalk(e: any, rate: number)
	local hum = e.model:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	for _, track in (if animator then animator:GetPlayingAnimationTracks() else {}) do
		track:AdjustSpeed(rate)
	end
end

-- The match speed changed while oni walk. One stopped at a gate stays still.
function Enemies.retime()
	for _, e in Enemies.list do
		if not e.atGate then
			setWalk(e, walkRate(e.def))
		end
	end
end

-- dying: the model stays with Dying = true and Hp 0 for its death effect (Config.DEATH_LINGER:
-- 0.4 s, Dozan 0.6, boss 1.1; m3-spec 6.1, decision M3-10). It no longer moves or counts.
-- A leak sets Leaked instead and goes after one beat, with no death effect.
local function remove(e, dying: boolean?)
	e.alive = false
	e.dead = true
	local model = e.model
	if model then
		local linger = Config.DEATH_LINGER
		if dying then
			model:SetAttribute("Dying", true)
		else
			model:SetAttribute("Leaked", true)
		end
		local wait = if not dying then linger.leak elseif e.boss then linger.boss elseif e.def.brute then linger.brute else linger.normal
		task.delay(wait, function()
			model:Destroy()
		end)
	end
	local i = table.find(Enemies.list, e)
	if i then
		table.remove(Enemies.list, i)
	end
end
Enemies.remove = remove

-- Flat world position on the lane centre line (rules use this; the side offset is visual).
function Enemies.position(e): Vector3
	if e.fixedPos then
		return e.fixedPos
	end
	return (sample(e.d, e.lane))
end

-- Returns the damage actually dealt (0 if it was already dead). by: the placed unit's record,
-- whose `kills` counter goes up when this hit or tick kills (m5-spec 13.1 unitStats).
function Enemies.damage(e, amount: number, matchup: string?, element: string?, by: any?): number
	if not e.alive then
		return 0
	end
	e.lastHurt = Enemies.time
	local toHp = amount
	local dealt = 0
	if e.shield > 0 then
		local took = math.min(e.shield, amount)
		e.shield -= took
		dealt += took
		toHp -= took
	end
	dealt += math.min(toHp, e.hp)
	e.hp -= toHp
	local pos = Enemies.position(e)
	Enemies.onHit(pos + Vector3.new(0, e.standY + 2.5, 0), amount, matchup or "normal", element, e.id)
	attr(e)
	if e.hp <= 0 then
		if by then
			by.kills = (by.kills or 0) + 1
		end
		remove(e, true)
		Enemies.onDeath(e)
	end
	return dealt
end

-- Burn (m5-spec 3.3): `base` is the damage of one tick before soak (burn x tick x power x wheel,
-- fixed when applied). A new burn replaces the old one only if it is as strong or stronger; then
-- the time resets. Bosses burn in full. A kill by burn pays through the usual kill award.
function Enemies.applyBurn(e, base: number, seconds: number, by: any?, element: string?, matchup: string?)
	if not e.alive then
		return
	end
	local b = e.burn
	local now = Enemies.time
	if b and b.untilT > now and base < b.base then
		return
	end
	e.burn = { base = base, untilT = now + seconds, nextT = if b and b.untilT > now then b.nextT else now + Config.BURN_TICK, by = by, element = element, matchup = matchup }
	e.model:SetAttribute("Burning", true)
end

function Enemies.burning(e): boolean
	return e.burn ~= nil and e.burn.untilT > Enemies.time
end

-- Soak (m5-spec 3.3): every hit and burn tick, from any player, is x (1 + mark). One soak per
-- oni; a stronger one replaces it, and the time resets.
function Enemies.applySoak(e, mark: number, seconds: number): boolean
	if not e.alive then
		return false
	end
	local active = e.markUntil > Enemies.time
	if active and mark < e.mark then
		return false
	end
	e.mark = mark
	e.markUntil = Enemies.time + seconds
	e.model:SetAttribute("Soaked", true)
	return true
end

function Enemies.soaked(e): boolean
	return e.markUntil > Enemies.time
end

function Enemies.takeFactor(e): number
	return if e.markUntil > Enemies.time then 1 + e.mark else 1
end

-- Stun (m5-spec 3.3): the oni does not move and does not hit a gate. When it ends the oni cannot
-- be stunned for STUN_IMMUNE seconds. Bosses get a quarter of the time. Returns true if it took.
function Enemies.applyStun(e, seconds: number): boolean
	if not e.alive or not Enemies.stunnable(e) then
		return false
	end
	if e.boss then
		seconds *= Config.BOSS.stunFactor
	end
	e.stunUntil = Enemies.time + seconds
	e.immuneUntil = e.stunUntil + Config.STUN_IMMUNE
	e.model:SetAttribute("Stunned", true)
	return true
end

function Enemies.stunned(e): boolean
	return e.stunUntil > Enemies.time
end

-- Not stunned and not immune.
function Enemies.stunnable(e): boolean
	return e.stunUntil <= Enemies.time and e.immuneUntil <= Enemies.time
end

local function tickBurn(e)
	local b = e.burn
	if not b then
		return
	end
	while e.alive and b.nextT <= b.untilT + 1e-6 and b.nextT <= Enemies.time do
		b.nextT += Config.BURN_TICK
		local amount = math.floor(b.base * Enemies.takeFactor(e) + 0.5)
		local dealt = Enemies.damage(e, amount, b.matchup, b.element, b.by)
		if b.by then
			b.by.burnDamage = (b.by.burnDamage or 0) + dealt
			b.by.damage += dealt
			b.by.damageDirty = true -- Towers writes the Damage attribute once a frame
		end
	end
	if e.alive and b.untilT <= Enemies.time and e.burn == b then
		e.burn = nil
		e.model:SetAttribute("Burning", false)
	end
end

-- A slow replaces the current one only if it is as strong or stronger; then the time resets.
-- Bosses take half the strength.
function Enemies.applySlow(e, strength: number, seconds: number)
	if not e.alive then
		return
	end
	if e.boss then
		strength *= Config.BOSS.slowFactor
	end
	local active = e.slowUntil > Enemies.time
	if active and strength < e.slow then
		return
	end
	e.slow = strength
	e.slowUntil = Enemies.time + seconds
	e.model:SetAttribute("Slowed", true)
end

-- Gust: an oni at a gate is thrown back along the road, never behind `floor`. Bosses a quarter.
function Enemies.push(e, studs: number, floor: number)
	if not e.alive then
		return
	end
	if e.boss then
		studs *= Config.BOSS.pushFactor
	end
	e.d = math.max(e.d - studs, math.min(e.d, floor))
	e.stopped = nil
end

function Enemies.slowed(e): boolean
	return e.slowUntil > Enemies.time
end

function Enemies.speed(e): number
	local s = e.def.speed * (e.speedFactor or 1) * (e.haste or 1)
	if e.slowUntil > Enemies.time then
		return s * (1 - e.slow)
	end
	return s
end

-- Tailwind (m6-spec 6.2): every other oni on the aura boss's lane within `radius` of path
-- distance moves x factor. With the omen haste (S6) it is capped at Config.HASTE_CAP.
local auras = {}
local function applyAuras()
	table.clear(auras)
	for _, e in Enemies.list do
		if e.alive and e.aura and e.aura.kind == "haste" then
			table.insert(auras, e)
		end
	end
	for _, e in Enemies.list do
		if not e.alive then
			continue
		end
		local a = 1
		for _, b in auras do
			if b ~= e and b.lane == e.lane and math.abs(b.d - e.d) <= b.aura.radius then
				a = math.max(a, b.aura.factor)
			end
		end
		e.haste = math.min(a * (e.omenHaste or 1), Config.HASTE_CAP)
		local hasted = a > 1
		if e.hasted ~= hasted then
			e.hasted = hasted
			e.model:SetAttribute("Hasted", hasted)
		end
	end
end

function Enemies.update(dt: number)
	Enemies.time += dt
	applyAuras()
	for i = #Enemies.list, 1, -1 do
		local e = Enemies.list[i]
		if not e.alive then
			continue
		end
		-- Mending omen: untouched for `after` s, heal a share of max HP per second (shells not).
		if Enemies.omens.mending and e.hp < e.maxHp then
			local m = Omens.byId.mending
			if Enemies.time - e.lastHurt >= m.after then
				local before = math.floor(e.hp)
				e.hp = math.min(e.maxHp, e.hp + e.maxHp * (if e.boss then m.bossPerSecond else m.perSecond) * dt)
				if math.floor(e.hp) ~= before then
					attr(e)
				end
			end
		end
		-- Shell regrow: whole at once after `shieldRegrow` s without damage (a burn tick counts).
		if e.shieldRegrow and e.shield < e.shieldMax and Enemies.time - e.lastHurt >= e.shieldRegrow then
			e.shield = e.shieldMax
			e.regrows = (e.regrows or 0) + 1
			e.model:SetAttribute("ShellRegrow", e.regrows)
			attr(e)
		end
		if e.slow > 0 and e.slowUntil <= Enemies.time then
			e.slow = 0
			e.model:SetAttribute("Slowed", false)
		end
		if e.burn then
			tickBurn(e)
			if not e.alive then
				continue
			end
		end
		if e.mark > 0 and e.markUntil <= Enemies.time then
			e.mark = 0
			e.model:SetAttribute("Soaked", false)
		end
		if e.stunUntil > Enemies.time then
			continue -- stunned: no step, no gate hit (its gate timer waits too)
		elseif e.model:GetAttribute("Stunned") then
			e.model:SetAttribute("Stunned", false)
		end
		if (e.stopped ~= nil) ~= (e.atGate == true) then
			-- At a gate the walk stands still and the client swings (world-pass 3.7).
			-- `stopped` holds the gate id while stopped, so test for nil, not true.
			e.atGate = e.stopped ~= nil
			e.model:SetAttribute("AtGate", e.atGate)
			setWalk(e, if e.atGate then 0 else walkRate(e.def))
		end
		if e.stopped then
			-- Stopped at a gate: hit it on its own timer. The gate module clears `stopped` when it breaks.
			e.gateTimer -= dt
			while e.gateTimer <= 0 and e.stopped do
				e.gateTimer += e.def.gateEvery
				Enemies.onGateHit(e)
			end
			continue
		end
		local step = if Enemies.frozen or e.fixedPos then 0 else Enemies.speed(e) * dt
		local stop, arrive = nil, nil
		if e.def.leapsGates then
			if e.netUntil then
				if Enemies.time < e.netUntil and Enemies.netHolds(e.netGate) then
					continue
				end
				e.netUntil = nil
				e.model:SetAttribute("Netted", false)
			else
				local at, seconds, gateId = Enemies.netAt(e, step)
				if at then
					e.d = at
					e.netted = e.netted or {}
					e.netted[gateId] = true
					e.netGate, e.netUntil = gateId, Enemies.time + seconds
					e.model:SetAttribute("Netted", true)
					continue
				end
			end
		else
			stop, arrive = Enemies.stopAt(e, step)
		end
		if stop and e.d + step >= stop then
			e.d = math.max(e.d, stop)
			if arrive then
				arrive(e)
			end
		else
			e.d += step
		end
		if e.d >= (lanes[e.lane] or lanes[firstLane]).total then
			remove(e)
			Enemies.onLeak(e)
		else
			local pos, dir = sample(e.d, e.lane)
			local right = dir:Cross(Vector3.yAxis)
			-- Leap arc over a standing gate: looks only (rules use the lane point), A146.
			local lift = 0
			if e.def.leapsGates then
				for _, gd in Enemies.gatesOnLane(e) do
					local t = (e.d - (gd - LEAP.before)) / (LEAP.before + LEAP.after)
					if t >= 0 and t <= 1 then
						lift = LEAP.height * math.sin(math.pi * t)
					end
				end
				local leaping = lift > 0
				if e.leaping ~= leaping then
					e.leaping = leaping
					e.model:SetAttribute("Leaping", leaping)
				end
			end
			local at = pos + right * e.side + Vector3.new(0, e.standY + lift, 0)
			e.model:PivotTo(CFrame.lookAt(at, at + dir))
		end
	end
end

-- Enemies still on the field.
function Enemies.count(): number
	return #Enemies.list
end

function Enemies.bossAlive(): boolean
	for _, e in Enemies.list do
		if e.boss and e.alive then
			return true
		end
	end
	return false
end

function Enemies.clear()
	for i = #Enemies.list, 1, -1 do
		remove(Enemies.list[i])
	end
end

return Enemies
