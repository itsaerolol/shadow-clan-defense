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
local WIN_SPOT = Vector3.new(8, 0, -22)
-- A plain valid spot used by the economy checks.
local SPOT = Vector3.new(8, 0, -38)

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
	for _, u in Config.UNITS do
		if u.id == id then
			return u
		end
	end
	return nil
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
	local ok, reason = ctx.handlers.PlaceUnit(p, unitId or "kaen", Vector3.new(x, 0, z), facing or 0)
	return { ok = ok, reason = reason, id = if ok then newest().id else nil }
end

function api.upgrade(id: number, name: string?)
	local ok, reason = ctx.handlers.UpgradeUnit(assert(player(name), "no player"), id)
	return { ok = ok, reason = reason }
end

function api.sell(id: number, name: string?)
	local ok, reason = ctx.handlers.SellUnit(assert(player(name), "no player"), id)
	return { ok = ok, reason = reason }
end

function api.target(id: number, name: string?)
	local ok, reason = ctx.handlers.TargetUnit(assert(player(name), "no player"), id)
	return { ok = ok, reason = reason }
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
local ORDER = { "win", "lose", "unaffordable", "onPath", "upgradeSell", "gatePad", "forged" }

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
	local ok = not r.ok and r.reason == "Not enough coins" and coins(p) == cost - 1 and #Towers.list == 0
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

-- (g) Forged requests through the remote handlers are refused and cost nothing.
function checks.forged()
	local p = assert(player(), "no player")
	api.newMatch()
	api.coins(5000)
	local before = coins(p)
	local h = ctx.handlers
	local good = Vector3.new(SPOT.X, 0, SPOT.Z)
	local out = {}
	local function expect(name: string, want: string, ok: boolean, reason: string?)
		table.insert(out, line(not ok and reason == want, `forged/{name}`, `-> {reason or "ACCEPTED"}`))
	end
	expect("unknown unit", "Unknown unit", h.PlaceUnit(p, "oni_king", good, 0))
	expect("unit as table", "Unknown unit", h.PlaceUnit(p, {}, good, 0))
	expect("pos as string", "Bad request", h.PlaceUnit(p, "kaen", "8,0,-38", 0))
	expect("pos NaN", "Bad request", h.PlaceUnit(p, "kaen", Vector3.new(0 / 0, 0, 0 / 0), 0))
	expect("facing as string", "Bad request", h.PlaceUnit(p, "kaen", good, "0"))
	expect("out of bounds", "Out of bounds", h.PlaceUnit(p, "kaen", Vector3.new(1e6, 0, 1e6), 0))
	expect("on gate pad", "Can't place on the gate pad", h.PlaceUnit(p, "kaen", MapData.gatePad + Vector3.new(4, 0, 0), 0))
	expect("upgrade unknown id", "Not your unit", h.UpgradeUnit(p, 99999))
	expect("sell id as string", "Not your unit", h.SellUnit(p, "1"))
	expect("target nil id", "Not your unit", h.TargetUnit(p, nil))
	table.insert(out, line(coins(p) == before and #Towers.list == 0, "forged/no cost", `coins {before} -> {coins(p)}, units {#Towers.list}`))

	-- Someone else's unit: Studio Play has one player, so borrow ownership for a moment.
	local r = api.place(SPOT.X, SPOT.Z)
	local t = r.ok and towerFor(r.id)
	if t then
		local owner = t.owner
		t.owner = { Name = "Other", UserId = -1 } :: any
		local c = coins(p)
		expect("upgrade other's unit", "Not your unit", h.UpgradeUnit(p, t.id))
		expect("sell other's unit", "Not your unit", h.SellUnit(p, t.id))
		table.insert(out, line(coins(p) == c and towerFor(t.id) ~= nil, "forged/other's unit kept", `coins {c} -> {coins(p)}`))
		t.owner = owner
	else
		table.insert(out, line(false, "forged/other's unit", `setup placement refused: {r.reason}`))
	end

	-- Placement cap per player and unit.
	local cap = unitDef("kaen").cap
	local placed = #Towers.list
	for x = -60, 45, 4 do
		for z = -95, 35, 4 do
			if placed >= cap then
				break
			end
			if api.place(x, z).ok then
				placed += 1
			end
		end
	end
	local over
	local taken = {}
	for _, t2 in Towers.list do
		table.insert(taken, t2.pos)
	end
	for x = -60, 45, 4 do
		for z = 35, -95, -4 do
			local pos = Vector3.new(x, 0, z)
			if not over and Placement.check(pos, taken) then
				local ok, reason = h.PlaceUnit(p, "kaen", pos, 0)
				over = { ok = ok, reason = reason }
			end
		end
	end
	table.insert(
		out,
		line(placed == cap and over and not over.ok and over.reason == `Placement limit reached ({cap})`, "forged/cap", `{placed} placed, next -> {over and over.reason}`)
	)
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
