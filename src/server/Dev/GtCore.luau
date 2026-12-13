-- Placed gates, slice 1 (gate-system-spec 14, GT-1 to GT-16). Studio only.
--   D:Invoke("run", "gt_core")
--   D:Invoke("gate", "spot", x, z)        D:Invoke("gate", "place", x, z [, slot, player])
--   D:Invoke("gate", "act", id, action [, player])
--   D:Invoke("gate", "list")              D:Invoke("gate", "legal" [, lane])
--   D:Invoke("gatemode", "preset" | "placed")
-- The player places through the same guarded handlers the remotes use.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GateRules = require(ReplicatedStorage.Shared.GateRules)
local Road = require(ReplicatedStorage.Shared.Road)
local Checks = require(script.Parent.Checks)
local Match = script.Parent.Parent.Match
local Gates = require(Match.Gates)
local Enemies = require(Match.Enemies)
local Guard = require(Match.Guard)
local Debug = require(Match.Debug)

local line = Checks.line
local H = Checks.helpers
local A = Checks.api
local G = Config.GATES
local api, checks = {}, {}

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function lane(i: number?)
	return Gates.lanes[i or 1]
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function mapTo(id: string)
	Checks.context().loadMap(id)
	A.newMatch()
end

local function waitFor(fn: () -> boolean, gameSeconds: number): boolean
	return H.waitFor(fn, H.realTime(gameSeconds))
end

-- Places at d on lane i through the PlaceGate handler. Returns ok, code, gate.
local function place(d: number, i: number?, who: Instance?): (boolean, string?, any)
	local pos = Road.pose(lane(i), d)
	local ok, code, _, id = Debug.call(who or me(), "PlaceGate", 1, pos)
	return ok, code, if ok then Gates.byId[id] else nil
end

local function act(g: any, action: string, who: Instance?): (boolean, string?)
	local ok, code = Debug.call(who or me(), "GateAction", g.id, action)
	return ok, code
end

-- The stop distance an oni at `d` on lane `id` is given now (nil: it walks on).
local function stopFor(id: string, d: number): number?
	local stop = Gates.stopAt({ lane = id, d = d }, 0)
	return stop
end

function api.gate_spot(x: number, z: number)
	local code, spot = GateRules.spot(Gates.lanes, Vector3.new(x, 0, z), Gates.list)
	return { code = code, lane = spot and spot.lane.id, d = spot and spot.d, x = spot and spot.pos.X, z = spot and spot.pos.Z }
end

function api.gate_place(x: number, z: number, slot: number?, name: string?)
	local p = assert(Checks.player(name), "no player")
	local y = workspace:GetAttribute("GroundY") or 0
	local ok, code, text, id = Debug.call(p, "PlaceGate", slot or 1, Vector3.new(x, y, z))
	return { ok = ok, code = code, text = text, gate = id, coins = H.coins(p) }
end

function api.gate_list()
	local out = {}
	for _, g in Gates.list do
		table.insert(out, { id = g.id, name = g.name, d = g.d, hp = g.hp, max = g.max, level = g.level, broken = g.broken, owner = g.owner, raising = g.raiseUntil ~= nil, refund = g.owner and Gates.refundFor(g) })
	end
	return out
end

function api.gate_legal(laneId: string?)
	local out = {}
	for _, l in Gates.lanes do
		if not laneId or l.id == laneId then
			out[l.id] = GateRules.legal(Gates.lanes, l)
		end
	end
	return out
end

function api.gatemode(mode: string)
	assert(mode == "preset" or mode == "placed", "preset or placed")
	Config.GATES.mode = mode
	A.newMatch()
	return mode
end

-- GT-1 to GT-6, GT-8: the rules on map 1.
function checks.gt_snap()
	mapTo("crow_pine_pass")
	local out = {}
	local l = lane()

	local code, spot = GateRules.spot(Gates.lanes, Road.beside(l, 80, 1, 6), {})
	local pos, dir = Road.pose(l, 80)
	table.insert(out, line(code == nil and spot.d == 80 and flat(spot.pos, pos) < 0.01 and (spot.dir - dir).Magnitude < 1e-3, "gt/1 snap", `{code or "ok"} d {spot and spot.d}`))

	local far
	for x = -70, 50, 2 do
		for z = -100, 40, 2 do
			local off = Road.nearest(l, Vector3.new(x, 0, z))
			if not far and off > 20 then
				far = Vector3.new(x, 0, z)
			end
		end
	end
	local farCode = far and GateRules.spot(Gates.lanes, far, {})
	table.insert(out, line(farCode == "FAR", "gt/2 far", `{farCode or "ok"}`))

	local function codeAt(d: number, gates: any?): string
		local c = GateRules.check(Gates.lanes, l, d, gates or {})
		return c or "ok"
	end
	local a, b, c, e = codeAt(10), codeAt(l.total - 6), codeAt(G.portalClear), codeAt(l.total - G.shrineClear)
	table.insert(out, line(a == "PORTAL" and b == "SHRINE" and c == "ok" and e == "ok", "gt/3 portal and shrine", `10 {a}, total-6 {b}, 16 {c}, total-12 {e}`))

	local loop = `101 {codeAt(101)}, 189 {codeAt(189)}, 80 {codeAt(80)}, 150 {codeAt(150)}, 215 {codeAt(215)}`
	A.coins(1000)
	local _, _, gate = place(150)
	local near, past = stopFor(l.id, 60), stopFor(l.id, 140)
	local want = 150 - Config.GATE_STOP.distance
	table.insert(out, line(loop == "101 CROSSING, 189 CROSSING, 80 ok, 150 ok, 215 ok" and gate ~= nil and near == want and past == want, "gt/4 loop",
		`{loop}; an oni at d 60 stops at {near}, at 140 at {past}`))

	A.newMatch()
	A.coins(1000)
	place(80)
	local at90, at96 = codeAt(90, Gates.list), codeAt(96, Gates.list)
	table.insert(out, line(at90 == "TOO_CLOSE" and at96 == "ok", "gt/6 spacing", `90 {at90}, 96 {at96}`))
	return out
end

-- GT-8 on every lane of every map, GT-5 and GT-7.
function checks.gt_maps()
	local out = {}
	for _, id in { "crow_pine_pass", "bamboo_marsh", "ember_pass" } do
		mapTo(id)
		for _, l in Gates.lanes do
			local stretches = GateRules.legal(Gates.lanes, l)
			local fine, text = true, {}
			for _, s in stretches do
				table.insert(text, `{s[1]}-{s[2]}`)
				fine = fine and s[2] - s[1] >= 10
				for d = s[1], s[2] do
					fine = fine and GateRules.spot(Gates.lanes, (Road.pose(l, d)), {}) == nil
				end
				if s[2] < math.floor(l.total) then
					fine = fine and GateRules.check(Gates.lanes, l, s[2] + 1, {}) ~= nil
				end
			end
			table.insert(out, line(fine and #stretches > 0, `gt/8 legal {id} {l.id}`, table.concat(text, " ")))
		end
	end

	-- Ember Pass is loaded: the tail holds both lanes, a branch one.
	mapTo("ember_pass")
	A.coins(1000)
	local west, east = Gates.lanes[1], Gates.lanes[2]
	local _, _, tail = place(150)
	local both = tail ~= nil and tail.lanes[west.id] and tail.lanes[east.id]
	local sw, se = stopFor(west.id, 130), stopFor(east.id, 130)
	local _, _, branch = place(60)
	local one = branch ~= nil and branch.lanes[west.id] == true and branch.lanes[east.id] == nil
	local walks = stopFor(east.id, 40)
	local fork = GateRules.check(Gates.lanes, west, 112, {}) or "ok"
	table.insert(out, line(both and sw == se and sw == 150 - Config.GATE_STOP.distance and one and walks == sw and fork == "CROSSING", "gt/5 merge",
		`tail both {both}, stops {sw} {se}; branch one lane {one}, east oni at 40 stops at {walks}; 112 {fork}`))

	mapTo("bamboo_marsh")
	A.coins(1000)
	local _, code, hair = place(110)
	local ok = hair ~= nil
	local worst = 0
	if ok then
		local list = {}
		for i = 1, 12 do
			table.insert(list, Debug.spawn("gaki", "Fire", 100, 100 - i * 0.3))
		end
		ok = waitFor(function()
			for _, e in list do
				if not e.stopped then
					return false
				end
			end
			return true
		end, 8)
		task.wait(0.3)
		for _, e in list do
			local off = Road.nearest(lane(), e.model:GetPivot().Position)
			worst = math.max(worst, off)
		end
		Debug.killAll()
	end
	table.insert(out, line(ok and worst <= 3.5, "gt/7 bend", `{code or "placed"}, 12 queued {ok}, worst {string.format("%.1f", worst)} studs off the lane`))
	mapTo("crow_pine_pass")
	return out
end

-- GT-9 to GT-14: posts, price, the queue, fortify, recall and the raise.
function checks.gt_play_rules()
	mapTo("crow_pine_pass")
	local p = me()
	local out = {}
	local l = lane()

	A.coins(650)
	local ok1 = place(80)
	local free = H.coins(p) == 650 and p:GetAttribute("FreeGate") == false
	local ok2 = place(150)
	local paid = H.coins(p)
	local ok3, code3 = place(220)
	table.insert(out, line(ok1 and free and ok2 and paid == 500 and not ok3 and code3 == "NO_POSTS", "gt/9 free then paid", `free {free}, then {paid} coins, third {code3}`))

	A.newMatch()
	local _, _, g = place(150)
	local gaki = Debug.spawn("gaki", "Fire", 100, 140)
	local stopped = waitFor(function()
		return gaki.stopped == g.id
	end, 6)
	local at, hp = gaki.d, g.hp
	local hit = waitFor(function()
		return g.hp < hp
	end, 4)
	Debug.damageGate(g.id, 1e6)
	local walked = waitFor(function()
		return gaki.d > 152
	end, 6)
	Debug.killAll()
	A.coins(1000)
	local rebuilt = act(g, "rebuild")
	table.insert(out, line(stopped and at == 147.5 and hit and walked and rebuilt and g.hp == g.max and g.rebuild.cost == 380, "gt/10 stop and break",
		`stopped {stopped} at {at}, hit {hit}, walked on {walked}, rebuilt {g.hp}/{g.max}, next {g.rebuild.cost}`))

	A.newMatch()
	A.coins(1e5)
	local _, _, f = place(150)
	local paidSteps = {}
	for _ = 1, 5 do
		local before = H.coins(p)
		act(f, "fortify")
		table.insert(paidSteps, before - H.coins(p))
	end
	local sixth = f.model:GetAttribute("Repair") == true
	local steps = table.concat(paidSteps, " ")
	table.insert(out, line(steps == "250 350 490 690 970" and f.max == 800 and sixth, "gt/11 fortify ladder", `{steps}, max {f.max}, then repair {sixth}`))

	A.newMatch()
	A.coins(1000)
	local _, _, v = place(150)
	act(v, "fortify")
	act(v, "recall")
	local back = H.coins(p) == 1000 and p:GetAttribute("FreeGate") == true and #Gates.list == 0
	-- In a wave: a paid gate with 250 of fortify at half HP pays half of half of 400.
	place(80) -- the free one
	A.skipBuild()
	A.coins(1000)
	local _, _, w = place(150)
	waitFor(function()
		return w.raiseUntil == nil
	end, 4)
	act(w, "fortify")
	Debug.damageGate(w.id, w.max / 2)
	local bank = H.coins(p)
	act(w, "recall")
	local refund = H.coins(p) - bank
	local _, _, x = place(150)
	waitFor(function()
		return x.raiseUntil == nil
	end, 4)
	Debug.damageGate(x.id, 1e6)
	local posts = Gates.owned(p.UserId)
	bank = H.coins(p)
	act(x, "recall")
	table.insert(out, line(back and refund == 100 and H.coins(p) == bank and Gates.owned(p.UserId) == posts - 1, "gt/12 recall",
		`vote full {back}, wave {refund}, broken {H.coins(p) - bank}, posts {posts} to {Gates.owned(p.UserId)}`))

	A.newMatch()
	A.skipBuild()
	A.coins(1000)
	local _, _, r = place(150)
	local raising = r.model:GetAttribute("Raising") == true
	local t0 = Enemies.time
	local early = Debug.spawn("gaki", "Fire", 100, 146)
	local through = waitFor(function()
		return early.d > 150
	end, 2.5) and early.stopped == nil
	waitFor(function()
		return r.raiseUntil == nil
	end, 4)
	local took = Enemies.time - t0
	local late = Debug.spawn("gaki", "Fire", 100, 146)
	local caught = waitFor(function()
		return late.stopped == r.id
	end, 3)
	table.insert(out, line(raising and through and math.abs(took - G.raiseSeconds) < 0.5 and caught, "gt/13 raise",
		`raising {raising}, early walks {through}, up after {string.format("%.2f", took)} s, late stops {caught}`))

	A.newMatch()
	A.coins(1000)
	local past = Debug.spawn("gaki", "Fire", 100, 149)
	place(150)
	local on = waitFor(function()
		return past.d > 152
	end, 3) and past.stopped == nil
	table.insert(out, line(on, "gt/14 oni past the line", `walks on {on}`))
	Debug.killAll()
	return out
end

-- GT-15 and GT-16: the preset way back, and requests the panels cannot build.
function checks.gt_forged()
	mapTo("crow_pine_pass")
	local p = me()
	local out = {}
	A.newMatch()
	A.coins(1000)
	local y = workspace:GetAttribute("GroundY") or 0
	local good = Road.pose(lane(), 150)
	local tries = {
		{ "BAD_SLOT", 0, good }, { "BAD_SLOT", 9, good }, { "BAD_ARGS", "1", good }, { "EMPTY_SLOT", 2, good },
		{ "BAD_ARGS", 1, Vector3.new(0 / 0, y, 0) }, { "OUT_OF_BOUNDS", 1, Vector3.new(5000, y, 0) },
	}
	local got = {}
	local all = true
	for _, t in tries do
		local ok, code = Debug.call(p, "PlaceGate", t[2], t[3])
		all = all and not ok and code == t[1]
		table.insert(got, code or "ACCEPTED")
	end
	local before = Guard.counts.RATE or 0
	for _ = 1, 30 do
		Debug.callRaw(p, "PlaceGate", 9, good)
	end
	local rated = (Guard.counts.RATE or 0) > before
	table.insert(out, line(all and rated and #Gates.list == 0 and H.coins(p) == 1000, "gt/16 forged places",
		`{table.concat(got, " ")}, rate {rated}, gates {#Gates.list}, coins {H.coins(p)}`))

	A.newMatch()
	local bot = Debug.addBot("Aki")
	Debug.setCoins(bot, 1000)
	local _, _, theirs = place(150, 1, bot)
	local ok, code = act(theirs, "recall")
	table.insert(out, line(not ok and code == "NOT_OWNER" and Gates.byId[theirs.id] ~= nil, "gt/16 not your gate", `{code or "ACCEPTED"}`))
	Debug.removeBot(bot)
	A.skipBuild()
	Debug.finish("Won")
	local okWon, codeWon = Debug.call(p, "PlaceGate", 1, good)
	table.insert(out, line(not okWon and codeWon == "BAD_STATE", "gt/16 after the match", `{codeWon or "ACCEPTED"}`))

	Config.GATES.mode = "preset"
	A.newMatch()
	local okP, codeP = Debug.call(p, "PlaceGate", 1, good)
	table.insert(out, line(not okP and codeP == "BAD_STATE" and #Gates.list > 0, "gt/15 preset refuses", `{codeP or "ACCEPTED"}, {#Gates.list} preset gates`))
	for _, l in H.gates() do
		table.insert(out, l)
	end
	Config.GATES.mode = "placed"
	A.newMatch()
	return out
end

-- "gt_core" is the four above in one.
function checks.gt_core()
	local out = {}
	for _, name in { "gt_snap", "gt_maps", "gt_play_rules", "gt_forged" } do
		local ok, lines = pcall(checks[name])
		for _, l in if ok then lines else { `FAIL {name}: error {lines}` } do
			table.insert(out, l)
		end
	end
	return out
end

return { api = api, checks = checks, order = { "gt_core" } }
