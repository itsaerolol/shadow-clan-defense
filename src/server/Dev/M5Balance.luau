-- M5 balance (m5-spec 10, 13.6): scripted builds played through the real remotes with the M2
-- reference runner (Checks.runBuild). Long: not in the full suite. Run `start m5balance 4`
-- (B3 to B6, four full matches) and `start m5solo 4` (B2, twelve short runs), then poll `report`.
-- B1 is the full suite itself with the four starters; B7 is `balancePrint` (M5Data).
-- Each check puts the player's units, squad and wallet back when it ends.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Core = ServerScriptService.Server.Core
local Save = require(Core.Save)
local Schema = require(Core.Profile.Schema)
local Units = require(ReplicatedStorage.Shared.Units)
local Gates = require(ServerScriptService.Server.Match.Gates)
local Config = require(ReplicatedStorage.Shared.Config)

local line = Checks.line
local api, checks = {}, {}

-- 10.1's end states, as build orders (place, then upgrades in a sensible order).
local BUILDS = {
	-- design/m5-balance-call.md 2.1 (M5B-2 to M5B-4): the M2 reference's Kaen opening (two
	-- Kaen, both to tier 2), the build's one-target unit before its biggest buy, spare Kaen sold
	-- at 50%, ending on 10.1's end states. Income runs out one step short (M5B-11).
	hinowa = {
		squad = "hinowa,tsubute,kaen,shizuku,-",
		steps = {
			{ "place", "kaen" }, { "place", "kaen" }, { "up", "kaen", 1 }, { "up", "kaen", 2 },
			{ "place", "tsubute" }, { "place", "hinowa" }, { "place", "shizuku" }, { "up", "hinowa", 1 },
			{ "sell", "kaen", 2 }, { "up", "tsubute", 1 }, { "up", "hinowa", 1 }, { "up", "hinowa", 1 },
			{ "up", "tsubute", 1 }, { "up", "tsubute", 1 },
		},
	},
	rare = {
		squad = "tsubute,sazanami,okibi,shizuku,kaen",
		steps = {
			{ "place", "kaen" }, { "place", "kaen" }, { "up", "kaen", 1 }, { "up", "kaen", 2 },
			{ "place", "tsubute" }, { "place", "sazanami" }, { "place", "tsubute" }, { "up", "sazanami", 1 },
			{ "up", "tsubute", 1 }, { "sell", "kaen", 2 }, { "place", "shizuku" }, { "sell", "kaen", 1 },
			{ "up", "sazanami", 1 }, { "place", "okibi" }, { "up", "tsubute", 2 }, { "up", "tsubute", 1 },
			{ "up", "sazanami", 1 }, { "up", "okibi", 1 }, { "up", "tsubute", 2 }, { "up", "tsubute", 1 },
			{ "up", "tsubute", 2 },
		},
	},
}

-- Net coins the build spends. A sale gives back half of what that unit cost so far, as the
-- game does (Config.SELL_REFUND after the start vote; M5B-10).
local function spend(steps): number
	local total, tiers = 0, {}
	local function paid(u, tier: number): number
		local sum = u.cost
		for t = 2, tier do
			sum += u.levels[t].cost
		end
		return sum
	end
	for _, s in steps do
		local u = Units.get(s[2]) :: any
		tiers[s[2]] = tiers[s[2]] or {}
		local list = tiers[s[2]]
		if s[1] == "place" then
			total += u.cost
			table.insert(list, 1)
		elseif s[1] == "sell" then
			total -= math.floor(paid(u, list[s[3]]) * Config.SELL_REFUND)
		else
			list[s[3]] += 1
			total += u.levels[list[s[3]]].cost
		end
	end
	return total
end
api.buildSpend = function(name: string)
	return spend(if name == "ref" then Checks.REF else BUILDS[name].steps)
end

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function keep(p: Player)
	local prof = assert(Save.of(p), "no profile")
	return { units = Schema.copy(prof.data.units), slots = table.clone(prof.data.loadout.slots), koban = prof.data.wallet.koban }
end
local function restore(p: Player, k)
	local prof = Save.of(p)
	if not prof then
		return
	end
	prof.data.units = k.units
	prof.data.loadout.slots = k.slots
	prof.data.wallet.koban = k.koban
	Save.main:touch(prof)
end

-- Owns every unit in `list` at `level` and `stars`, sets the squad, travels to a match.
local function setup(list: string, level: number, stars: number, difficulty: string)
	local A = Checks.api
	A.scene("Lobby")
	for _, id in string.split(list, ",") do
		if id ~= "-" then
			A.own(id, level, stars)
		end
	end
	local r = A.squad("set", list)
	assert(r.ok, `squad {list}: {r.code}`)
	A.scene("Match", nil, difficulty)
end

local function summary(st, minutes, x): string
	local b = x.boss
	return `gates {#Gates.list}; {st.state} at wave {st.wave}, shrine {st.shrine.hp}/{st.shrine.max}, {string.format("%.1f", minutes)} min,`
		.. ` gate damage in waves [{table.concat(x.damagedWaves, " ")}], first break {x.firstBreak or "none"},`
		.. ` boss {if b.seen then (if x.bossSecs then string.format("%.1f s", x.bossSecs) else "alive") else "not seen"}`
		.. `{if b.reachedGate then " (reached a gate)" else ""}`
end

-- V-B11 (v1-balance-spec 7): won, a full shrine, no gate break before wave 12.
local function clean(st, x): boolean
	return st.state == "Won" and st.shrine.hp >= st.shrine.max and (x.firstBreak == nil or x.firstBreak >= 12)
end

local function run(build)
	local st, minutes, _, _, steps, refused, x = Checks.runBuild(1, { build = build })
	return st, minutes, x, `steps {table.concat(steps, " ")}` .. (if #refused > 0 then `, refused {table.concat(refused, " ")}` else "")
end

-- B3 to B6.
api.balanceOnly = nil :: string? -- "led": only the Kaen-led ref, B3, B5 and B4 (no B6)
function api.balanceMode(mode: string?)
	api.balanceOnly = mode
	return mode or "all"
end
local last = {} -- the latest m5balance run's results (m5balance5 reads them)
function checks.m5balance()
	local out = {}
	table.clear(last)
	local p = me()
	Checks.api.scene("Lobby")
	local k = keep(p)

	-- Kaen-led reference on Normal, Level 1 (B5's yardstick; also M2's A23 result again).
	local xR, stR, mR, sR = { bossSecs = nil, boss = {}, damagedWaves = {} }, nil, 0, ""
	if api.balanceOnly ~= "b3" then
	setup("kaen,soyo,iwao,shizuku,-", 1, 0, "normal")
	stR, mR, xR, sR = run(Checks.REF)
	last.ref = clean(stR, xR)
	table.insert(out, line(last.ref, "m5balance/V-B11 ref Kaen-led, Normal", `{summary(stR, mR, xR)}; spend {spend(Checks.REF)}; {sR}`))
	end

	-- B3, now V-B11: Hinowa-led on Normal: won, full shrine, no break before wave 12.
	setup(BUILDS.hinowa.squad, 1, 0, "normal")
	local stH, mH, xH, sH = run(BUILDS.hinowa.steps)
	local b3 = clean(stH, xH)
	last.b3, last.hinowaBoss, last.refBoss = b3, xH.bossSecs, xR.bossSecs
	table.insert(out, line(b3, "m5balance/B3 Hinowa-led", `{summary(stH, mH, xH)}; spend {spend(BUILDS.hinowa.steps)}; {sH}`))

	-- B5: the Kaen-led reference kills Homura sooner than Hinowa-led (V16 drops "reaches a gate").
	local b5 = xR.bossSecs ~= nil and xH.bossSecs ~= nil and xR.bossSecs < xH.bossSecs
	table.insert(out, line(b5, "m5balance/B5 one run (the rule is over 5, m5balance5)",
		`Hinowa-led: boss {if xH.bossSecs then string.format("%.1f s", xH.bossSecs) else "alive"}, last seen at d {xH.boss.d and math.floor(xH.boss.d) or "?"};`
			.. ` Kaen-led: {if xR.bossSecs then string.format("%.1f s", xR.bossSecs) else "alive"}, last seen at d {xR.boss.d and math.floor(xR.boss.d) or "?"}`))

	if api.balanceOnly == "b3" then
		Checks.api.scene("Lobby")
		restore(p, k)
		Checks.api.scene("Match")
		return out
	end
	-- B4, now V-B11: Rare-led on Normal: won, full shrine, no break before wave 12.
	setup(BUILDS.rare.squad, 1, 0, "normal")
	local stA, mA, xA, sA = run(BUILDS.rare.steps)
	last.b4 = clean(stA, xA)
	table.insert(out, line(last.b4, "m5balance/B4 Rare-led", `{summary(stA, mA, xA)}; spend {spend(BUILDS.rare.steps)}; {sA}`))

	-- B6: the four Commons at Level 25 with 5 stars, reference build order, on Hard: Won.
	if api.balanceOnly == "led" then
		Checks.api.scene("Lobby")
		restore(p, k)
		Checks.api.scene("Match")
		return out
	end
	setup("kaen,soyo,iwao,shizuku,-", 25, 5, "hard")
	local stD, mD, xD, sD = run(Checks.REF)
	table.insert(out, line(stD.state == "Won", "m5balance/B6 Hard, Commons L25 5*", `{summary(stD, mD, xD)}; {sD}`))

	Checks.api.scene("Lobby")
	restore(p, k)
	Checks.api.scene("Match")
	return out
end

-- V-B11 (and M5B-8, M5B-9): five `led` runs. The reference, Hinowa-led and Rare-led builds each
-- need 5 of 5. B5: the Kaen-led mean kill time is shorter than the Hinowa-led mean. About
-- 35 minutes at timeScale 4. Each run's "steps n/m" shows whether the last step was bought.
function checks.m5balance5()
	local out = {}
	local prev = api.balanceOnly
	api.balanceOnly = "led"
	local ref, b3, b4, refT, hinT, refN, hinN = 0, 0, 0, 0, 0, 0, 0
	local runs = 5
	for i = 1, runs do
		for _, l in checks.m5balance() do
			table.insert(out, (string.gsub(l, "m5balance/", `m5balance5/run {i} `, 1)))
		end
		ref += if last.ref then 1 else 0
		b3 += if last.b3 then 1 else 0
		b4 += if last.b4 then 1 else 0
		if last.refBoss then
			refT, refN = refT + last.refBoss, refN + 1
		end
		if last.hinowaBoss then
			hinT, hinN = hinT + last.hinowaBoss, hinN + 1
		end
	end
	api.balanceOnly = prev
	local refMean = if refN > 0 then refT / refN else math.huge
	local hinMean = if hinN > 0 then hinT / hinN else math.huge
	table.insert(out, line(ref == runs, "m5balance5/V-B11 reference", `{ref} of {runs}`))
	table.insert(out, line(b3 == runs, "m5balance5/V-B11 Hinowa-led", `{b3} of {runs}`))
	table.insert(out, line(b4 == runs, "m5balance5/V-B11 Rare-led", `{b4} of {runs}`))
	table.insert(out, line(refMean < hinMean, "m5balance5/B5",
		`mean kill Kaen-led {string.format("%.1f", refMean)} s ({refN} runs), Hinowa-led {string.format("%.1f", hinMean)} s ({hinN} runs)`))
	return out
end

-- B2: each new unit alone at tier 1, its buy price granted, Normal waves 1 to 5: each leaks.
function checks.m5solo()
	local out = {}
	local p = me()
	Checks.api.scene("Lobby")
	local k = keep(p)
	for _, u in Units.list do
		if u.rarity ~= "Common" then
			setup(`kaen,{u.id},-,-,-`, 1, 0, "normal")
			local st, _, _, _, _, refused, x = Checks.runBuild(1, { build = { { "place", u.id } }, coins = u.cost, stopWave = 5, stopOnLeak = true, noGates = true })
			table.insert(out, line(x.leakWave ~= nil, `m5solo/B2 {u.id}`,
				`gates {#Gates.list}; {if x.leakWave then `leaked in wave {x.leakWave}` else `no leak through wave {st.wave}`}` .. (if #refused > 0 then `, refused {table.concat(refused, " ")}` else "")))
		end
	end
	Checks.api.scene("Lobby")
	restore(p, k)
	Checks.api.scene("Match")
	return out
end

return { api = api, checks = checks, order = {}, builds = BUILDS }
