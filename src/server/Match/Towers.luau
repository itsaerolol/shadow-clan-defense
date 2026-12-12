-- Units deployed from the hotbar. The server validates, charges, places, upgrades and sells.
-- Each placed unit is a Model in workspace.Match.Towers with attributes the client reads:
-- TowerId, UnitId, Level, Owner (UserId), Target, Spent, Damage.
-- M5 (m5-spec 3.3): every oni a hit touches (main target, splash, chain jumps) goes through
-- `applyHit`, which applies the unit's traits to it. Counters per unit for `unitStats`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Looks = require(ReplicatedStorage.Shared.Looks)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Units = require(ReplicatedStorage.Shared.Units)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Rig = require(script.Parent.Parent.Core.Rig)
local Enemies = require(script.Parent.Enemies)
local Economy = require(script.Parent.Economy)
local Roster = require(script.Parent.Roster)
local Debug = require(script.Parent.Debug)

local Towers = {}
-- owner: the roster entry now playing it; ownerId: its UserId, which owns the unit for the
-- whole match (a player who leaves and rejoins keeps their units and caps).
Towers.list = {} -- { model, id, unit, level, owner, ownerId, pos, cd, target, spent, damage }
Towers.onShot = function(_from: Vector3, _target: Model, _element: string) end
Towers.onPlaced = function(_pos: Vector3) end

local folder: Instance
local ground = 0
local nextId = 0
local templates: Folder

local LOOKS = {
	kaen = Looks.ninja("Kaen", "Fire"),
	soyo = Looks.ninja("Soyo", "Wind"),
	iwao = Looks.ninja("Iwao", "Earth"),
	shizuku = Looks.ninja("Shizuku", "Water"),
}

-- Builds one still template per unit in ReplicatedStorage.UnitTemplates.
-- The client clones these for the placement ghost and the manage panel portrait.
function Towers.setup(towerFolder: Instance, groundY: number)
	folder = towerFolder
	ground = groundY
	templates = Instance.new("Folder")
	templates.Name = "UnitTemplates"
	for _, u in Units.list do
		local model = Rig.trySpawn(LOOKS[u.id] or Looks.ninja(u.name, u.element), Vector3.zero, 0, templates, { label = false, still = true })
		if not model then
			warn(`[towers] no template for {u.id}; it cannot be placed this server`)
			continue
		end
		model.Name = u.id
		model:SetAttribute("StandY", model:GetPivot().Y)
		-- Tap target under every placed unit. Invisible: the client draws the cyan ring on it
		-- (Fx.client, art-direction 4.2 unit ring) so it can fade in, flash and shrink.
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
		local ring = Instance.new("Part")
		ring.Name = "Ring"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.1, 4.4, 4.4)
		ring.CFrame = CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Color = Color3.fromRGB(70, 230, 255)
		ring.Material = Enum.Material.SmoothPlastic
		ring.Transparency = 1
		ring.CastShadow = false
		ring.CanCollide = false
		ring.CanTouch = false
		ring.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = ring
		w.Parent = ring
		ring.Parent = model
	end
	templates.Parent = ReplicatedStorage
end

local function positions(): { Vector3 }
	local out = {}
	for _, t in Towers.list do
		table.insert(out, t.pos)
	end
	return out
end

local function countFor(p: Instance, unitId: string): number
	local uid = Roster.userId(p)
	local n = 0
	for _, t in Towers.list do
		if t.ownerId == uid and t.unit.id == unitId then
			n += 1
		end
	end
	return n
end

local function find(id: number)
	for _, t in Towers.list do
		if t.id == id then
			return t
		end
	end
	return nil
end

local function sync(t)
	t.model:SetAttribute("Level", t.level)
	t.model:SetAttribute("Target", Config.TARGET_MODES[t.target])
	t.model:SetAttribute("Spent", t.spent)
	t.model:SetAttribute("Damage", t.damage)
end

local function owned(e: Instance): number
	local uid = Roster.userId(e)
	local n = 0
	for _, t in Towers.list do
		if t.ownerId == uid then
			n += 1
		end
	end
	return n
end
Towers.owned = owned

-- A player rejoined: their units are keyed on UserId (ownerId), so only the count needs setting.
function Towers.rebind(e: Instance)
	e:SetAttribute("UnitCount", owned(e))
end

local function totalCap(): number
	local size = math.clamp(workspace:GetAttribute("TeamSize") or 1, 1, 4)
	return Config.CAPS.total[size]
end

local function inHotbar(id: string): boolean
	return table.find(Config.HOTBAR, id) ~= nil
end

-- M4 (m4-spec 7.6): who may place what. Returns { [unitId] = { uid, level } } from the player's
-- saved squad, false when a player has no profile yet, or nil for a bot (bots use Config.HOTBAR).
-- Set by Match/Progression.
Towers.loadoutOf = function(_p: Instance): any
	return nil
end
Towers.onSold = function(_t) end -- M4: the sold unit's damage still counts for its XP

-- The record of a placed unit. The default target mode comes from the unit row (Oroshi and
-- Tsubute start on Strongest); TARGET still cycles.
function Towers.record(model: Model, unit, ownerId: number, pos: Vector3, slot: any?)
	return {
		model = model,
		id = model:GetAttribute("TowerId"),
		unit = unit,
		level = 1,
		ownerId = ownerId,
		pos = pos,
		cd = Config.FIRST_SHOT,
		target = (unit.target and table.find(Config.TARGET_MODES, unit.target)) or 1,
		spent = unit.cost,
		damage = 0,
		uid = slot and slot.uid, -- the saved unit this came from (XP goes to it)
		ownerLevel = if slot then slot.level else 1, -- saved Level: damage x Progress.levelFactor
		hits = 0, kills = 0, burnDamage = 0, jumps = 0, stuns = 0, soaks = 0,
		rally = 1, -- x (1 + the strongest rally aura within reach), worked out on place, upgrade, sell
		ownerStars = if slot then slot.stars or 0 else 0, -- saved stars (M5): damage x Progress.power
	}
end

-- Studio only (trait checks, m5-spec 13.5): a unit of any id at a spot and tier for an owner,
-- skipping squad, placement and price checks. Returns the record.
function Towers.devPlace(ownerId: number, unitId: string, pos: Vector3, tier: number?)
	local unit = assert(Units.get(unitId), unitId)
	local template = assert(templates:FindFirstChild(unitId), "no template " .. unitId)
	local model = template:Clone()
	nextId += 1
	pos = Vector3.new(pos.X, ground, pos.Z)
	model:PivotTo(CFrame.new(pos + Vector3.new(0, model:GetAttribute("StandY"), 0)))
	model:SetAttribute("TowerId", nextId)
	model:SetAttribute("UnitId", unitId)
	model:SetAttribute("Element", unit.element)
	model:SetAttribute("Owner", ownerId)
	model:SetAttribute("OwnerLevel", 1)
	model.Parent = folder
	local t = Towers.record(model, unit, ownerId, pos, nil)
	t.level = math.clamp(tier or 1, 1, #unit.levels)
	table.insert(Towers.list, t)
	sync(t)
	Towers.recomputeRally()
	return t
end

-- Rally (m5-spec 3.3): every other unit within a rally unit's aura radius, any owner, deals
-- x (1 + aura). Only the strongest counts. Worked out when a unit is placed, upgraded or sold.
function Towers.recomputeRally()
	for _, t in Towers.list do
		local best = 0
		for _, u in Towers.list do
			local s = u.unit.levels[u.level]
			if u ~= t and s.aura and (Vector3.new(u.pos.X, 0, u.pos.Z) - Vector3.new(t.pos.X, 0, t.pos.Z)).Magnitude <= s.auraRadius then
				best = math.max(best, s.aura)
			end
		end
		t.rally = 1 + best
		if t.model.Parent then
			t.model:SetAttribute("Rallied", best > 0)
		end
	end
end

-- Request handlers. Each returns ok, code?, detail?, text? (see Guard).
function Towers.place(p: Instance, unitId: string, pos: Vector3, facing: number)
	local unit = Units.get(unitId)
	local lo = Towers.loadoutOf(p)
	if lo == false then
		return false, "NO_PROFILE", "profile not loaded"
	end
	if not unit or (lo and not lo[unitId]) or (not lo and not inHotbar(unitId)) then
		return false, "UNKNOWN_UNIT", `unit {unitId}`
	end
	local slot = lo and lo[unitId]
	pos = Vector3.new(pos.X, ground, pos.Z)
	facing = facing % (2 * math.pi)
	local ok, code, text = Placement.check(pos, positions())
	if not ok then
		return false, code, `at {math.floor(pos.X)},{math.floor(pos.Z)}`, text
	end
	if countFor(p, unitId) >= unit.cap then
		return false, "UNIT_CAP", `{unitId} cap {unit.cap}`, `Unit limit reached ({unit.cap})`
	end
	local cap = totalCap()
	if owned(p) >= cap then
		return false, "TOTAL_CAP", `total cap {cap}`, `Team limit reached ({cap})`
	end
	-- The template first (m3 review M4): a failed rig build must never cost coins.
	local template = templates:FindFirstChild(unitId)
	if not template then
		return false, "NO_TEMPLATE", `unit {unitId} has no model`, "This ninja is not ready yet"
	end
	if not Economy.spend(p, unit.cost) then
		return false, "NO_COINS", `need {unit.cost} have {Economy.coins(p)}`
	end
	local model = template:Clone()
	nextId += 1
	local standY = model:GetAttribute("StandY")
	model:PivotTo(CFrame.new(pos + Vector3.new(0, standY, 0)) * CFrame.Angles(0, facing, 0))
	model:SetAttribute("TowerId", nextId)
	model:SetAttribute("UnitId", unitId)
	model:SetAttribute("Element", unit.element)
	model:SetAttribute("Owner", Roster.userId(p))
	model:SetAttribute("OwnerLevel", if slot then slot.level else 1)
	model.Parent = folder
	Rig.animate(model)

	local t = Towers.record(model, unit, Roster.userId(p), pos, slot)
	table.insert(Towers.list, t)
	sync(t)
	Towers.recomputeRally()
	p:SetAttribute("UnitCount", owned(p))
	Towers.onPlaced(pos)
	return true
end

local function mine(p: Instance, id: number)
	local t = find(id)
	if not t then
		-- An id this server issued is a unit already sold or cleared (a double tap): not forged.
		if id == math.floor(id) and id >= 1 and id <= nextId then -- only a whole id was ever issued (L1)
			return nil, "GONE_TOWER", `tower {id}`
		end
		return nil, "UNKNOWN_TOWER", `tower {id}`
	end
	if t.ownerId ~= Roster.userId(p) then
		return nil, "NOT_OWNER", `tower {id} owner {t.ownerId}`
	end
	return t
end

function Towers.upgrade(p: Instance, id: number)
	local t, code, detail = mine(p, id)
	if not t then
		return false, code, detail
	end
	local nextLevel = t.unit.levels[t.level + 1]
	if not nextLevel then
		return false, "MAX_LEVEL", `tower {id} level {t.level}`
	end
	if not Economy.spend(p, nextLevel.cost) then
		return false, "NO_COINS", `need {nextLevel.cost} have {Economy.coins(p)}`
	end
	t.level += 1
	t.spent += nextLevel.cost
	sync(t)
	Towers.recomputeRally()
	return true
end

-- Refund share: full before wave 1 (the start vote), half after.
function Towers.refundShare(): number
	return if workspace:GetAttribute("MatchState") == "Vote" then Config.SELL_REFUND_PREWAVE else Config.SELL_REFUND
end

function Towers.sell(p: Instance, id: number)
	local t, code, detail = mine(p, id)
	if not t then
		return false, code, detail
	end
	local refund = math.floor(t.spent * Towers.refundShare())
	Economy.refund(p, refund)
	-- Sold first, the model 0.3 s later, so every client plays the sell effect (m3-spec 6.1).
	local model = t.model
	model:SetAttribute("Refund", refund)
	model:SetAttribute("Sold", true)
	task.delay(Config.SELL_LINGER, function()
		model:Destroy()
	end)
	table.remove(Towers.list, table.find(Towers.list, t))
	Towers.recomputeRally()
	Towers.onSold(t)
	p:SetAttribute("UnitCount", owned(p))
	return true
end

function Towers.cycleTarget(p: Instance, id: number)
	local t, code, detail = mine(p, id)
	if not t then
		return false, code, detail
	end
	t.target = t.target % #Config.TARGET_MODES + 1
	sync(t)
	return true
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function inRange(t, e, range: number): boolean
	return (flat(Enemies.position(e)) - flat(t.pos)).Magnitude <= range
end

-- Does this oni suit the unit's `prefer` field (m5-spec 3.3)?
local PREFER = {
	unslowed = function(e)
		return not Enemies.slowed(e)
	end,
	unburned = function(e)
		return not Enemies.burning(e)
	end,
	unstunned = function(e)
		return Enemies.stunnable(e)
	end,
	unsoaked = function(e)
		return not Enemies.soaked(e)
	end,
}
Towers.PREFER = PREFER

-- Target by mode. A unit with `prefer` picks among the oni it prefers first, then its mode.
local function pick(t, stats)
	local mode = Config.TARGET_MODES[t.target]
	local prefer = t.unit.prefer and PREFER[t.unit.prefer]
	local best, bestScore = nil, -math.huge
	for _, e in Enemies.list do
		if e.alive and inRange(t, e, stats.range) then
			local score = if mode == "First" then e.d elseif mode == "Last" then -e.d else e.hp
			if prefer and prefer(e) then
				score += 1e7
			end
			if score > bestScore then
				best, bestScore = e, score
			end
		end
	end
	return best
end

local pending = {} -- hits in flight: { at, t, target, stats, aim }
local clock = 0

-- The unit's power factor (m5-spec 3.3, 5): saved Level and stars, fixed at placement.
function Towers.power(t): number
	return Progress.power(t.ownerLevel, t.ownerStars)
end

-- One hit on one oni, then the unit's traits on it (m5-spec 3.3):
-- floor(tierDamage x power x rally x soak x chainStep x wheel + 0.5). With every factor at 1 this
-- is M2's hit, bit for bit.
local function applyHit(t, e, stats, step: number?): number
	local wheel = Elements.matchup(t.unit.element, e.element)
	local power = Towers.power(t)
	local amount = Elements.damage(stats.damage * power * (t.rally or 1) * Enemies.takeFactor(e) * (step or 1), t.unit.element, e.element)
	if Debug.god then
		amount *= 100
	end
	if Debug.noDamage then
		amount = 0 -- stress runs: hits and effects fire, nothing dies
	end
	t.hits += 1
	local dealt = Enemies.damage(e, amount, wheel, t.unit.element, t)
	if not e.alive then
		return dealt
	end
	if stats.slow then
		Enemies.applySlow(e, stats.slow, stats.slowTime)
	end
	if stats.burn then
		local base = if Debug.noDamage then 0 else stats.burn * Config.BURN_TICK * power * Elements.multiplier(t.unit.element, e.element)
		Enemies.applyBurn(e, base, stats.burnTime, t, t.unit.element, wheel)
	end
	if stats.stun and Enemies.applyStun(e, stats.stun) then
		t.stuns += 1
	end
	if stats.mark and Enemies.applySoak(e, stats.mark, stats.markTime) then
		t.soaks += 1
	end
	return dealt
end
Towers.applyHit = applyHit

local function land(h)
	local t = h.t
	if not t.model.Parent then
		return
	end
	local stats = h.stats
	local dealt = 0
	local touched = {}
	local from = if h.target.alive then flat(Enemies.position(h.target)) else h.aim
	if stats.splash then
		-- Every oni within the splash radius of the target (flat distance) takes the full hit.
		local hit = {}
		for _, e in Enemies.list do
			if e.alive and (flat(Enemies.position(e)) - from).Magnitude <= stats.splash then
				table.insert(hit, e)
			end
		end
		for _, e in hit do
			touched[e] = true
			dealt += applyHit(t, e, stats)
		end
	elseif h.target.alive then
		touched[h.target] = true
		dealt = applyHit(t, h.target, stats)
	end
	-- Chain: from the oni just hit, the nearest living oni within CHAIN_RANGE that this shot has
	-- not touched takes the hit x falloff^jump. The wheel applies per oni.
	if stats.chain and next(touched) then
		local falloff = t.unit.chainFalloff or 0.7
		for j = 1, stats.chain do
			local best, bestD = nil, Config.CHAIN_RANGE
			for _, e in Enemies.list do
				if e.alive and not touched[e] then
					local d = (flat(Enemies.position(e)) - from).Magnitude
					if d <= bestD then
						best, bestD = e, d
					end
				end
			end
			if not best then
				break
			end
			touched[best] = true
			from = flat(Enemies.position(best))
			t.jumps += 1
			dealt += applyHit(t, best, stats, falloff ^ j)
		end
	end
	t.damage += dealt
	t.model:SetAttribute("Damage", t.damage)
end

function Towers.update(dt: number)
	clock += dt
	for _, t in Towers.list do
		t.cd -= dt
		local shots = 0
		while t.cd <= 0 and shots < Config.MAX_SHOTS_PER_FRAME do
			local stats = t.unit.levels[t.level]
			local target = pick(t, stats)
			if not target then
				t.cd = 0
				break
			end
			shots += 1
			t.cd += stats.cooldown -- add, never set: short cooldowns must not round up to frames
			local pivot = t.model:GetPivot()
			local aim = Enemies.position(target)
			t.model:PivotTo(CFrame.lookAt(pivot.Position, Vector3.new(aim.X, pivot.Y, aim.Z)))
			Towers.onShot(pivot.Position + Vector3.new(0, 1.5, 0), target.model, t.unit.element)
			table.insert(pending, { at = clock + Config.SHOT_TIME, t = t, target = target, stats = stats, aim = flat(aim) })
		end
	end
	local i = 1
	while i <= #pending do
		local h = pending[i]
		if h.at <= clock then
			table.remove(pending, i)
			land(h)
		else
			i += 1
		end
	end
end

function Towers.clear()
	table.clear(pending)
	for _, t in Towers.list do
		t.model:Destroy()
	end
	table.clear(Towers.list)
end

return Towers
