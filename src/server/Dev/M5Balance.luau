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

local line = Checks.line
local api, checks = {}, {}

-- 10.1's end states, as build orders (place, then upgrades in a sensible order).
local BUILDS = {
	-- Openers hold wave 1 on the 500 start coins (a lone Tsubute leaks wave 1, B2), then the
	-- big buys come as early as income allows. End states are 10.1's.
	rare = {
		squad = "tsubute,sazanami,okibi,shizuku,kaen",
		steps = {
			{ "place", "sazanami" }, { "place", "tsubute" }, { "up", "sazanami", 1 }, { "place", "shizuku" },
			{ "place", "tsubute" }, { "up", "tsubute", 1 }, { "up", "sazanami", 1 }, { "place", "okibi" },
			{ "up", "tsubute", 2 }, { "up", "tsubute", 1 }, { "up", "sazanami", 1 }, { "up", "okibi", 1 },
			{ "up", "tsubute", 2 }, { "up", "tsubute", 1 }, { "up", "tsubute", 2 },
		},
	},
	hinowa = {
		squad = "hinowa,tsubute,kaen,shizuku,-",
		steps = {
			-- A second Kaen holds the early waves while Hinowa's 950 is saved, then is sold (50%).
			{ "place", "kaen" }, { "place", "kaen" }, { "place", "shizuku" }, { "up", "kaen", 1 },
			{ "place", "hinowa" }, { "up", "hinowa", 1 }, { "place", "tsubute" }, { "sell", "kaen", 2 },
			{ "up", "hinowa", 1 }, { "up", "tsubute", 1 }, { "up", "hinowa", 1 }, { "up", "tsubute", 1 },
			{ "up", "tsubute", 1 },
		},
	},
}

local function spend(steps): number
	local total, tiers = 0, {}
	for _, s in steps do
		local u = Units.get(s[2]) :: any
		if s[1] == "sell" then
			total -= math.floor(u.cost * 0.5) -- a T1 opener sold at the 50% refund
		elseif s[1] == "place" then
			total += u.cost
			tiers[s[2]] = tiers[s[2]] or {}
			table.insert(tiers[s[2]], 1)
		else
			local list = tiers[s[2]]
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
	return `{st.state} at wave {st.wave}, shrine {st.shrine.hp}/{st.shrine.max}, {string.format("%.1f", minutes)} min,`
		.. ` gate damage in waves [{table.concat(x.damagedWaves, " ")}], first break {x.firstBreak or "none"},`
		.. ` boss {if b.seen then (if x.bossSecs then string.format("%.1f s", x.bossSecs) else "alive") else "not seen"}`
		.. `{if b.reachedGate then " (reached a gate)" else ""}`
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
function checks.m5balance()
	local out = {}
	local p = me()
	Checks.api.scene("Lobby")
	local k = keep(p)

	-- Kaen-led reference on Normal, Level 1 (B5's yardstick; also M2's A23 result again).
	local xR, stR, mR, sR = { bossSecs = nil, boss = {}, damagedWaves = {} }, nil, 0, ""
	if api.balanceOnly ~= "b3" then
	setup("kaen,soyo,iwao,shizuku,-", 1, 0, "normal")
	stR, mR, xR, sR = run(Checks.REF)
	table.insert(out, line(stR.state == "Won", "m5balance/ref Kaen-led, Normal", `{summary(stR, mR, xR)}; spend {spend(Checks.REF)}; {sR}`))
	end

	-- B3: Hinowa-led on Normal: Won, a gate took damage, no break before wave 12.
	setup(BUILDS.hinowa.squad, 1, 0, "normal")
	local stH, mH, xH, sH = run(BUILDS.hinowa.steps)
	local b3 = stH.state == "Won" and #xH.damagedWaves > 0 and (xH.firstBreak == nil or xH.firstBreak >= 12)
	table.insert(out, line(b3, "m5balance/B3 Hinowa-led", `{summary(stH, mH, xH)}; spend {spend(BUILDS.hinowa.steps)}; {sH}`))

	-- B5: Homura reaches the Outer Gate against Hinowa-led, and the Kaen-led reference kills him sooner.
	local b5 = xH.boss.reachedGate and xR.bossSecs ~= nil and xH.bossSecs ~= nil and xR.bossSecs < xH.bossSecs
	table.insert(out, line(b5, "m5balance/B5 final boss",
		`Hinowa-led: boss {if xH.bossSecs then string.format("%.1f s", xH.bossSecs) else "alive"}, reached gate {xH.boss.reachedGate};`
			.. ` Kaen-led: {if xR.bossSecs then string.format("%.1f s", xR.bossSecs) else "alive"}, reached gate {xR.boss.reachedGate}`))

	if api.balanceOnly == "b3" then
		Checks.api.scene("Lobby")
		restore(p, k)
		Checks.api.scene("Match")
		return out
	end
	-- B4: Rare-led on Normal: Won, shrine 15 or more.
	setup(BUILDS.rare.squad, 1, 0, "normal")
	local stA, mA, xA, sA = run(BUILDS.rare.steps)
	table.insert(out, line(stA.state == "Won" and stA.shrine.hp >= 15, "m5balance/B4 Rare-led", `{summary(stA, mA, xA)}; spend {spend(BUILDS.rare.steps)}; {sA}`))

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

-- B2: each new unit alone at tier 1, its buy price granted, Normal waves 1 to 5: each leaks.
function checks.m5solo()
	local out = {}
	local p = me()
	Checks.api.scene("Lobby")
	local k = keep(p)
	for _, u in Units.list do
		if u.rarity ~= "Common" then
			setup(`kaen,{u.id},-,-,-`, 1, 0, "normal")
			local st, _, _, _, _, refused, x = Checks.runBuild(1, { build = { { "place", u.id } }, coins = u.cost, stopWave = 5, stopOnLeak = true, noPads = true })
			table.insert(out, line(x.leakWave ~= nil, `m5solo/B2 {u.id}`,
				`{if x.leakWave then `leaked in wave {x.leakWave}` else `no leak through wave {st.wave}`}` .. (if #refused > 0 then `, refused {table.concat(refused, " ")}` else "")))
		end
	end
	Checks.api.scene("Lobby")
	restore(p, k)
	Checks.api.scene("Match")
	return out
end

return { api = api, checks = checks, order = {} }
