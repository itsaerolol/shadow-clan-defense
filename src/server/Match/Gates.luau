-- Gates in the path (m2-spec §8). Oni stop at a standing gate in rows and hit it until it breaks.
-- Each gate has a fortify pad (adds max HP and heals; a repair pad after level 5) and a rebuild pad
-- that shows while it is broken. Pads are paid by standing on them; partial payment stays.
-- Gate model attributes for the client: GateId, GateName, Hp, Max, Level, Broken, Price, Paid,
-- RebuildPrice, RebuildPaid, Repair.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Enemies = require(script.Parent.Enemies)
local Economy = require(script.Parent.Economy)
local Roster = require(script.Parent.Roster)

local Gates = {}
Gates.list = {}
Gates.byId = {}
Gates.onHit = function(_g) end
Gates.onBroken = function(_g) end
Gates.onRebuilt = function(_g, _by: Instance) end
Gates.onFortified = function(_g, _by: Instance) end
Gates.factor = 1 -- oni count factor, set from the team size

local LEVELS = 5 -- set from the map in play (Gates.setup)
local GATE -- the map's `gate` row: levels and growth

local function round10(x: number): number
	return math.floor(x / 10 + 0.5) * 10
end

-- Price list with growth applied step by step and rounded to 10 each time (250, 350, 490, 690, 970).
local function prices(first: number, growth: number, n: number): { number }
	local out = { first }
	for i = 2, n do
		out[i] = round10(out[i - 1] * growth)
	end
	return out
end

local function maxFor(g): number
	return math.floor((g.data.startHp + g.level * g.data.fortifyAdd) * Gates.factor + 0.5)
end

local function sync(g)
	local m = g.model
	m:SetAttribute("Hp", g.hp)
	m:SetAttribute("Max", g.max)
	m:SetAttribute("Level", g.level)
	m:SetAttribute("Broken", g.broken)
	m:SetAttribute("Repair", g.level >= LEVELS)
	m:SetAttribute("Price", g.fortify.cost)
	m:SetAttribute("Paid", g.fortify.paid)
	m:SetAttribute("RebuildPrice", g.rebuild.cost)
	m:SetAttribute("RebuildPaid", g.rebuild.paid)
	g.fortify.active = not g.broken
	g.rebuild.active = g.broken
	g.view.show(g)
end

local function fortifyCost(g): number
	return g.fortifyPrices[math.min(g.level + 1, LEVELS)]
end

-- view: { model, show(g) } built by Map.
function Gates.setup(views, mapData)
	table.clear(Gates.list)
	table.clear(Gates.byId)
	GATE = mapData.gate
	LEVELS = GATE.levels
	for i, data in mapData.gates do
		local g = {
			id = data.id,
			name = data.name,
			d = data.d,
			data = data,
			level = 0,
			hp = 0,
			max = 0,
			broken = false,
			queue = {},
			rebuilds = 0,
			fortifyPrices = prices(data.fortifyPrice, GATE.fortifyGrowth, LEVELS),
			view = views[i],
			model = views[i].model,
			lastHitFx = 0,
		}
		g.fortify = {
			pos = Vector3.new(data.fortifyPad.X, views[i].ground, data.fortifyPad.Z),
			cost = 0,
			paid = 0,
			active = true,
			kind = "fortify",
			gate = g,
		}
		g.rebuild = {
			pos = Vector3.new(data.rebuildPad.X, views[i].ground, data.rebuildPad.Z),
			cost = 0,
			paid = 0,
			active = false,
			kind = "rebuild",
			gate = g,
		}
		g.fortify.onComplete = function(_pad, by)
			Gates.fortify(g, by)
		end
		-- After the last level the pad only repairs: a full gate has nothing to buy.
		g.fortify.skip = function()
			return g.level >= LEVELS and g.hp >= g.max
		end
		g.rebuild.onComplete = function(_pad, by)
			Gates.rebuildDone(g, by)
		end
		g.fortify.draw = function()
			sync(g)
		end
		g.rebuild.draw = g.fortify.draw
		g.model:SetAttribute("GateId", g.id)
		g.model:SetAttribute("GateName", g.name)
		table.insert(Gates.list, g)
		Gates.byId[g.id] = g
	end
end

function Gates.pads()
	local out = {}
	for _, g in Gates.list do
		table.insert(out, g.fortify)
		table.insert(out, g.rebuild)
	end
	return out
end

function Gates.reset()
	for _, g in Gates.list do
		g.level = 0
		g.broken = false
		g.rebuilds = 0
		table.clear(g.queue)
		g.max = maxFor(g)
		g.hp = g.max
		g.fortify.paid = 0
		g.fortify.cost = fortifyCost(g)
		g.rebuild.paid = 0
		g.rebuild.cost = g.data.rebuildPrice
		sync(g)
	end
end

-- Team size changed before wave 1: rescale max HP and heal to full.
function Gates.applyFactor(factor: number)
	Gates.factor = factor
	for _, g in Gates.list do
		g.max = maxFor(g)
		g.hp = g.max
		sync(g)
	end
end

local function release(g)
	for _, e in g.queue do
		if e.stopped == g.id then
			e.stopped = nil
		end
	end
	table.clear(g.queue)
end

function Gates.damage(g, amount: number)
	if g.broken or amount <= 0 then
		return
	end
	g.hp = math.max(0, g.hp - amount)
	Gates.onHit(g)
	if g.hp <= 0 then
		g.broken = true
		release(g)
		sync(g)
		Gates.onBroken(g)
	else
		sync(g)
	end
end

function Gates.fortify(g, by: Instance)
	g.repaired = g.level >= LEVELS
	if g.level < LEVELS then
		g.level += 1
		g.max = maxFor(g)
	end
	g.hp = g.max
	g.fortify.paid = 0
	g.fortify.cost = fortifyCost(g)
	sync(g)
	Gates.onFortified(g, by)
end

function Gates.rebuildDone(g, by: Instance)
	g.broken = false
	g.hp = g.max
	g.rebuilds += 1
	g.rebuild.paid = 0
	g.rebuild.cost = round10(g.rebuild.cost * GATE.rebuildGrowth)
	sync(g)
	Gates.onRebuilt(g, by)
end

-- Enemies.stopAt: the nearest standing gate ahead whose stop line this oni has not passed, on
-- its lane (m6-spec 5.2: a gate with no lane stops every lane; its queue mixes them in one set of rows).
-- Rows: the first 3 stop at gate.d - 2.5, the next 3 at gate.d - 5, up to 4 rows.
function Gates.stopAt(e, _step: number)
	local cfg = Config.GATE_STOP
	local best = nil
	for _, g in Gates.list do
		if not g.broken and (g.data.lane == nil or g.data.lane == e.lane) and e.d < g.d - cfg.distance + 1e-3 then
			if not best or g.d < best.d then
				best = g
			end
		end
	end
	do
		local g = best
		if g then
			for i = #g.queue, 1, -1 do
				if not g.queue[i].alive then
					table.remove(g.queue, i)
				end
			end
			local row = math.min(#g.queue // cfg.perRow, cfg.rows - 1)
			local stop = g.d - cfg.distance - row * cfg.rowDepth
			if e.d > stop then
				stop = e.d -- already between rows: stop where it is
			end
			return stop, function(oni)
				oni.stopped = g.id
				oni.gateTimer = 0
				table.insert(g.queue, oni)
			end
		end
	end
	return nil, nil
end

function Gates.onGateHit(e)
	local g = Gates.byId[e.stopped]
	if not g or g.broken then
		e.stopped = nil
		return
	end
	Gates.damage(g, e.def.gateHit * (e.gateHitMult or 1))
end

Enemies.stopAt = Gates.stopAt
Enemies.onGateHit = Gates.onGateHit
Enemies.gatesOnLane = function(e): { number }
	local out = {}
	for _, g in Gates.list do
		if not g.broken and (g.data.lane == nil or g.data.lane == e.lane) then
			table.insert(out, g.d)
		end
	end
	return out
end

-- Roster helper for toasts.
function Gates.who(by: Instance?): string
	return if by then Roster.name(by) else "Someone"
end

Gates.Economy = Economy
return Gates
