-- Studio-only test API and scripted acceptance checks. See docs/testing.md.
--
-- Main requires this module and calls Checks.attach. In Studio, attach creates
-- ServerStorage.DevChecks, a BindableFunction. Studio MCP `execute_luau` runs in
-- its own Luau VM (a fresh `require` cache), so it cannot reach the live match
-- modules directly; it calls the BindableFunction instead, and the handler runs
-- here, inside the game's VM, on the same Towers/Enemies/Economy tables.
--
--   return game.ServerStorage.DevChecks:Invoke("help")
--
-- Outside Studio (a published live game) attach does nothing, timeScale() is
-- always 1, and the flags are never set.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MapData = require(ReplicatedStorage.Shared.MapData)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Match = script.Parent.Parent.Match
local Enemies = require(Match.Enemies)
local Towers = require(Match.Towers)
local Guard = require(Match.Guard)
local Debug = require(Match.Debug)
local Roster = require(Match.Roster)
local Units = require(ReplicatedStorage.Shared.Units)

local ENABLED = RunService:IsStudio()

local Checks = {}

-- Read by the match loop in Main. Only this module sets them, and only in Studio.
Checks.flags = { skipBuild = false, holdBuild = false, abort = false }

function Checks.timeScale(): number
	if not ENABLED then
		return 1
	end
	local s = Config.DEV.timeScale
	return if type(s) == "number" and s > 0 and s <= 20 then s else 1
end

local ctx -- { map, handlers, restart }, from Main

-- A spot inside the lane's second bend, about 12 studs from two lane segments.
local WIN_SPOT = Vector3.new(14, 0, -30)
-- A plain valid spot used by the economy checks.
local SPOT = Vector3.new(-20, 0, -40)

-- Every legal spot on a 4 stud grid, nearest to `near` first.
local function spots(near: Vector3?): { Vector3 }
	local out = {}
	local b = Config.PLACE.bounds
	for x = b.minX + 2, b.maxX - 2, 4 do
		for z = b.minZ + 2, b.maxZ - 2, 4 do
			local v = Vector3.new(x, 0, z)
			if Placement.check(v, {}) then
				table.insert(out, v)
			end
		end
	end
	if near then
		table.sort(out, function(a, c)
			return (a - near).Magnitude < (c - near).Magnitude
		end)
	end
	return out
end

---------------------------------------------------------------------------
-- Helpers

local function player(name: string?): Player?
	if name then
		return Players:FindFirstChild(name) :: Player?
	end
	return Players:GetPlayers()[1]
end

local function coins(p: Player): number
	return p:GetAttribute("Coins") or 0
end

local function state(): string
	return workspace:GetAttribute("MatchState")
end

-- Waits (real seconds) until fn() is truthy. Returns whether it happened.
local function waitFor(fn: () -> boolean, timeout: number): boolean
	local t0 = os.clock()
	while not fn() do
		if os.clock() - t0 > timeout then
			return false
		end
		task.wait(0.05)
	end
	return true
end

-- Real seconds for `game` seconds of match time, plus slack.
local function realTime(gameSeconds: number): number
	return gameSeconds / Checks.timeScale() + 5
end

-- Waits `gameSeconds` of match time.
local function gameWait(gameSeconds: number)
	task.wait(gameSeconds / Checks.timeScale())
end

local function towerFor(id: number)
	for _, t in Towers.list do
		if t.id == id then
			return t
		end
	end
	return nil
end

local function newest()
	return Towers.list[#Towers.list]
end

local function unitDef(id: string)
	return require(ReplicatedStorage.Shared.Units).get(id)
end

---------------------------------------------------------------------------
-- API (each also reachable through the BindableFunction)

local api = {}

function api.snapshot()
	local players = {}
	for _, p in Players:GetPlayers() do
		table.insert(players, { name = p.Name, coins = coins(p), earned = p:GetAttribute("Earned") or 0 })
	end
	local towers = {}
	for _, t in Towers.list do
		table.insert(towers, {
			id = t.id,
			unit = t.unit.id,
			level = t.level,
			damage = t.damage,
			spent = t.spent,
			owner = t.owner.Name,
			target = Config.TARGET_MODES[t.target],
			x = math.floor(t.pos.X * 10 + 0.5) / 10,
			z = math.floor(t.pos.Z * 10 + 0.5) / 10,
		})
	end
	local pad = ctx.map.gatePad
	return {
		state = state(),
		countdown = workspace:GetAttribute("Countdown"),
		wave = workspace:GetAttribute("Wave"), -- nil in M1 (one wave)
		timeScale = Checks.timeScale(),
		hold = Checks.flags.holdBuild,
		baseHP = workspace:GetAttribute("BaseHP"),
		baseMax = workspace:GetAttribute("BaseMax"),
		enemiesAlive = Enemies.count(),
		enemiesLeft = workspace:GetAttribute("EnemiesLeft"),
		kills = workspace:GetAttribute("Kills"),
		pad = { paid = pad.paid, cost = pad.cost },
		players = players,
		towers = towers,
	}
end

function api.timeScale(n: number)
	assert(type(n) == "number" and n > 0 and n <= 20, "timeScale must be in (0, 20]")
	Config.DEV.timeScale = n
	return n
end

-- Keep the build countdown from running down (true) or let it run (false).
function api.hold(on: boolean)
	Checks.flags.holdBuild = on and true or false
	return Checks.flags.holdBuild
end

-- End the build phase now; the wave starts on the next countdown tick.
function api.skipBuild()
	Checks.flags.holdBuild = false
	Checks.flags.skipBuild = true
	return waitFor(function()
		return state() == "Wave"
	end, 5)
end

-- Ends whatever is running and starts a fresh match, held in Build.
-- Coins, units, gate pad and base HP are all reset by the match loop.
function api.newMatch(): boolean
	Checks.flags.holdBuild = true
	Checks.flags.skipBuild = false
	local s = state()
	if s == "Won" or s == "Lost" then
		ctx.restart()
	else
		Checks.flags.abort = true
	end
	return waitFor(function()
		return not Checks.flags.abort and state() == "Build" and #Towers.list == 0
	end, 10)
end

function api.coins(amount: number, name: string?)
	local p = assert(player(name), "no player")
	p:SetAttribute("Coins", amount)
	return amount
end

-- Same code path as the PlaceUnit remote (guard + Towers.place).
function api.place(x: number, z: number, facing: number?, unitId: string?, name: string?)
	local p = assert(player(name), "no player")
	local ok, code, reason = Debug.call(p, "PlaceUnit", unitId or "kaen", Vector3.new(x, 0, z), facing or 0)
	return { ok = ok, code = code, reason = reason, id = if ok then newest().id else nil }
end

function api.upgrade(id: number, name: string?)
	local ok, code, reason = Debug.call(assert(player(name), "no player"), "UpgradeUnit", id)
	return { ok = ok, code = code, reason = reason }
end

function api.sell(id: number, name: string?)
	local ok, code, reason = Debug.call(assert(player(name), "no player"), "SellUnit", id)
	return { ok = ok, code = code, reason = reason }
end

function api.target(id: number, name: string?)
	local ok, code, reason = Debug.call(assert(player(name), "no player"), "TargetUnit", id)
	return { ok = ok, code = code, reason = reason }
end

-- Moves the player's character onto the gate pad (true) or back to spawn (false).
function api.standOnPad(on: boolean, name: string?)
	local p = assert(player(name), "no player")
	local char = assert(p.Character, "no character")
	local pad = ctx.map.gatePad
	local at = if on then pad.pos else Vector3.new(0, pad.pos.Y, 0)
	char:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	return on
end

---------------------------------------------------------------------------
-- Scripted checks. Each returns a list of "PASS ..." / "FAIL ..." lines.

local checks = {}
local ORDER = { "win", "unaffordable", "onPath", "upgradeSell", "gatePad", "forged", "rate", "units", "types" }

local function line(ok: boolean, name: string, detail: string): string
	return `{if ok then "PASS" else "FAIL"} {name}: {detail}`
end

-- (a) One Kaen inside the lane bend wins the match.
function checks.win()
	local p = assert(player(), "no player")
	if not api.newMatch() then
		return { line(false, "win", "could not start a fresh match") }
	end
	local placed = api.place(WIN_SPOT.X, WIN_SPOT.Z)
	if not placed.ok then
		return { line(false, "win", `placement refused: {placed.reason}`) }
	end
	local t0 = os.clock()
	api.skipBuild()
	local ended = waitFor(function()
		return state() == "Won" or state() == "Lost"
	end, realTime(120))
	local t = towerFor(placed.id)
	local hp, max, kills = workspace:GetAttribute("BaseHP"), workspace:GetAttribute("BaseMax"), workspace:GetAttribute("Kills")
	local secs = string.format("%.1f", os.clock() - t0)
	local detail = `{state()}, base {hp}/{max}, kills {kills}, unit damage {t and t.damage or "?"}, coins {coins(p)}, {secs} s real`
	return { line(ended and state() == "Won", "win", detail) }
end

-- (b) No units: the oni walk through and the match is lost. Requests after the end are refused.
function checks.lose()
	local p = assert(player(), "no player")
	if not api.newMatch() then
		return { line(false, "lose", "could not start a fresh match") }
	end
	local t0 = os.clock()
	api.skipBuild()
	local ended = waitFor(function()
		return state() == "Won" or state() == "Lost"
	end, realTime(120))
	local hp, max = workspace:GetAttribute("BaseHP"), workspace:GetAttribute("BaseMax")
	local secs = string.format("%.1f", os.clock() - t0)
	local out = { line(ended and state() == "Lost" and hp == 0, "lose", `{state()}, base {hp}/{max}, {secs} s real`) }
	local before = coins(p)
	local r = api.place(SPOT.X, SPOT.Z)
	table.insert(
		out,
		line(not r.ok and r.reason == "The match is over" and coins(p) == before, "lose/after-end", `place -> {r.reason}`)
	)
	return out
end

-- (c) A placement the player can't afford is refused and costs nothing.
function checks.unaffordable()
	local p = assert(player(), "no player")
	api.newMatch()
	local cost = unitDef("kaen").cost
	api.coins(cost - 1)
	local r = api.place(SPOT.X, SPOT.Z)
	local ok = not r.ok and r.reason == "Short on coins" and coins(p) == cost - 1 and #Towers.list == 0
	local out = { line(ok, "unaffordable", `{cost - 1} coins, cost {cost} -> {r.reason or "placed"}`) }
	api.coins(cost)
	local r2 = api.place(SPOT.X, SPOT.Z)
	table.insert(out, line(r2.ok and coins(p) == 0, "unaffordable/exact", `{cost} coins -> {if r2.ok then "placed, 0 left" else r2.reason}`))
	return out
end

-- (d) Placements on the lane (and inside its clearance) are refused; just outside is allowed.
function checks.onPath()
	local p = assert(player(), "no player")
	api.newMatch()
	local a, b = MapData.lane[3], MapData.lane[4] -- vertical segment at x = 20
	local mid = a:Lerp(b, 0.5)
	local clear = MapData.laneWidth / 2 + Config.PLACE.laneClearance
	local before = coins(p)
	local out = {}
	for _, case in
		{
			{ "centre", mid.X, false },
			{ "inside clearance", mid.X + clear - 0.5, false },
			{ "just outside", mid.X + clear + 0.5, true },
		}
	do
		local r = api.place(case[2], mid.Z)
		local want = case[3]
		local ok = if want then r.ok else (not r.ok and r.reason == "Can't place on the path")
		table.insert(out, line(ok, `onPath/{case[1]}`, `x {case[2]} -> {if r.ok then "placed" else r.reason}`))
	end
	local cost = unitDef("kaen").cost
	table.insert(
		out,
		line(coins(p) == before - cost and #Towers.list == 1, "onPath/coins", `charged only for the allowed one: {before} -> {coins(p)}`)
	)
	return out
end

-- (e) Upgrade and sell move coins by exactly the configured amounts.
function checks.upgradeSell()
	local p = assert(player(), "no player")
	api.newMatch()
	local unit = unitDef("kaen")
	local start = 2000
	api.coins(start)
	local out = {}
	local r = api.place(SPOT.X, SPOT.Z)
	local expect = start - unit.cost
	table.insert(out, line(r.ok and coins(p) == expect, "upgradeSell/place", `-{unit.cost} -> {coins(p)}`))
	if not r.ok then
		return out
	end
	local spent = unit.cost
	for lvl = 2, #unit.levels do
		local u = api.upgrade(r.id)
		local c = unit.levels[lvl].cost
		expect -= c
		spent += c
		local t = towerFor(r.id)
		table.insert(
			out,
			line(u.ok and coins(p) == expect and t.level == lvl and t.model:GetAttribute("Level") == lvl, `upgradeSell/L{lvl}`, `-{c} -> {coins(p)}, level {t.level}`)
		)
	end
	local u = api.upgrade(r.id)
	table.insert(out, line(not u.ok and u.reason == "Max level" and coins(p) == expect, "upgradeSell/max", `-> {u.reason}`))
	local tg = api.target(r.id)
	local mode = towerFor(r.id).model:GetAttribute("Target")
	table.insert(out, line(tg.ok and mode == Config.TARGET_MODES[2], "upgradeSell/target", `First -> {mode}`))
	local model = towerFor(r.id).model
	local refund = math.floor(spent * Config.SELL_REFUND)
	local s = api.sell(r.id)
	expect += refund
	table.insert(
		out,
		line(s.ok and coins(p) == expect and #Towers.list == 0 and model.Parent == nil, "upgradeSell/sell", `+{refund} (half of {spent}) -> {coins(p)}`)
	)
	local again = api.sell(r.id)
	table.insert(out, line(not again.ok and coins(p) == expect, "upgradeSell/sell-twice", `-> {again.reason}`))
	return out
end

-- (f) Gate pad: a partial payment stays on the pad; completing it raises max HP, heals, and raises the price.
function checks.gatePad()
	local p = assert(player(), "no player")
	if not p.Character then
		return { line(false, "gatePad", "no character to stand on the pad") }
	end
	api.newMatch()
	local pad = ctx.map.gatePad
	local cfg = Config.GATE_PAD
	local cost = pad.cost
	local out = {}
	local part = 100
	api.coins(part)
	api.standOnPad(true)
	local paid = waitFor(function()
		return coins(p) == 0
	end, realTime(10))
	api.standOnPad(false)
	gameWait(0.5)
	table.insert(
		out,
		line(paid and pad.paid == part and pad.label.Text == tostring(cost - part), "gatePad/partial", `paid {pad.paid}/{cost}, label "{pad.label.Text}"`)
	)
	api.coins(50)
	gameWait(2) -- off the pad: nothing more is taken, nothing is lost
	table.insert(out, line(pad.paid == part and coins(p) == 50, "gatePad/persists", `off pad: paid {pad.paid}, coins {coins(p)}`))

	local need = cost - pad.paid
	api.coins(need)
	local maxBefore = workspace:GetAttribute("BaseMax")
	workspace:SetAttribute("BaseHP", 1) -- damaged gate, to see the heal
	api.standOnPad(true)
	local done = waitFor(function()
		return workspace:GetAttribute("BaseMax") ~= maxBefore
	end, realTime(10))
	api.standOnPad(false)
	local newCost = math.floor(cost * cfg.priceGrowth / 10 + 0.5) * 10
	local max = workspace:GetAttribute("BaseMax")
	table.insert(
		out,
		line(
			done and max == maxBefore + cfg.addHp and workspace:GetAttribute("BaseHP") == max,
			"gatePad/complete",
			`max HP {maxBefore} -> {max}, HP {workspace:GetAttribute("BaseHP")}`
		)
	)
	table.insert(
		out,
		line(pad.cost == newCost and pad.paid == 0 and coins(p) == 0, "gatePad/price", `price {cost} -> {pad.cost}, paid {pad.paid}, coins {coins(p)}`)
	)
	return out
end

-- Forged and refused requests (m2-spec §15.3). Each must return false, change nothing,
-- and add one Guard.log entry with the given code.
function checks.forged()
	local p = assert(player(), "no player")
	api.newMatch()
	api.coins(5000)
	local out = {}
	local good = SPOT
	local function snap()
		return { coins = coins(p), units = #Towers.list, log = #Guard.log }
	end
	local function expect(id: string, want: string, fn: () -> (boolean, string?, string?))
		local before = snap()
		local ok, code = fn()
		local after = snap()
		local last = Guard.log[#Guard.log]
		local logged = after.log == before.log + 1 and last and last.code == want
			or (before.log == 200 and last and last.code == want)
		local same = after.coins == before.coins and after.units == before.units
		table.insert(out, line(not ok and code == want and same and logged, `forged/{id}`, `-> {code or "ACCEPTED"}{if same then "" else ", state changed"}{if logged then "" else ", not logged"}`))
	end
	local call = Debug.call
	expect("F1 unknown unit", "UNKNOWN_UNIT", function() return call(p, "PlaceUnit", "dragon", good, 0) end)
	expect("F2 pos string", "BAD_ARGS", function() return call(p, "PlaceUnit", "kaen", "here", 0) end)
	expect("F3 pos NaN", "BAD_ARGS", function() return call(p, "PlaceUnit", "kaen", Vector3.new(0 / 0, 0, 0), 0) end)
	expect("F4 out of bounds", "OUT_OF_BOUNDS", function() return call(p, "PlaceUnit", "kaen", Vector3.new(9999, 0, 0), 0) end)
	expect("F5 lane centre", "ON_PATH", function() return call(p, "PlaceUnit", "kaen", MapData.lane[3]:Lerp(MapData.lane[4], 0.5), 0) end)
	expect("F6 fortify pad", "ON_PAD", function() return call(p, "PlaceUnit", "kaen", MapData.gates[1].fortifyPad, 0) end)
	api.coins(0)
	expect("F7 no coins", "NO_COINS", function() return call(p, "PlaceUnit", "kaen", good, 0) end)
	expect("F19 extra arg", "BAD_ARGS", function() return call(p, "PlaceUnit", "kaen", good, 0, string.rep("x", 5000)) end)
	expect("F10 unknown tower", "UNKNOWN_TOWER", function() return call(p, "UpgradeUnit", 99999) end)
	expect("tower id as string", "BAD_ARGS", function() return call(p, "SellUnit", "1") end)

	-- Caps: 6 Kaen, the 7th refused; then fill to 14 total, the 15th refused.
	api.coins(1e6)
	local free = spots(Vector3.new(-20, 0, -20))
	local used = 0
	local function nextSpot(): Vector3
		while true do
			used += 1
			local v = free[used]
			if not v then
				return Vector3.new(0, 0, 0)
			end
			if Placement.check(v, (function()
				local o = {}
				for _, t in Towers.list do
					table.insert(o, t.pos)
				end
				return o
			end)()) then
				return v
			end
		end
	end
	for _ = 1, 6 do
		call(p, "PlaceUnit", "kaen", nextSpot(), 0)
	end
	expect("F8 7th Kaen", "UNIT_CAP", function() return call(p, "PlaceUnit", "kaen", nextSpot(), 0) end)
	for _ = 1, 6 do
		call(p, "PlaceUnit", "soyo", nextSpot(), 0)
	end
	call(p, "PlaceUnit", "iwao", nextSpot(), 0)
	call(p, "PlaceUnit", "iwao", nextSpot(), 0)
	table.insert(out, line(#Towers.list == 14, "forged/14 placed", `{#Towers.list} units`))
	expect("F9 15th unit", "TOTAL_CAP", function() return call(p, "PlaceUnit", "iwao", nextSpot(), 0) end)

	-- Max level.
	local t1 = Towers.list[1]
	for _ = 2, 4 do
		call(p, "UpgradeUnit", t1.id)
	end
	table.insert(out, line(t1.level == 4, "forged/level 4", `level {t1.level}`))
	expect("F13 upgrade at 4", "MAX_LEVEL", function() return call(p, "UpgradeUnit", t1.id) end)

	-- A bot's unit.
	local bot = Debug.addBot("Aki")
	Debug.setCoins(bot, 1000)
	local ok = call(bot, "PlaceUnit", "kaen", nextSpot(), 0)
	local bt = Towers.list[#Towers.list]
	table.insert(out, line(ok and bt.owner == bot, "forged/bot placed", `owner {bt and Roster.name(bt.owner)}`))
	expect("F11 upgrade bot's", "NOT_OWNER", function() return call(p, "UpgradeUnit", bt.id) end)
	expect("F12 sell bot's", "NOT_OWNER", function() return call(p, "SellUnit", bt.id) end)
	expect("target bot's", "NOT_OWNER", function() return call(p, "TargetUnit", bt.id) end)
	table.insert(out, line(bt.model.Parent ~= nil, "forged/F12 bot unit kept", "still there"))
	Debug.removeBot(bot)
	expect("not in match", "NOT_IN_MATCH", function() return call(bot, "TargetUnit", 1) end)

	-- F18: any request in an ended match.
	local st = workspace:GetAttribute("MatchState")
	workspace:SetAttribute("MatchState", "Won")
	expect("F18 request in Won", "BAD_STATE", function() return call(p, "TargetUnit", t1.id) end)
	workspace:SetAttribute("MatchState", st)

	-- Logging: forged lines are warn level, normal ones print level; Forged counts only forged.
	local forgedSeen, infoSeen = false, false
	for _, item in Guard.log do
		if item.code == "NOT_OWNER" and item.level == "forged" then
			forgedSeen = true
		elseif item.code == "NO_COINS" and item.level == "info" then
			infoSeen = true
		end
	end
	table.insert(out, line(forgedSeen and infoSeen, "forged/log levels", `forged {forgedSeen}, info {infoSeen}`))
	local nForged = 0
	for code, n in Guard.counts do
		if Guard.FORGED[code] then
			nForged += n
		end
	end
	table.insert(out, line((p:GetAttribute("Forged") or 0) >= nForged - 1, "forged/Forged attribute", `attr {p:GetAttribute("Forged")}, forged codes {nForged} (1 from the bot)`))
	return out
end

-- F17: a flood of 40 calls in one frame is rate limited.
function checks.rate()
	local p = assert(player(), "no player")
	api.newMatch()
	Guard.refill(p)
	local refused, done = 0, 0
	local before = Guard.counts.RATE or 0
	local logBefore = 0
	for _, item in Guard.log do
		if item.code == "RATE" then
			logBefore += 1
		end
	end
	for _ = 1, 40 do
		task.spawn(function()
			local _, code = Debug.callRaw(p, "TargetUnit", 12345)
			if code == "RATE" then
				refused += 1
			end
			done += 1
		end)
	end
	waitFor(function()
		return done == 40
	end, 5)
	local logged = 0
	for _, item in Guard.log do
		if item.code == "RATE" then
			logged += 1
		end
	end
	logged -= logBefore
	return {
		line(refused >= 28 and (Guard.counts.RATE or 0) - before == refused, "rate/F17 refused", `{refused} of 40 refused`),
		line(logged <= 2, "rate/F17 log lines", `{logged} RATE lines`),
	}
end

-- Reads hits on the server as they are batched for clients: { amount, matchup, oni }.
local function watchHits(fn)
	local old = Enemies.onHit
	local hits = {}
	Enemies.onHit = function(pos, amount, matchup)
		table.insert(hits, { amount = amount, matchup = matchup })
		old(pos, amount, matchup)
	end
	local ok, err = pcall(fn, hits)
	Enemies.onHit = old
	if not ok then
		error(err)
	end
	return hits
end

-- A spot beside the lane's third leg (x = 20, d 100 to 140). Units here reach d about 105 to 135.
local LANE3 = Vector3.new(27, 0, -30)

-- A4 to A8: four units, the wheel, splash, slow, boss slow.
function checks.units()
	local p = assert(player(), "no player")
	api.newMatch()
	local out = {}
	-- A4: place all four.
	api.coins(5000)
	local spotsList = spots(Vector3.new(-25, 0, -70))
	local placed = {}
	for i, id in Config.HOTBAR do
		local r = api.place(spotsList[i * 3].X, spotsList[i * 3].Z, 0, id)
		placed[id] = r
	end
	local elementsOk = true
	for id, r in placed do
		local t = r.ok and towerFor(r.id)
		if not t or t.model:GetAttribute("Element") ~= Units.get(id).element then
			elementsOk = false
		end
	end
	table.insert(out, line(#Towers.list == 4 and coins(p) == 5000 - 1300 and elementsOk, "units/A4 place four", `{#Towers.list} units, bank {coins(p)}, elements {elementsOk}`))

	-- A5: one Kaen L1, a Gaki of each element held still in range.
	api.newMatch()
	api.coins(5000)
	Enemies.frozen = true
	local k = api.place(LANE3.X, LANE3.Z, 0, "kaen")
	local got = {}
	for _, el in { "Wind", "Fire", "Earth", "Water" } do
		local e = Debug.spawn("gaki", el, 10000, 120)
		local hits = watchHits(function(h)
			waitFor(function()
				return #h > 0
			end, realTime(3))
		end)
		got[el] = hits[1] and hits[1].amount
		Enemies.remove(e)
	end
	table.insert(out, line(got.Wind == 30 and got.Fire == 20 and got.Earth == 20 and got.Water == 15, "units/A5 wheel", `Wind {got.Wind}, Fire {got.Fire}, Earth {got.Earth}, Water {got.Water}`))
	api.sell(k.id)

	-- A6: five Gaki piled at one spot inside one Iwao's range; one hit lowers all five.
	local iw = api.place(LANE3.X, LANE3.Z, 0, "iwao")
	local pile = {}
	for i = 1, 5 do
		table.insert(pile, Debug.spawn("gaki", "Fire", 100, 118 + i * 0.5))
	end
	waitFor(function()
		return towerFor(iw.id).damage > 0
	end, realTime(4))
	gameWait(0.3)
	local hurt = 0
	for _, e in pile do
		if e.hp < e.maxHp then
			hurt += 1
		end
	end
	table.insert(out, line(hurt == 5, "units/A6 splash", `{hurt} of 5 hurt by one Iwao`))
	Debug.killAll()
	api.sell(iw.id)
	Enemies.frozen = false

	-- A7 and A8: slow. Measure speed before the first hit, while slowed, and 3.5 s after the last hit.
	local function slowCase(typeId: string, name: string, want: number)
		local sz = api.place(LANE3.X, LANE3.Z, 0, "shizuku")
		local e = Debug.spawn(typeId, "Fire", 1000, 70)
		local base = e.def.speed
		local function speedOver(sec: number): number
			local d0, t0 = e.d, Enemies.time
			gameWait(sec)
			return (e.d - d0) / (Enemies.time - t0)
		end
		local before = speedOver(1)
		local hit = waitFor(function()
			return Enemies.slowed(e)
		end, realTime(10))
		api.sell(sz.id) -- no more hits
		local during = speedOver(1)
		gameWait(2.6)
		local after = speedOver(1)
		local expect = base * (1 - want)
		local ok = hit and math.abs(before - base) / base < 0.05 and math.abs(during - expect) / expect < 0.05 and math.abs(after - base) / base < 0.05
		table.insert(out, line(ok, name, `{string.format("%.2f", before)} -> {string.format("%.2f", during)} (want {string.format("%.2f", expect)}) -> {string.format("%.2f", after)}`))
		Enemies.remove(e)
	end
	slowCase("gaki", "units/A7 slow", 0.35)
	slowCase("boss", "units/A8 boss slow", 0.175)
	return out
end

-- A9: one of each type. HP, speed and Type match the data; Kakeri reaches the Outer Gate first.
function checks.types()
	api.newMatch()
	local Oni = require(ReplicatedStorage.Shared.Oni)
	local out = {}
	local list = {}
	for _, id in { "gaki", "kakeri", "dozan" } do
		local e = Debug.spawn(id, "Fire", 1)
		list[id] = e
		local def = Oni.types[id]
		local m = e.model
		local ok = e.hp == def.hp and m:GetAttribute("MaxHp") == def.hp and m:GetAttribute("Type") == id and Enemies.speed(e) == def.speed
		table.insert(out, line(ok, `types/A9 {id}`, `hp {e.hp}, speed {Enemies.speed(e)}, Type {m:GetAttribute("Type")}`))
	end
	local first
	waitFor(function()
		for id, e in list do
			if e.d >= MapData.gates[1].d and not first then
				first = id
			end
		end
		return first ~= nil
	end, realTime(20))
	table.insert(out, line(first == "kakeri", "types/A9 first to the Outer Gate", tostring(first)))
	Debug.killAll()
	return out
end

-- Runs the named checks (or all of them) and returns their lines.
-- scale: optional timeScale for this run; the previous one comes back afterwards.
function api.run(which: string?, scale: number?): string
	local prevScale = Config.DEV.timeScale
	if scale then
		api.timeScale(scale)
	end
	local names = if which == nil or which == "all" then ORDER else string.split(which, ",")
	local out = {}
	local t0 = os.clock()
	for _, name in names do
		local fn = checks[name]
		if not fn then
			table.insert(out, `FAIL {name}: no such check`)
			continue
		end
		local ok, lines = pcall(fn)
		if ok then
			for _, l in lines do
				table.insert(out, l)
			end
		else
			table.insert(out, `FAIL {name}: error {lines}`)
		end
	end
	-- Leave a normal match running.
	Checks.flags.holdBuild = false
	api.newMatch()
	Checks.flags.holdBuild = false
	local usedScale = Checks.timeScale()
	Config.DEV.timeScale = prevScale
	local pass, fail = 0, 0
	for _, l in out do
		if string.sub(l, 1, 4) == "PASS" then
			pass += 1
		else
			fail += 1
		end
	end
	table.insert(out, `SUMMARY {pass} passed, {fail} failed, timeScale {usedScale}, {string.format("%.1f", os.clock() - t0)} s real`)
	return table.concat(out, "\n")
end

-- Long runs: start in the background, then poll `report`.
local job = { running = false, text = "" }
function api.start(which: string?, scale: number?)
	if job.running then
		return "already running"
	end
	job.running = true
	job.text = ""
	task.spawn(function()
		local ok, text = pcall(api.run, which, scale)
		job.text = if ok then text else `FAIL run: error {text}`
		job.running = false
	end)
	return "started"
end

function api.report()
	return { running = job.running, text = job.text }
end

-- Any Debug hook by name, for MCP calls: debug("addBot", "Aki").
function api.debug(name: string, ...)
	local fn = Debug[name]
	assert(type(fn) == "function", `no Debug.{name}`)
	local r = fn(...)
	if typeof(r) == "Instance" then
		return r:GetFullName()
	end
	return r
end

function api.help()
	return "snapshot | timeScale n | hold bool | skipBuild | newMatch | coins n [player] | place x z [facing unit player]"
		.. " | upgrade id | sell id | target id | standOnPad bool | run [all|win,lose,...] [timeScale] | start [..] [timeScale] | report"
		.. " | checks: "
		.. table.concat(ORDER, ",")
end

---------------------------------------------------------------------------

function Checks.attach(context)
	if not ENABLED then
		return
	end
	ctx = context
	local old = ServerStorage:FindFirstChild("DevChecks")
	if old then
		old:Destroy()
	end
	local bf = Instance.new("BindableFunction")
	bf.Name = "DevChecks"
	-- Strings and numbers come back as is; tables come back as JSON text.
	bf.OnInvoke = function(cmd: string, ...)
		local fn = api[cmd]
		if not fn then
			return `unknown command "{tostring(cmd)}". {api.help()}`
		end
		local ok, result = pcall(fn, ...)
		if not ok then
			return `error: {result}`
		end
		if type(result) == "table" then
			return HttpService:JSONEncode(result)
		end
		return result
	end
	bf.Parent = ServerStorage
end

return Checks
