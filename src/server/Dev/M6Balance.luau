-- M6 balance (m6-spec 13.1, 13.7; slice S14): benchmark squads and the reference build on any of
-- the nine cells. It plays through the real remotes with the M2 runner (Checks.runBuild).
--   bench S0..S5 | bench restore      the local profile takes a squad of 11.5, or gets its own back
--   refrun <mapId> <difficulty> [ts]  the reference build for that squad on that cell; poll `report`
--   start m6b1 4 .. m6b12 4           each row of 13.7 with its pass rule (bench included)
-- Long: not in the full suite. A run counts only if m6gates passed in the same Play session and it
-- prints gates > 0 (v1-balance-spec V2).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local M5Balance = require(script.Parent.M5Balance)
local Core = ServerScriptService.Server.Core
local Save = require(Core.Save)
local Schema = require(Core.Profile.Schema)
local Gates = require(ServerScriptService.Server.Match.Gates)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Units = require(ReplicatedStorage.Shared.Units)

local line = Checks.line
local api, checks = {}, {}

local STARTERS = { "kaen", "soyo", "iwao", "shizuku" }

-- The reference build (11.1): M2's order, then "Kaen 3 to T4, Iwao 1 to T4, a fourth Kaen to T4,
-- Soyo 1 to T3, Iwao 2 to T2, Shizuku to T3, and so on". Past the list the runner upgrades the
-- oldest ninja, then places the next (Checks refMore).
local MORE = {
	{ "up", "kaen", 3 }, { "up", "iwao", 1 }, { "up", "iwao", 1 }, { "place", "kaen" }, { "up", "kaen", 4 },
	{ "up", "kaen", 4 }, { "up", "kaen", 4 }, { "up", "soyo", 1 }, { "up", "iwao", 2 }, { "up", "shizuku", 1 },
}

local function joined(a: { any }, b: { any }): { any }
	local out = table.clone(a)
	for _, x in b do
		table.insert(out, x)
	end
	return out
end

-- The five starters-and-Sazanami build: M2's order with the Rare bought after the Shizuku.
local function withRare(build: { any }): { any }
	local out = table.clone(build)
	table.insert(out, 8, { "place", "sazanami" })
	return out
end

-- 11.5. `plus` is the weapon's and the charm's level; `element` picks element gear over plain.
-- S1 has no charm. "Rare-led" and "Legendary-led" are M5's two squads (A-row in decisions).
local SQUADS = {
	S0 = { ids = STARTERS, level = 1, stars = 0 },
	S1 = { ids = STARTERS, level = 5, stars = 0, weapon = 0 },
	S2 = { ids = { "kaen", "soyo", "iwao", "shizuku", "sazanami" }, level = 10, stars = 1, weapon = 2, charm = 2 },
	S3 = { ids = { "tsubute", "sazanami", "okibi", "shizuku", "kaen" }, level = 15, stars = 2, weapon = 2, charm = 2, element = true },
	S4 = { ids = { "hinowa", "tsubute", "kaen", "shizuku" }, level = 22, stars = 4, weapon = 4, charm = 4, element = true },
	S5 = { ids = { "hinowa", "tsubute", "kaen", "shizuku" }, level = 25, stars = 5, weapon = 5, charm = 5, element = true },
}

local function buildFor(squad: string): { any }
	if squad == "S0" or squad == "S1" then
		return Checks.REF
	elseif squad == "S2" then
		return withRare(Checks.REF)
	elseif squad == "S3" then
		return M5Balance.builds.rare.steps
	end
	return M5Balance.builds.hinowa.steps
end

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function gearId(slot: string, element: string?): string
	for _, g in Gear.list do
		if g.slot == slot and g.element == element then
			return g.id
		end
	end
	error(`no {slot} for {element or "any element"}`)
end

local kept: any = nil -- the profile as it was before the first bench
local current = "S0"

local function bench(name: string)
	local squad = assert(SQUADS[name], `bench S0..S5 or restore, not {name}`)
	local A = Checks.api
	A.scene("Lobby")
	local p = me()
	local prof = assert(Save.of(p), "no profile")
	kept = kept or {
		units = Schema.copy(prof.data.units), items = Schema.copy(prof.data.items),
		slots = table.clone(prof.data.loadout.slots), koban = prof.data.wallet.koban,
	}
	for _, x in prof.data.units.owned do
		x.gear = nil
	end
	prof.data.items.gear = {}
	for _, id in squad.ids do
		A.own(id, squad.level, squad.stars)
		for _, slot in { "weapon", "charm" } do
			local plus = (squad :: any)[slot]
			if plus then
				local element = if squad.element then Units.get(id).element else nil
				local given = A.gear("give", gearId(slot, element), plus)
				local worn = A.gear("equip", id, slot, given.uid)
				assert(worn.ok, `{slot} on {id}: {worn.code}`)
			end
		end
	end
	local list = table.clone(squad.ids)
	while #list < 5 do
		table.insert(list, "-")
	end
	local r = A.squad("set", table.concat(list, ","))
	assert(r.ok, `squad: {r.code}`)
	current = name
end

local function restore()
	if not kept then
		return
	end
	Checks.api.scene("Lobby")
	local prof = Save.of(me())
	if prof then
		prof.data.units = kept.units
		prof.data.items = kept.items
		prof.data.loadout.slots = kept.slots
		prof.data.wallet.koban = kept.koban
		Save.main:touch(prof)
		kept, current = nil, "S0"
	end
end

function api.bench(name: string)
	if name == "restore" then
		restore()
		return "restored"
	end
	bench(name)
	return `{name}: {table.concat(SQUADS[name].ids, ", ")} at Level {SQUADS[name].level}`
end

-- One scripted run on a cell with the current bench squad. opts: size (team), careless (B12).
local function run(mapId: string, difficulty: string, opts: any?): any
	opts = opts or {}
	local A = Checks.api
	A.scene("Lobby") -- travel, so the match reads the squad and the difficulty afresh
	A.scene("Match", mapId, difficulty)
	local build, squad = buildFor(current), SQUADS[current].ids
	if opts.careless then
		build, squad = { { "place", "kaen" }, { "place", "soyo" }, { "place", "iwao" }, { "place", "shizuku" }, { "place", "kaen" } }, nil
	elseif mapId == "crow_pine_pass" and difficulty == "normal" then
		squad = nil -- B1 is M2's A23: the build as it stands
	elseif current == "S0" or current == "S1" then
		build = joined(build, MORE)
	end
	local gates = #Gates.list
	local st, minutes, breaks, gatePaid, steps, refused, x = Checks.runBuild(opts.size or 1, { build = build, squad = squad, noGates = opts.careless })
	local total, parts = 0, {}
	for id, n in breaks do
		total += n
		if n > 0 then
			table.insert(parts, `{id} {n}`)
		end
	end
	return {
		gates = gates, state = st.state, wave = st.wave, shrine = st.shrine.hp, max = st.shrine.max, minutes = minutes,
		breaks = total, firstBreak = x.firstBreak, paid = gatePaid, damaged = #x.damagedWaves, alive = x.maxAlive,
		text = `{current}, gates {gates}; {st.state} at wave {st.wave}, shrine {st.shrine.hp}/{st.shrine.max}, {string.format("%.1f", minutes)} min,`
			.. ` gate breaks {total}{if total > 0 then ` ({table.concat(parts, ", ")}; first in wave {x.firstBreak})` else ""}, gate coins {gatePaid},`
			.. ` gate damage in {#x.damagedWaves} waves, most oni alive {x.maxAlive}, steps {table.concat(steps, " ")}`
			.. (if #refused > 0 then `, refused {table.concat(refused, " ")}` else ""),
	}
end

local function valid(r): boolean
	return r.gates > 0 and (r.state == "Won" or r.state == "Lost")
end

local function won(r): boolean
	return r.state == "Won"
end

-- One bench, one cell, one line.
local function cell(out: { string }, name: string, squad: string, mapId: string, difficulty: string, pass: (any) -> boolean, opts: any?)
	bench(squad)
	local r = run(mapId, difficulty, opts)
	table.insert(out, line(valid(r) and pass(r), `{name}/{mapId} {difficulty}`, r.text))
end

-- Runs `fn`, then gives the profile back whatever happened.
local function judged(fn: (out: { string }) -> ()): () -> { string }
	return function()
		local out = {}
		local ok, err = pcall(fn, out)
		restore()
		Checks.api.scene("Match")
		if not ok then
			table.insert(out, line(false, "m6 balance", `error {err}`))
		end
		return out
	end
end

checks.m6b1 = judged(function(out)
	cell(out, "m6b1", "S0", "crow_pine_pass", "normal", won)
end)
-- B2 with v1-balance-spec 8: the reference build wins 5 of 5.
checks.m6b2 = judged(function(out)
	bench("S0")
	local wins = 0
	for i = 1, 5 do
		local r = run("bamboo_marsh", "normal")
		wins += if valid(r) and won(r) then 1 else 0
		table.insert(out, line(valid(r) and won(r), `m6b2/run {i}`, r.text))
	end
	table.insert(out, line(wins == 5, "m6b2/rule", `{wins} of 5 won on Bamboo Marsh Normal (need 5)`))
end)
checks.m6b3 = judged(function(out)
	cell(out, "m6b3", "S1", "ember_pass", "normal", won)
end)
checks.m6b4 = judged(function(out)
	cell(out, "m6b4", "S2", "crow_pine_pass", "hard", won)
end)
checks.m6b5 = judged(function(out)
	cell(out, "m6b5", "S2", "bamboo_marsh", "hard", won)
	cell(out, "m6b5", "S3", "bamboo_marsh", "hard", function(r)
		return won(r) and r.shrine * 2 >= r.max
	end)
end)
checks.m6b6 = judged(function(out)
	cell(out, "m6b6", "S3", "ember_pass", "hard", won)
end)
checks.m6b7 = judged(function(out)
	cell(out, "m6b7", "S4", "crow_pine_pass", "nightfall", won)
end)
checks.m6b8 = judged(function(out)
	cell(out, "m6b8", "S4", "bamboo_marsh", "nightfall", won)
end)
-- B9's S4 run is only recorded.
checks.m6b9 = judged(function(out)
	cell(out, "m6b9", "S5", "ember_pass", "nightfall", won)
	cell(out, "m6b9 record", "S4", "ember_pass", "nightfall", function()
		return true
	end)
end)
-- B10: too early must hurt.
checks.m6b10 = judged(function(out)
	local function hurts(r): boolean
		return r.state == "Lost" or (r.breaks > 0 and r.shrine * 2 < r.max)
	end
	cell(out, "m6b10", "S0", "crow_pine_pass", "hard", hurts)
	cell(out, "m6b10", "S3", "crow_pine_pass", "nightfall", hurts)
end)
checks.m6b11 = judged(function(out)
	cell(out, "m6b11", "S0", "ember_pass", "normal", function(r)
		return won(r) and r.alive <= 60
	end, { size = 4 })
end)
checks.m6b12 = judged(function(out)
	cell(out, "m6b12", "S0", "bamboo_marsh", "normal", function(r)
		return r.state == "Lost" and r.wave > 8
	end, { careless = true })
end)

local asked: { string } = {} -- refrun's cell
function checks.refrun()
	local out = {}
	local r = run(asked[1], asked[2])
	table.insert(out, line(valid(r), `refrun {asked[1]} {asked[2]}`, r.text))
	return out
end

function api.refrun(mapId: string, difficulty: string?, timeScale: number?)
	if Checks.api.report().running then
		return "already running"
	end
	asked = { mapId, difficulty or "normal" }
	return Checks.api.start("refrun", timeScale)
end

return { api = api, checks = checks, order = {} }
