-- Gates in the path (m2-spec §8, gate-system-spec). Oni stop at a standing gate in rows and hit it
-- until it breaks. Fortify adds max HP and heals (a repair only, after level 5). A broken gate is
-- rebuilt. Two modes (Config.GATES.mode, read when a map is set up): "preset" uses the map file's
-- gates; "placed" starts empty and players put their own on the road (Match/GateRequests).
-- Gate model attributes for the client: GateId, GateName, Hp, Max, NextMax, Level, Broken, Price,
-- RebuildPrice, Repair; placed gates also Owner (UserId), OwnerName, GateRow, Element, Rarity, D,
-- Lanes, Raising, Refund, Grade, Stars and Power. What the powers do: Match/GatePowers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GateProgress = require(ReplicatedStorage.Shared.GateProgress)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local Enemies = require(script.Parent.Enemies)
local Economy = require(script.Parent.Economy)
local Roster = require(script.Parent.Roster)

local G = Config.GATES

local Gates = {}
Gates.list = {}
Gates.byId = {}
Gates.onHit = function(_g) end
Gates.onBroken = function(_g) end
Gates.onRebuilt = function(_g, _by: Instance) end
Gates.onFortified = function(_g, _by: Instance) end
Gates.onPlaced = function(_g, _by: Instance) end
Gates.onRecalled = function(_g, _by: Instance) end
Gates.factor = 1 -- preset: the oni count factor. Placed: teamHp
Gates.banner = 1 -- the War Banner's Stout Gates (m7-spec 5.4), on top of the team scale
Gates.placed = false
Gates.lanes = {} -- the built lanes of the map in play
Gates.teamSize = 1
-- Builds a placed gate's model, unparented: (pos, dir, row) -> { model, show(g) }. Set by Start.
Gates.build = nil :: any
-- Set by GatePowers: the powers. These defaults are a plain gate.
Gates.hitAmount = function(_g, _e, amount: number): number
	return amount
end
Gates.onStruck = function(_g, _e) end
Gates.onBreaking = function(_g) end
Gates.onChanged = function() end -- a gate was placed, removed, broken, rebuilt or levelled
Gates.onPower = function(_g, _kind: string) end -- Flare or Gust fired (the client's effect)
-- Set by Progression: the player's own posts, rack and lifetime counts.
Gates.ownPosts = function(_e: Instance): number
	return G.posts
end
Gates.rackOf = function(_e: Instance): { any }
	return { { uid = "g1", gateId = GateRoster.STARTER, grade = 1, stars = 0 }, false, false }
end
Gates.stat = function(_e: Instance, _id: string) end

local LEVELS = 5 -- set from the map or Config in Gates.setup
local GATE = G.fortify -- levels and growth
local folder: Instance -- workspace.Match.Gates
local nextId = 0 -- placed gate ids: never reused while the server lives
local freeUsed: { [number]: boolean } = {} -- [userId]: the free gate of this match is spent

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

local function maxAt(g, level: number): number
	return math.floor((g.data.startHp + level * g.data.fortifyAdd) * (g.mult or 1) * Gates.factor * Gates.banner + 0.5)
end

-- What recall pays the owner now (4.3). During the start vote it is everything they paid.
function Gates.refundFor(g): number
	if workspace:GetAttribute("MatchState") == "Vote" then
		return g.payments[g.owner] or 0
	end
	if g.broken or g.max <= 0 then
		return 0
	end
	return math.floor(G.refund * (g.placePaid + g.fortifyPaid) * g.hp / g.max / 10) * 10
end

local function sync(g)
	local m = g.model
	m:SetAttribute("Hp", g.hp)
	m:SetAttribute("Max", g.max)
	m:SetAttribute("Level", g.level)
	m:SetAttribute("Broken", g.broken)
	m:SetAttribute("Repair", g.level >= LEVELS)
	m:SetAttribute("Price", g.fortify.cost)
	m:SetAttribute("RebuildPrice", g.rebuild.cost)
	m:SetAttribute("NextMax", maxAt(g, math.min(g.level + 1, LEVELS)))
	if g.owner then
		m:SetAttribute("Raising", g.raiseUntil ~= nil)
		m:SetAttribute("Refund", Gates.refundFor(g))
		m:SetAttribute("Power", GateRoster.describe(g.row, g.level))
	end
	g.view.show(g)
end

local function fortifyCost(g): number
	return g.fortifyPrices[math.min(g.level + 1, LEVELS)]
end

-- A gate record. data: { startHp, fortifyAdd, fortifyPrice, rebuildPrice }. view: { model, show(g) }.
local function record(id: string, name: string, data: any, d: number, lanes: any, view: any)
	local g = {
		id = id,
		name = name,
		d = d,
		lanes = lanes, -- { [laneId] = true }, nil: every lane
		data = data,
		level = 0,
		hp = 0,
		max = 0,
		broken = false,
		queue = {},
		rebuilds = 0,
		fortifyPrices = prices(data.fortifyPrice, GATE.fortifyGrowth or GATE.growth, LEVELS),
		view = view,
		model = view.model,
		lastHitFx = 0,
	}
	g.fortify = { cost = 0 } -- price of the next fortify (or repair)
	g.rebuild = { cost = data.rebuildPrice }
	g.model:SetAttribute("GateId", id)
	g.model:SetAttribute("GateName", name)
	return g
end

local function fresh(g)
	g.level = 0
	g.broken = false
	g.rebuilds = 0
	table.clear(g.queue)
	g.max = maxAt(g, 0)
	g.hp = g.max
	g.fortify.cost = fortifyCost(g)
	g.rebuild.cost = g.data.rebuildPrice
	sync(g)
end

local function add(g)
	table.insert(Gates.list, g)
	Gates.byId[g.id] = g
end

-- m: Map.build's result ({ lanes, gateViews, gateFolder }).
function Gates.setup(m: any, mapData: any)
	table.clear(Gates.list)
	table.clear(Gates.byId)
	table.clear(freeUsed)
	Gates.placed = G.mode == "placed"
	workspace:SetAttribute("GateMode", G.mode) -- the client shows the GATE button when "placed"
	Gates.lanes = m.lanes
	folder = m.gateFolder
	if Gates.placed then
		GATE, LEVELS = G.fortify, G.fortify.levels
		return
	end
	GATE, LEVELS = mapData.gate, mapData.gate.levels
	for i, data in mapData.gates do
		local lanes = if data.lane then { [data.lane] = true } else nil
		add(record(data.id, data.name, data, data.d, lanes, m.gateViews[i]))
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

function Gates.remove(g)
	release(g)
	g.model:Destroy()
	table.remove(Gates.list, table.find(Gates.list, g))
	Gates.byId[g.id] = nil
	Gates.onChanged()
end

-- A new match: preset gates stand again; placed gates are gone and the free gate is back.
function Gates.reset()
	table.clear(freeUsed)
	if Gates.placed then
		for i = #Gates.list, 1, -1 do
			Gates.remove(Gates.list[i])
		end
		return
	end
	for _, g in Gates.list do
		fresh(g)
	end
end

-- Team size changed before wave 1: rescale max HP and heal to full.
function Gates.applyFactor(factor: number)
	Gates.factor = factor
	for _, g in Gates.list do
		g.max = maxAt(g, g.level)
		g.hp = g.max
		sync(g)
	end
end

-- The War Banner settles before wave 1: rescale and heal, like a team size change.
function Gates.applyBanner(mult: number)
	if Gates.banner ~= mult then
		Gates.banner = mult
		Gates.applyFactor(Gates.factor)
	end
end

-- Recall refunds move with the match state (full during the vote).
function Gates.resync()
	for _, g in Gates.list do
		sync(g)
	end
end

-- ── Placed gates ───────────────────────────────────────────────────────────

-- Was this id ever handed out? A gate already recalled is not a forged request.
function Gates.issued(id: string): boolean
	local n = tonumber(string.match(id, "^g(%d+)$"))
	return n ~= nil and n >= 1 and n <= nextId
end

-- Gates of a user on the road: standing, raising or broken.
function Gates.owned(userId: number): number
	local n = 0
	for _, g in Gates.list do
		if g.owner == userId then
			n += 1
		end
	end
	return n
end

function Gates.postsFor(e: Instance): number
	return math.min(Gates.ownPosts(e), G.share[math.clamp(Gates.teamSize, 1, #G.share)])
end

function Gates.freeFor(e: Instance): boolean
	return not freeUsed[Roster.userId(e)]
end

-- What the client's button reads: GatePosts and FreeGate on the player or bot.
function Gates.publish(e: Instance)
	e:SetAttribute("GatePosts", Gates.postsFor(e))
	e:SetAttribute("FreeGate", Gates.freeFor(e))
end

-- The caller has checked the spot, posts and coins and taken `cost` from the bank.
function Gates.place(by: Instance, spot: any, row: any, cost: number, raising: boolean, own: any?)
	local uid = Roster.userId(by)
	nextId += 1
	local data = { startHp = row.hp, fortifyAdd = row.add, fortifyPrice = row.fortify, rebuildPrice = row.rebuild }
	local view = Gates.build(spot.pos, spot.dir, row)
	local g = record(`g{nextId}`, row.name, data, spot.d, spot.lanes, view)
	g.pos = spot.pos
	g.row = row
	g.grade = own and own.grade or 1
	g.stars = own and own.stars or 0
	g.mult = GateProgress.hpMult(g.grade, g.stars)
	g.owner = uid
	g.ownerName = Roster.name(by)
	g.free = not freeUsed[uid]
	g.placePaid = cost
	g.fortifyPaid = 0
	g.payments = { [uid] = cost } -- [userId] = coins, for a full refund during the vote
	g.raiseUntil = if raising then Enemies.time + G.raiseSeconds else nil
	freeUsed[uid] = true

	local m = g.model
	m:SetAttribute("Owner", uid)
	m:SetAttribute("OwnerName", g.ownerName)
	m:SetAttribute("GateRow", row.id)
	m:SetAttribute("Element", row.element)
	m:SetAttribute("Rarity", row.rarity)
	m:SetAttribute("D", spot.d)
	m:SetAttribute("Grade", g.grade)
	m:SetAttribute("Stars", g.stars)
	local ids = {}
	for id in spot.lanes do
		table.insert(ids, id)
	end
	table.sort(ids)
	m:SetAttribute("Lanes", table.concat(ids, ","))
	g.max = maxAt(g, 0)
	g.hp = g.max
	g.fortify.cost = fortifyCost(g)
	add(g)
	sync(g)
	m.Parent = folder
	Gates.publish(by)
	Gates.onChanged()
	Gates.onPlaced(g, by)
	return g
end

-- A late joiner lowered the share during the vote: the newest gates of anyone over their posts
-- come back at full refund (4.2). Returns { [userId] = coins }.
function Gates.trim(entries: { Instance }): { [number]: number }
	local refunds = {}
	if workspace:GetAttribute("MatchState") ~= "Vote" then
		return refunds
	end
	for _, e in entries do
		local uid = Roster.userId(e)
		local over = Gates.owned(uid) - Gates.postsFor(e)
		for i = #Gates.list, 1, -1 do
			if over <= 0 then
				break
			end
			local g = Gates.list[i]
			if g.owner == uid then
				for who, n in Gates.recall(g, e) do
					refunds[who] = (refunds[who] or 0) + n
				end
				over -= 1
			end
		end
	end
	return refunds
end

-- Takes the gate off the road. Returns { [userId] = coins } to hand back.
function Gates.recall(g, by: Instance): { [number]: number }
	local refunds
	if workspace:GetAttribute("MatchState") == "Vote" then
		refunds = table.clone(g.payments)
		if g.free then
			freeUsed[g.owner] = nil
		end
	else
		refunds = { [g.owner] = Gates.refundFor(g) }
	end
	Gates.remove(g)
	Gates.publish(by)
	Gates.onRecalled(g, by)
	return refunds
end

-- Ends a raise on the match clock.
function Gates.update()
	for _, g in Gates.list do
		if g.raiseUntil and Enemies.time >= g.raiseUntil then
			g.raiseUntil = nil
			sync(g)
			Gates.onChanged()
		end
	end
end

-- ── The match ──────────────────────────────────────────────────────────────

function Gates.damage(g, amount: number)
	if g.broken or g.raiseUntil or amount <= 0 then
		return
	end
	g.hp = math.max(0, g.hp - amount)
	g.lastHit = Enemies.time
	Gates.onHit(g)
	if g.hp <= 0 then
		g.broken = true
		Gates.onBreaking(g)
		release(g)
		sync(g)
		Gates.onChanged()
		Gates.onBroken(g)
	else
		sync(g)
	end
end

-- Mend: HP back, never above max.
function Gates.heal(g, amount: number)
	if g.broken or g.hp >= g.max then
		return
	end
	g.hp = math.min(g.max, g.hp + amount)
	sync(g)
end

function Gates.fortify(g, by: Instance)
	g.repaired = g.level >= LEVELS
	if g.level < LEVELS then
		g.level += 1
		g.max = maxAt(g, g.level)
	end
	g.hp = g.max
	g.fortify.cost = fortifyCost(g)
	sync(g)
	Gates.onChanged()
	Gates.onFortified(g, by)
end

function Gates.rebuildDone(g, by: Instance)
	g.broken = false
	g.hp = g.max
	g.rebuilds += 1
	g.rebuild.cost = round10(g.rebuild.cost * GATE.rebuildGrowth)
	sync(g)
	Gates.onChanged()
	Gates.onRebuilt(g, by)
end

local function holds(g, lane: string): boolean
	return g.lanes == nil or g.lanes[lane] == true
end

-- Enemies.stopAt: the nearest standing gate ahead whose stop line this oni has not passed, on
-- its lane (m6-spec 5.2: a gate on several lanes mixes them in one set of rows). A raising gate
-- stops nothing. Rows: the first 3 stop at gate.d - 2.5, the next 3 at gate.d - 5, up to 4 rows.
function Gates.stopAt(e, _step: number)
	local cfg = Config.GATE_STOP
	local best = nil
	for _, g in Gates.list do
		if not g.broken and not g.raiseUntil and holds(g, e.lane) and e.d < g.d - cfg.distance + 1e-3 then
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
	Gates.damage(g, Gates.hitAmount(g, e, e.def.gateHit * (e.gateHitMult or 1)))
	Gates.onStruck(g, e)
	if not e.alive then
		e.stopped = nil -- Thorns killed it: it swings no more
	end
end

Enemies.stopAt = Gates.stopAt
Enemies.onGateHit = Gates.onGateHit
Enemies.gatesOnLane = function(e): { number }
	local out = {}
	for _, g in Gates.list do
		if not g.broken and not g.raiseUntil and holds(g, e.lane) then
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
