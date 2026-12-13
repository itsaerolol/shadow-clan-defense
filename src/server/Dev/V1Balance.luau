-- V1 balance (v1-balance-spec 3 and 7): the owner build. A first-timer: the squad spread along
-- the whole road, bought in turn, every fourth purchase a Tier 2 upgrade, never sold, gates only
-- when they need it, slow hands. It plays through the real remotes.
-- V2: a run counts only if m6gates/G8 passed in the same Play session and it prints gates > 0.
-- Long (not in the full suite): `start <name> 4`, then poll `report`. Each ends in a /rule line.
--   v1owner V-B1, V-B3   v1owner70 V-B2   v1careless V-B4   v1turned V-B10 (after v1owner)
--   v1bamboo V-B5        v1ember V-B6     v1ember1 V-B7     v1hard V-B8      v1hard2 V-B9
-- In the suite: v1income (V-B12, data only).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Core = ServerScriptService.Server.Core
local Save = require(Core.Save)
local Schema = require(Core.Profile.Schema)
local Match = ServerScriptService.Server.Match
local Debug = require(Match.Debug)
local Economy = require(Match.Economy)
local Config = require(ReplicatedStorage.Shared.Config)
local Oni = require(ReplicatedStorage.Shared.Oni)
local Template = require(Core.Profile.Template)
local Enemies = require(Match.Enemies)
local Gates = require(Match.Gates)
local Roster = require(Match.Roster)
local Towers = require(Match.Towers)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Units = require(ReplicatedStorage.Shared.Units)

local line = Checks.line
local api, checks = {}, {}

local STARTERS = { "kaen", "soyo", "iwao", "shizuku" }
local SPOTS, FIRST_D, END_GAP = 30, 14, 8
local WAIT_MIN, WAIT_MAX = 1.5, 4.0
local VOTE_AT = 20
-- Where along the road to try a spot: its own d first, then further and further from it, so
-- that water and dressing do not cost the bot a spot (A353).
local SHIFTS = { 0, 2, -2, 4, -4, 6, -6, 8, -8, 10, -10, 12, -12, 14, -14, 16, -16 }

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function length(points: { Vector3 }): number
	local sum = 0
	for i = 2, #points do
		sum += (flat(points[i]) - flat(points[i - 1])).Magnitude
	end
	return sum
end

local function at(points: { Vector3 }, d: number): (Vector3, Vector3)
	local acc = 0
	for i = 2, #points do
		local a, b = flat(points[i - 1]), flat(points[i])
		local seg = (b - a).Magnitude
		if d <= acc + seg or i == #points then
			return a + (b - a).Unit * (d - acc), (b - a).Unit
		end
		acc += seg
	end
	return flat(points[1]), Vector3.new(0, 0, 1)
end

-- The stretches to spread ninjas on: one lane is one stretch. Lanes that end on the same road
-- give one stretch per branch and one for the shared tail.
local function stretches(data): { { points: { Vector3 }, from: number, to: number } }
	local lanes = Maps.lanes(data)
	if #lanes == 1 then
		return { { points = lanes[1].points, from = FIRST_D, to = length(lanes[1].points) - END_GAP } }
	end
	local shared = 0
	while true do
		local ref = lanes[1].points[#lanes[1].points - shared]
		local same = ref ~= nil
		for _, l in lanes do
			local p = l.points[#l.points - shared]
			same = same and p ~= nil and (flat(p) - flat(ref)).Magnitude < 0.01
		end
		if not same then
			break
		end
		shared += 1
	end
	local first = lanes[1].points
	local tail = {}
	for i = #first - shared + 1, #first do
		table.insert(tail, first[i])
	end
	local tailLen = if #tail > 1 then length(tail) else 0
	local out = {}
	for _, l in lanes do
		table.insert(out, { points = l.points, from = FIRST_D, to = length(l.points) - tailLen })
	end
	if tailLen > END_GAP then
		table.insert(out, { points = tail, from = 0, to = tailLen - END_GAP })
	end
	return out
end

-- 1..n in "middle first, then the middle of each half" order.
local function middleOut(n: number): { number }
	local out, queue = {}, { { 1, n } }
	while #queue > 0 do
		local r = table.remove(queue, 1) :: any
		local lo, hi = r[1], r[2]
		if lo <= hi then
			local mid = (lo + hi) // 2
			table.insert(out, mid)
			table.insert(queue, { lo, mid - 1 })
			table.insert(queue, { mid + 1, hi })
		end
	end
	return out
end

-- Legal spots in buying order for one seed.
local function spotsFor(data, seed: number): { Vector3 }
	local rng = Random.new(seed)
	local parts = stretches(data)
	local total = 0
	for _, s in parts do
		total += math.max(0, s.to - s.from)
	end
	local y = workspace:GetAttribute("GroundY") or 0
	local lists, side = {}, 1
	local taken = {} -- every spot made so far: no two closer than ninjas may stand
	for _, s in parts do
		local n = math.max(1, math.floor(SPOTS * (s.to - s.from) / total + 0.5))
		local made = {}
		for i = 1, n do
			local d0 = s.from + (s.to - s.from) * (i - 0.5) / n + rng:NextNumber(-3, 3)
			local off0 = rng:NextNumber(6, 10)
			side = -side
			local found: Vector3? = nil
			for _, tryd in SHIFTS do
				local p, dir = at(s.points, math.clamp(d0 + tryd, s.from, s.to))
				local right = dir:Cross(Vector3.yAxis)
				for _, sd in { side, -side } do
					for _, off in { off0, 8, 6, 10 } do
						local pos = p + right * sd * off + Vector3.new(0, y, 0)
						if not found and Placement.check(data, pos, taken) then
							found = pos
						end
					end
				end
				if found then
					break
				end
			end
			if found then
				made[i] = found
				table.insert(taken, found)
			end
		end
		local ordered = {}
		for _, i in middleOut(n) do
			if made[i] then
				table.insert(ordered, made[i])
			end
		end
		table.insert(lists, ordered)
	end
	local out = {}
	for i = 1, SPOTS * 2 do
		for _, l in lists do
			if l[i] then
				table.insert(out, l[i])
			end
		end
	end
	return out
end

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function mine(e: Instance): { any }
	local out = {}
	for _, t in Towers.list do
		if t.ownerId == (e :: any).UserId then
			table.insert(out, t)
		end
	end
	table.sort(out, function(a, b)
		return a.id < b.id
	end)
	return out
end

local function moveTo(e: Instance, pos: Vector3?)
	local char = (e :: any).Character
	if char then
		local to = pos or Vector3.new(0, 0, 0)
		char:PivotTo(CFrame.new(to.X, (workspace:GetAttribute("GroundY") or 0) + 3, to.Z))
	end
end

-- Plays one match. opts: seed, spend (stop buying once this share of earnings is spent),
-- squad (ids in buying order), turn (start the buying order this many along), careless (V-B4:
-- five ninjas, no upgrades, no gate pay).
local function runOwner(mapId: string, difficulty: string, opts: any?)
	opts = opts or {}
	local seed = opts.seed or 1
	local squad: { string } = opts.squad or STARTERS
	local A = Checks.api
	A.scene("Match", mapId, difficulty)
	A.newMatch()
	local p = me()
	moveTo(p, Maps.data(mapId).spawn)
	local data = Maps.data(mapId)
	local spots = spotsFor(data, seed)
	local rng = Random.new(seed + 1000)
	local gates = #Gates.list
	local t0 = Enemies.time
	local nextAct = t0 + rng:NextNumber(WAIT_MIN, WAIT_MAX)
	local spent, turn, bought, used, full = 0, opts.turn or 0, 0, {}, {}
	local gateSpent = 0
	local fortified, breaks, wasBroken, firstBreak, shrineAt5 = {}, 0, {}, nil, nil
	local bossLeft = nil
	local startClock = nil
	local deadline = os.clock() + 25 * 60 / Checks.timeScale()

	-- The next spot in buying order where a ninja can still stand.
	local function freeSpot(): (number?, Vector3?)
		local others = {}
		for _, t in Towers.list do
			table.insert(others, t.pos)
		end
		for i, pos in spots do
			if not used[i] and Placement.check(data, pos, others) then
				return i, pos
			end
		end
		return nil, nil
	end
	local function placeOne(): boolean
		for k = 0, #squad - 1 do
			local id = squad[(turn + k) % #squad + 1]
			local def = Units.get(id) :: any
			if not full[id] and Economy.coins(p) >= def.cost then
				local i, pos = freeSpot()
				if i then
					local ok, code = Debug.call(p, "PlaceUnit", id, pos, 0)
					if ok then
						used[i] = true
						turn = (turn + k + 1) % #squad
						spent += def.cost
						return true
					end
					if code ~= "UNIT_CAP" and code ~= "TOTAL_CAP" and code ~= "FIELD_CAP" then
						return false
					end
					full[id] = true
				end
			end
		end
		return false
	end
	local function oldestTierOne(): any
		for _, t in mine(p) do
			if t.level == 1 then
				return t
			end
		end
		return nil
	end
	local function upgradeOne(): boolean
		local t = oldestTierOne()
		if not t then
			return false
		end
		local def = t.unit
		local cost = def.levels[2].cost
		if Economy.coins(p) < cost then
			return false
		end
		local ok = Debug.call(p, "UpgradeUnit", t.id)
		if ok then
			spent += cost
		end
		return ok
	end
	-- At the team limit it only upgrades (v1-balance-spec 3). The bot has as many spots as the
	-- limit, so no free spot counts too.
	local function atLimit(): boolean
		if #mine(p) >= Config.TEAM_LIMIT or #Towers.list >= Config.FIELD_LIMIT or freeSpot() == nil then
			return true
		end
		for _, id in squad do
			if not full[id] then
				return false
			end
		end
		return true
	end

	while os.clock() < deadline do
		local ds = Debug.state()
		local st = ds.state
		if st == "Won" or st == "Lost" then
			break
		end
		if st == "Wave" and not startClock then
			startClock = Enemies.time
		end
		for _, g in Gates.list do
			if g.broken and not wasBroken[g.id] then
				breaks += 1
				firstBreak = firstBreak or ds.wave
			end
			wasBroken[g.id] = g.broken
		end
		if ds.wave >= 6 and not shrineAt5 then
			shrineAt5 = ds.shrine.hp
		end
		bossLeft = nil
		for _, e in Enemies.list do
			if e.boss and e.alive then
				bossLeft = math.floor(e.hp + (e.shield or 0))
			end
		end
		if st == "Vote" and Enemies.time - t0 >= VOTE_AT and not p:GetAttribute("Voted") and workspace:GetAttribute("VoteKind") == "Start" then
			Debug.call(p, "Vote", "Start")
		end

		-- Gates come first: rebuild a broken one, fortify or repair each once under half HP.
		if Enemies.time >= nextAct then
			local paidGate = false
			for _, g in if opts.careless then {} else Gates.list do
				if paidGate then
					break
				end
				local action: string? = nil
				if g.broken and Economy.coins(p) >= g.rebuild.cost then
					action = "rebuild"
				elseif not g.broken and not fortified[g.id] and g.hp < g.max * 0.5 and Economy.coins(p) >= g.fortify.cost then
					action = if g.model:GetAttribute("Repair") then "repair" else "fortify"
				end
				if action then
					local cost = if action == "rebuild" then g.rebuild.cost else g.fortify.cost
					if A.gate(g.id, action, p).ok then
						paidGate = true
						if action ~= "rebuild" then
							fortified[g.id] = true
						end
						gateSpent += cost
					end
				end
			end
			if paidGate then
				nextAct = Enemies.time + rng:NextNumber(WAIT_MIN, WAIT_MAX)
			else
				local earned = spent + gateSpent + Economy.coins(p)
				if opts.careless and bought >= 5 then
					-- V-B4: nothing more to buy.
				elseif not opts.spend or spent + gateSpent < opts.spend * earned then
					local wantUpgrade = not opts.careless and (atLimit() or (bought % 4 == 3 and oldestTierOne() ~= nil))
					local did = if wantUpgrade then upgradeOne() else placeOne()
					if did then
						bought += 1
						nextAct = Enemies.time + rng:NextNumber(WAIT_MIN, WAIT_MAX)
					end
				end
			end
		end
		task.wait(0.1)
	end

	local ds = Debug.state()
	local placed, tier2 = 0, 0
	-- mix: ninjas placed per id. tierOne: damage and coins of the Tier 1 ninjas, per id (V-B10).
	local mix, tierOne, level = {}, {}, 1
	for _, t in mine(p) do
		placed += 1
		tier2 += if t.level >= 2 then 1 else 0
		level = t.ownerLevel
		mix[t.unit.id] = (mix[t.unit.id] or 0) + 1
		if t.level == 1 then
			local row = tierOne[t.unit.id] or { damage = 0, spent = 0 }
			row.damage += t.damage
			row.spent += t.spent
			tierOne[t.unit.id] = row
		end
	end
	local result = {
		state = ds.state, wave = ds.wave, shrine = ds.shrine.hp, shrineMax = ds.shrine.max,
		shrineAt5 = shrineAt5, breaks = breaks, firstBreak = firstBreak,
		minutes = if startClock then (Enemies.time - startClock) / 60 else 0,
		placed = placed, tier2 = tier2, coins = Economy.coins(p),
		bossLeft = if ds.state == "Lost" then bossLeft else nil, gates = gates,
		mix = mix, tierOne = tierOne, level = level,
	}
	moveTo(p, data.spawn)
	return result
end
api.runOwner = runOwner

local function summary(r): string
	local mix = {}
	for id, n in r.mix do
		table.insert(mix, `{id} {n}`)
	end
	table.sort(mix)
	return `gates {r.gates}; {r.state} at wave {r.wave}, shrine {r.shrine}/{r.shrineMax}`
		.. ` (after wave 5: {r.shrineAt5 or "not reached"}), gate breaks {r.breaks} (first {r.firstBreak or "none"}),`
		.. ` {string.format("%.1f", r.minutes)} min, {r.placed} ninjas ({r.tier2} at Tier 2; {table.concat(mix, ", ")}; Level {r.level}), coins left {r.coins}`
		.. `{if r.bossLeft then `, boss HP left {r.bossLeft}` else ""}`
end

-- 7: the squads (m6-spec 11.5). S2's "one Rare" is Sazanami (A242).
local SQUADS = {
	S0 = { ids = STARTERS, level = 1, stars = 0 },
	S1 = { ids = STARTERS, level = 5, stars = 0, weapon = 0 },
	S2 = { ids = { "kaen", "soyo", "iwao", "shizuku", "sazanami" }, level = 10, stars = 1, weapon = 2, charm = 2 },
}

-- Runs `fn` with the local player owning and holding `squad`, then puts the profile back.
local function withSquad(squadName: string, fn: (opts: any) -> ())
	local squad = SQUADS[squadName]
	local A = Checks.api
	A.scene("Lobby")
	local p = me()
	local prof = assert(Save.of(p), "no profile")
	local keep = {
		units = Schema.copy(prof.data.units), items = Schema.copy(prof.data.items),
		slots = table.clone(prof.data.loadout.slots), koban = prof.data.wallet.koban,
	}
	for _, x in prof.data.units.owned do
		x.gear = nil
	end
	prof.data.items.gear = {}
	for _, id in squad.ids do
		A.own(id, squad.level, squad.stars)
		for slot, gearId in { weapon = "iron_kunai", charm = "paper_charm" } do
			local plus = (squad :: any)[slot]
			if plus then
				local given = A.gear("give", gearId, plus)
				local worn = A.gear("equip", id, slot, given.uid)
				assert(worn.ok, `{gearId} on {id}: {worn.code}`)
			end
		end
	end
	local list = table.clone(squad.ids)
	while #list < 5 do
		table.insert(list, "-")
	end
	local r = A.squad("set", table.concat(list, ","))
	assert(r.ok, `squad: {r.code}`)
	local ok, err = pcall(fn, { squad = squad.ids })
	A.scene("Lobby")
	local prof2 = Save.of(p)
	if prof2 then
		prof2.data.units = keep.units
		prof2.data.items = keep.items
		prof2.data.loadout.slots = keep.slots
		prof2.data.wallet.koban = keep.koban
		Save.main:touch(prof2)
	end
	A.scene("Match")
	if not ok then
		error(err, 0)
	end
end

-- `n` seeds of one setup. `every(res)` is what each run must show on its own.
local function series(out: { string }, name: string, squadName: string, mapId: string, difficulty: string, extra: any, every: ((any) -> boolean)?): { any }
	local results = {}
	withSquad(squadName, function(base)
		for seed = 1, 5 do
			local opts = table.clone(base)
			opts.seed = seed
			for k, val in extra do
				opts[k] = val
			end
			-- Every seed is the squad as named: a match's XP does not carry to the next (A354).
			for _, id in SQUADS[squadName].ids do
				Checks.api.own(id, SQUADS[squadName].level, SQUADS[squadName].stars)
			end
			local res = runOwner(mapId, difficulty, opts)
			table.insert(results, res)
			table.insert(out, line(res.gates > 0 and (not every or every(res)), `{name}/seed {seed}`, summary(res)))
		end
	end)
	return results
end

local function count(results: { any }, fn: (any) -> boolean): number
	local n = 0
	for _, r in results do
		n += if fn(r) then 1 else 0
	end
	return n
end

local function won(r): boolean
	return r.state == "Won"
end

-- The verdict line. A run that did not finish, or saw no gates, fails the rule.
local function rule(out: { string }, name: string, results: { any }, pass: boolean, detail: string)
	local valid = #results == 5 and count(results, function(r)
		return r.gates > 0 and (r.state == "Won" or r.state == "Lost")
	end) == 5
	table.insert(out, line(valid and pass, `{name}/rule`, detail .. (if valid then "" else " (a run did not finish or saw no gates)")))
end

-- Lost before this wave.
local function lostBefore(r, wave: number): boolean
	return r.state ~= "Won" and r.wave < wave
end

local firstSet: { any }? = nil -- the last v1owner results, for v1turned

local function mapOne(name: string, difficulty: string, squadName: string, extra: any?, every: ((any) -> boolean)?)
	local out = {}
	local res = series(out, name, squadName, "crow_pine_pass", difficulty, extra or {}, every)
	return out, res, count(res, won)
end

-- V-B1 and V-B3: every run won with the shrine at 80% or more (16 of 20, 20 of 25); no shrine HP lost in waves 1 to
-- 5 and no gate break in waves 1 to 3.
function checks.v1owner()
	local function clean(r): boolean
		return won(r) and r.shrine >= 20
	end
	local function forgiving(r): boolean
		return r.shrineAt5 == r.shrineMax and (r.firstBreak == nil or r.firstBreak > 3)
	end
	local out, res, wins = mapOne("v1owner", "normal", "S0", nil, function(r)
		return clean(r) and forgiving(r)
	end)
	firstSet = res
	rule(out, "v1owner V-B1", res, count(res, clean) == 5, `{wins} of 5 won, {count(res, clean)} with shrine 20 of 25 or more (need 5)`)
	rule(out, "v1owner V-B3", res, count(res, forgiving) == 5, `{count(res, forgiving)} of 5 forgiving at the start (need 5)`)
	return out
end

-- V-B2: slow hands.
function checks.v1owner70()
	local out, res, wins = mapOne("v1owner70", "normal", "S0", { spend = 0.7 })
	rule(out, "v1owner70 V-B2", res, wins >= 4, `{wins} of 5 won (need 4)`)
	return out
end

-- V-B4: the careless build loses, on wave 8 or later.
function checks.v1careless()
	local function right(r): boolean
		return r.state == "Lost" and r.wave >= 8
	end
	local out, res = mapOne("v1careless", "normal", "S0", { careless = true }, right)
	rule(out, "v1careless V-B4", res, count(res, right) == 5, `{count(res, right)} of 5 lost on wave 8 or later (need 5)`)
	return out
end

-- V-B5
function checks.v1bamboo()
	local out = {}
	local function late(r): boolean
		return not lostBefore(r, 10)
	end
	local res = series(out, "v1bamboo", "S0", "bamboo_marsh", "normal", {}, late)
	local wins = count(res, won)
	local broke = count(res, function(r)
		return r.breaks > 0
	end)
	rule(out, "v1bamboo V-B5", res, wins >= 3 and broke >= 3 and count(res, late) == 5,
		`{wins} of 5 won (need 3), a gate broke in {broke} (need 3), {5 - count(res, late)} lost before wave 10 (need 0)`)
	return out
end

-- V-B6
function checks.v1ember()
	local out = {}
	local function late(r): boolean
		return not lostBefore(r, 8)
	end
	local res = series(out, "v1ember", "S0", "ember_pass", "normal", {}, late)
	local wins = count(res, won)
	rule(out, "v1ember V-B6", res, wins <= 3 and count(res, late) == 5,
		`{wins} of 5 won (need 3 or fewer), {5 - count(res, late)} lost before wave 8 (need 0)`)
	return out
end

-- V-B7
function checks.v1ember1()
	local out = {}
	local res = series(out, "v1ember1", "S1", "ember_pass", "normal", {})
	rule(out, "v1ember1 V-B7", res, count(res, won) >= 4, `{count(res, won)} of 5 won (need 4)`)
	return out
end

-- V-B8
function checks.v1hard()
	local out, res, wins = mapOne("v1hard", "hard", "S0")
	local clean = count(res, function(r)
		return won(r) and r.breaks == 0
	end)
	rule(out, "v1hard V-B8", res, wins <= 3 or clean == 0, `{wins} of 5 won, {clean} of them with no gate break (need 3 wins or fewer, or 0 clean)`)
	return out
end

-- V-B9
function checks.v1hard2()
	local out, res, wins = mapOne("v1hard2", "hard", "S2")
	rule(out, "v1hard2 V-B9", res, wins >= 4, `{wins} of 5 won (need 4)`)
	return out
end

-- V-B10: five more runs with the buying order turned by one, added to v1owner's five. Damage
-- per coin of the Tier 1 ninjas.
function checks.v1turned()
	local out = {}
	if not firstSet then
		for _, l in checks.v1owner() do
			table.insert(out, l)
		end
	end
	local turned = series(out, "v1turned", "S0", "crow_pine_pass", "normal", { turn = 1 })
	local sum = {}
	for _, set in { firstSet :: any, turned } do
		for _, r in set do
			for id, row in r.tierOne do
				local t = sum[id] or { damage = 0, spent = 0 }
				t.damage += row.damage
				t.spent += row.spent
				sum[id] = t
			end
		end
	end
	local per = {}
	for _, id in STARTERS do
		per[id] = if sum[id] then sum[id].damage / sum[id].spent else 0
	end
	local hi = math.max(per.kaen, per.soyo, per.iwao)
	local lo = math.min(per.kaen, per.soyo, per.iwao)
	local best = math.max(hi, per.shizuku)
	rule(out, "v1turned V-B10", turned, lo > 0 and hi / lo <= 1.3 and per.shizuku >= 0.5 * best,
		string.format("damage per coin, Tier 1: kaen %.1f, soyo %.1f, iwao %.1f, shizuku %.1f (the three within 1.3 times: %.2f; shizuku %.2f of the best, need 0.5)",
			per.kaen, per.soyo, per.iwao, per.shizuku, if lo > 0 then hi / lo else 0, if best > 0 then per.shizuku / best else 0))
	return out
end

-- V-B12 and V3, V4: every number of v1-balance-spec 4.1, read from shared.
local WANT_KILL = { gaki = 18, kakeri = 13, dozan = 78, tobi = 16, kanabo = 52 }
local WANT_BONUS = {
	crow_pine_pass = "80,90,105,115,130,195,155,170,180,195,210,0",
	bamboo_marsh = "80,90,105,115,130,145,210,155,170,180,195,210,220,0",
	ember_pass = "80,90,105,115,195,130,145,155,170,235,180,195,210,220,0",
}
local WANT_BOSS = { crow_pine_pass = "325,0", bamboo_marsh = "325,0", ember_pass = "325,390,0,0" }

function checks.v1income()
	local out = {}
	local bad = {}
	for id, want in WANT_KILL do
		if Oni.types[id].reward ~= want then
			table.insert(bad, `{id} {Oni.types[id].reward} want {want}`)
		end
	end
	table.insert(out, line(#bad == 0, "v1income/kill rewards", if #bad == 0 then "gaki 18, kakeri 13, dozan 78, tobi 16, kanabo 52" else table.concat(bad, ", ")))
	for _, m in Maps.all do
		local kills, extra, bonuses, bosses = 0, 0, {}, {}
		for _, w in Maps.waves(m.id) do
			table.insert(bonuses, w.bonus)
			extra += w.bonus
			for _, g in w.groups do
				if g.type == "boss" then
					table.insert(bosses, g.reward)
					extra += g.reward
				else
					kills += g.count * Oni.types[g.type].reward
				end
			end
		end
		table.insert(out, line(table.concat(bonuses, ",") == WANT_BONUS[m.id] and table.concat(bosses, ",") == WANT_BOSS[m.id], `v1income/{m.id}`,
			`bonuses {table.concat(bonuses, ",")}; boss rewards {table.concat(bosses, ",")}; a full solo match {Config.START_COINS + kills + extra} = {Config.START_COINS} start + {kills} kills + {extra} rewards and bonuses`))
		if m.id == "crow_pine_pass" then
			-- 8,862 with 650 at the start. Dial 1 moves the start only.
			table.insert(out, line(math.abs(kills + extra - 8212) <= 82, "v1income/V-B12 map 1", `{kills + extra} earned in a match (want 8212 within 1%)`))
		end
	end
	local owned = {}
	for _, x in Template.new().units.owned do
		owned[x.id] = true
	end
	local starters = {}
	local ok = #Units.STARTERS == 4
	for _, id in Units.STARTERS do
		local u = Units.get(id) :: any
		ok = ok and u.cost == 200 and owned[id] == true
		table.insert(starters, `{id} {u.cost}{if owned[id] then "" else " (not owned)"}`)
	end
	table.insert(out, line(ok, "v1income/starters", `{table.concat(starters, ", ")}; a new profile owns them`))
	return out
end

return { api = api, checks = checks, order = { "v1income" } }
