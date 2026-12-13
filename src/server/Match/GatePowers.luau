-- What placed gates do besides stand (gate-system-spec 3.3): the element factor and Guard on each
-- hit, then Mend, Last Stand, Burn, Thorns, Flare, Slow, Soak, Pool, Gust, Net and Rally. All reuse
-- the oni effects the match already has; push back and net are the two new ones (Enemies).
-- Preset gates have no row, so none of this touches them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Enemies = require(script.Parent.Enemies)
local Gates = require(script.Parent.Gates)
local Towers = require(script.Parent.Towers)

local TICK = 0.25
local SOAK_HOLD = 0.6 -- s, refreshed every tick while the oni stays at the gate

local GatePowers = {}
local pools: { any } = {} -- a broken Stillwater Gate's slow, left on the road for a while
local since = 0

local function powerOf(g): { [string]: any }?
	return if g.row then GateRoster.power(g.row, g.level) else nil
end

local function standing(g): boolean
	return not g.broken and not g.raiseUntil
end

-- The queue's living oni, copied: a power may kill or push them while we walk the list.
local function queued(g): { any }
	local out = {}
	for _, e in g.queue do
		if e.alive and e.stopped == g.id then
			table.insert(out, e)
		end
	end
	return out
end

-- What one oni hit takes off this gate: the element rule first, then Guard. Oni of the opposite
-- element hit harder, oni of the gate's own element softer (EL-1). A hit never goes below 1.
function Gates.hitAmount(g, e, amount: number): number
	local p = powerOf(g)
	if not p then
		return amount
	end
	amount *= Elements.multiplier(e.element, g.row.element) -- the oni is the attacker
	return math.max(1, math.floor(amount + 0.5) - (p.guard or 0))
end

-- After a hit: what the gate does to the oni that struck it.
function Gates.onStruck(g, e)
	local p = powerOf(g)
	if not p then
		return
	end
	if p.burn and e.alive then
		local el = g.row.element
		Enemies.applyBurn(e, p.burn * Config.BURN_TICK * Elements.multiplier(el, e.element), p.burnTime, nil, el, Elements.matchup(el, e.element))
	end
	if p.thorns and e.alive then
		local el = g.row.element
		Enemies.damage(e, Elements.damage(p.thorns, el, e.element), Elements.matchup(el, e.element), el, nil)
	end
end

-- Called before the queue is released.
function Gates.onBreaking(g)
	local p = powerOf(g)
	if not p then
		return
	end
	if p.lastStand then
		for _, e in queued(g) do
			Enemies.applyStun(e, p.lastStand)
		end
	end
	if p.pool then
		table.insert(pools, { d = g.d, lanes = g.lanes, slow = p.slow, linger = p.slowLinger, range = p.slowRange, untilT = Enemies.time + p.pool })
	end
end

-- Rally comes from the gate's spot and does not stack: Towers keeps the best aura.
function Towers.gateRally(t): number
	local best = 0
	for _, g in Gates.list do
		local p = standing(g) and powerOf(g)
		if p and p.rally and g.pos then
			local flat = Vector3.new(g.pos.X - t.pos.X, 0, g.pos.Z - t.pos.Z)
			if flat.Magnitude <= p.rallyRange then
				best = math.max(best, p.rally)
			end
		end
	end
	return best
end

function Gates.onChanged()
	Towers.recomputeRally()
end

-- A Tobi about to leap a standing Net Gate: where it stops, for how long, and the gate's id.
function Enemies.netAt(e, step: number): (number?, number?, string?)
	for _, g in Gates.list do
		local p = standing(g) and powerOf(g)
		if p and p.net and (g.lanes == nil or g.lanes[e.lane]) and not (e.netted and e.netted[g.id]) then
			local line = g.d - Enemies.LEAP_BEFORE
			if e.d <= line and e.d + step >= line then
				return line, p.net, g.id
			end
		end
	end
	return nil, nil, nil
end

function Enemies.netHolds(gateId: string): boolean
	local g = Gates.byId[gateId]
	return g ~= nil and standing(g)
end

local function slowZone(d: number, lanes: any, strength: number, linger: number, range: number)
	for _, e in Enemies.list do
		if e.alive and (lanes == nil or lanes[e.lane]) and e.d >= d - range and e.d <= d then
			Enemies.applySlow(e, strength, linger)
		end
	end
end

-- Pushed oni leave the queue and walk back in, never behind the last row's line.
local function gust(g, p)
	local front = {}
	for i, e in queued(g) do
		if not p.everyRow and i > Config.GATE_STOP.perRow then
			break
		end
		table.insert(front, e)
	end
	local floor = g.d - Config.GATE_STOP.distance - (Config.GATE_STOP.rows - 1) * Config.GATE_STOP.rowDepth
	for _, e in front do
		Enemies.push(e, p.push, floor)
		local at = table.find(g.queue, e)
		if at then
			table.remove(g.queue, at)
		end
	end
	return #front
end

local function mend(g, p, dt: number)
	if g.hp >= g.max or Enemies.time - (g.lastHit or 0) < p.mendDelay then
		g.mendBank = 0
		return
	end
	g.mendBank = (g.mendBank or 0) + p.mend * dt
	local whole = math.floor(g.mendBank)
	if whole > 0 then
		g.mendBank -= whole
		Gates.heal(g, whole)
	end
end

function GatePowers.update(dt: number)
	since += dt
	local tick = since >= TICK
	if tick then
		since = 0
		for i = #pools, 1, -1 do
			local z = pools[i]
			if Enemies.time >= z.untilT then
				table.remove(pools, i)
			else
				slowZone(z.d, z.lanes, z.slow, z.linger, z.range)
			end
		end
	end
	for _, g in Gates.list do
		local p = standing(g) and powerOf(g)
		if not p then
			continue
		end
		if p.mend then
			mend(g, p, dt)
		end
		if tick and p.slow then
			slowZone(g.d, g.lanes, p.slow, p.slowLinger, p.slowRange)
		end
		if tick and p.soak then
			for _, e in queued(g) do
				Enemies.applySoak(e, p.soak, SOAK_HOLD)
			end
		end
		if p.flare then
			g.flareAt = g.flareAt or Enemies.time + p.flareEvery
			if Enemies.time >= g.flareAt then
				local list = queued(g)
				if #list > 0 then
					for _, e in list do
						local el = g.row.element
						Enemies.damage(e, Elements.damage(p.flare, el, e.element), Elements.matchup(el, e.element), el, nil)
					end
					g.flareAt = Enemies.time + p.flareEvery
					Gates.onPower(g, "flare")
				end
			end
		end
		if p.gust then
			g.gustAt = g.gustAt or Enemies.time + p.gust
			if Enemies.time >= g.gustAt and gust(g, p) > 0 then
				g.gustAt = Enemies.time + p.gust
				Gates.onPower(g, "gust")
			end
		end
	end
end

function GatePowers.reset()
	table.clear(pools)
	since = 0
end

return GatePowers
