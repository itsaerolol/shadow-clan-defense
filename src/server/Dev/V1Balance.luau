-- V1 balance (v1-balance-spec 3): the owner build. A careless first-timer: the four starters,
-- spread along the whole road, bought in turn, every fourth purchase a Tier 2 upgrade, never
-- sold, gates only when they need it, slow hands. It plays through the real remotes.
-- Long: not in the full suite. Run `start v1owner 4` (or `v1owner70`), then poll `report`.
-- V2: a run counts only if m6gates/G8 passed in the same Play session and it prints gates > 0.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Core = ServerScriptService.Server.Core
local Save = require(Core.Save)
local Schema = require(Core.Profile.Schema)
local Match = ServerScriptService.Server.Match
local Debug = require(Match.Debug)
local Economy = require(Match.Economy)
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
	for _, s in parts do
		local n = math.max(1, math.floor(SPOTS * (s.to - s.from) / total + 0.5))
		local made = {}
		for i = 1, n do
			local d0 = s.from + (s.to - s.from) * (i - 0.5) / n + rng:NextNumber(-3, 3)
			local off0 = rng:NextNumber(6, 10)
			side = -side
			local found: Vector3? = nil
			for _, tryd in { 0, 2, -2, 4, -4 } do
				local p, dir = at(s.points, math.clamp(d0 + tryd, s.from, s.to))
				local right = dir:Cross(Vector3.yAxis)
				for _, sd in { side, -side } do
					for _, off in { off0, 8, 6, 10 } do
						local pos = p + right * sd * off + Vector3.new(0, y, 0)
						if not found and Placement.check(data, pos, {}) then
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

-- Plays one match. opts: seed, spend (stop buying once this share of earnings is spent).
local function runOwner(mapId: string, difficulty: string, opts: any?)
	opts = opts or {}
	local seed = opts.seed or 1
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
	local spent, turn, bought, used, full = 0, 0, 0, {}, {}
	local gateSpent = 0
	local fortified, breaks, wasBroken, firstBreak, shrineAt5 = {}, 0, {}, nil, nil
	local bossLeft = nil
	local startClock = nil
	local deadline = os.clock() + 25 * 60 / Checks.timeScale()

	local function placeOne(): boolean
		for k = 0, 3 do
			local id = STARTERS[(turn + k) % 4 + 1]
			local def = Units.get(id) :: any
			if not full[id] and Economy.coins(p) >= def.cost then
				for i, pos in spots do
					local others = {}
					for _, t in Towers.list do
						table.insert(others, t.pos)
					end
					if not used[i] and Placement.check(data, pos, others) then
						local ok, code = Debug.call(p, "PlaceUnit", id, pos, 0)
						if ok then
							used[i] = true
							turn = (turn + k + 1) % 4
							spent += def.cost
							return true
						end
						if code == "UNIT_CAP" or code == "TOTAL_CAP" then
							full[id] = true
							break
						end
						return false
					end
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
	local function atLimit(): boolean
		for _, id in STARTERS do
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
			for _, g in Gates.list do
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
				if not opts.spend or spent + gateSpent < opts.spend * earned then
					local wantUpgrade = atLimit() or (bought % 4 == 3 and oldestTierOne() ~= nil)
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
	for _, t in mine(p) do
		placed += 1
		tier2 += if t.level >= 2 then 1 else 0
	end
	local result = {
		state = ds.state, wave = ds.wave, shrine = ds.shrine.hp, shrineMax = ds.shrine.max,
		shrineAt5 = shrineAt5, breaks = breaks, firstBreak = firstBreak,
		minutes = if startClock then (Enemies.time - startClock) / 60 else 0,
		placed = placed, tier2 = tier2, coins = Economy.coins(p),
		bossLeft = if ds.state == "Lost" then bossLeft else nil, gates = gates,
	}
	moveTo(p, data.spawn)
	return result
end
api.runOwner = runOwner

local function summary(r): string
	return `gates {r.gates}; {r.state} at wave {r.wave}, shrine {r.shrine}/{r.shrineMax}`
		.. ` (after wave 5: {r.shrineAt5 or "not reached"}), gate breaks {r.breaks} (first {r.firstBreak or "none"}),`
		.. ` {string.format("%.1f", r.minutes)} min, {r.placed} ninjas ({r.tier2} at Tier 2), coins left {r.coins}`
		.. `{if r.bossLeft then `, boss HP left {r.bossLeft}` else ""}`
end

local function fiveSeeds(name: string, opts: any): { string }
	local out = {}
	local A = Checks.api
	A.scene("Lobby")
	local p = me()
	local prof = assert(Save.of(p), "no profile")
	local keep = { units = Schema.copy(prof.data.units), slots = table.clone(prof.data.loadout.slots), koban = prof.data.wallet.koban }
	for _, id in STARTERS do
		A.own(id, 1, 0)
	end
	local r = A.squad("set", "kaen,soyo,iwao,shizuku,-")
	assert(r.ok, `squad: {r.code}`)
	local wins = 0
	for seed = 1, 5 do
		local res = runOwner("crow_pine_pass", "normal", { seed = seed, spend = opts.spend })
		wins += if res.state == "Won" then 1 else 0
		table.insert(out, line(res.gates > 0 and res.state == "Won", `{name}/seed {seed}`, summary(res)))
	end
	table.insert(out, line(wins == 5, `{name}/wins`, `{wins} of 5 on map 1 Normal`))
	A.scene("Lobby")
	local prof2 = Save.of(p)
	if prof2 then
		prof2.data.units = keep.units
		prof2.data.loadout.slots = keep.slots
		prof2.data.wallet.koban = keep.koban
		Save.main:touch(prof2)
	end
	A.scene("Match")
	return out
end

function checks.v1owner()
	return fiveSeeds("v1owner", {})
end
function checks.v1owner70()
	return fiveSeeds("v1owner70", { spend = 0.7 })
end

return { api = api, checks = checks, order = {} }
