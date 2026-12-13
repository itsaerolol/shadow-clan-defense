-- M5 collection hooks and checks (m5-spec 13.1 own, koban; 13.3 Q1 to Q4, Q12 to Q15, Q23; 5
-- validator and repair). Grants run on a copy of the profile unless a hook says otherwise.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Core = ServerScriptService.Server.Core
local Save = require(Core.Save)
local Collection = require(Core.Collection)
local Template = require(Core.Profile.Template)
local Schema = require(Core.Profile.Schema)
local Units = require(ReplicatedStorage.Shared.Units)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Recruit = require(ReplicatedStorage.Shared.Recruit)
local Progress = require(ReplicatedStorage.Shared.Progress)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}

local function me(name: string?): Player?
	if name then
		return Players:FindFirstChild(name) :: Player?
	end
	return Players:GetPlayers()[1]
end

local function profileOf(name: string?)
	local p = me(name)
	return p, p and Save.of(p)
end

-- own <unitId> [level] [stars] [copies]: grants or edits a ninja on the local player's profile
-- through Collection, then validates and syncs.
function api.own(unitId: string, level: number?, stars: number?, copies: number?, name: string?)
	local _, prof = profileOf(name)
	if not prof then
		return "no profile"
	end
	assert(Units.get(unitId), `unknown unit {unitId}`)
	local uid = Collection.own(prof.data, unitId, tonumber(level), tonumber(stars), tonumber(copies))
	local ok, bad = Schema.validate(prof.data)
	Save.main:touch(prof)
	return { uid = uid, unit = prof.data.units.owned[uid], valid = ok, why = bad }
end

-- koban <n> [player]: sets the wallet.
function api.koban(n: number, name: string?)
	local _, prof = profileOf(name)
	if not prof then
		return "no profile"
	end
	prof.data.wallet.koban = math.max(0, math.floor(tonumber(n) or 0))
	Save.main:touch(prof)
	return prof.data.wallet.koban
end

-- grantUnit <unitId>: one Collection.grant on the local profile (a recruit result without a roll).
-- Not `grant`: that name is M4Rewards' match reward, and the two would hide each other.
function api.grantUnit(unitId: string, name: string?)
	local _, prof = profileOf(name)
	if not prof then
		return "no profile"
	end
	local r = Collection.grant(prof.data, unitId, os.time())
	Save.main:touch(prof)
	return r
end

-- Pure checks on a fresh template profile -------------------------------------

function checks.m5collection()
	local out = {}

	-- Q12 new ninja
	do
		local d = Template.new()
		local r = Collection.grant(d, "tsumuji", 1000)
		local x = d.units.owned[r.uid]
		table.insert(out, line(r.kind == "new" and x and x.level == 1 and x.stars == 0 and x.src == "recruit" and d.units.seen.tsumuji == true and x.got == 1000 and #r.uid < 16 and Schema.validate(d),
			"m5collection/Q12 new ninja", `kind {r.kind}, uid {r.uid}, level {x and x.level}, stars {x and x.stars}, src {x and x.src}, seen {d.units.seen.tsumuji}`))
	end

	-- Q13 copy and star (Rare: 1, 2)
	do
		local d = Template.new()
		Collection.own(d, "okibi")
		local a = Collection.grant(d, "okibi")
		local b = Collection.grant(d, "okibi")
		local c = Collection.grant(d, "okibi")
		local ok = a.kind == "star" and a.stars == 1 and a.copies == 0 and b.kind == "copy" and b.stars == 1 and b.copies == 1 and b.need == 2
			and c.kind == "star" and c.stars == 2 and c.copies == 0 and (d.progress.stats.stars or 0) == 2 and Schema.validate(d)
		table.insert(out, line(ok, "m5collection/Q13 copy and star", `{a.kind} {a.stars}/{a.copies}, {b.kind} {b.stars}/{b.copies} of {b.need}, {c.kind} {c.stars}/{c.copies}`))
	end

	-- Q14 Common copies (2 for star 1)
	do
		local d = Template.new()
		local a = Collection.grant(d, "kaen")
		local b = Collection.grant(d, "kaen")
		table.insert(out, line(a.kind == "copy" and a.copies == 1 and b.kind == "star" and b.stars == 1 and b.copies == 0, "m5collection/Q14 Common copies", `{a.kind} {a.stars}/{a.copies}, {b.kind} {b.stars}/{b.copies}`))
	end

	-- Q15 past 5 stars: +200 koban for a Legendary, stars stay 5
	do
		local d = Template.new()
		Collection.own(d, "hinowa", 1, 5, 0)
		local k0, l0 = d.wallet.koban, d.lifetime.koban
		local r = Collection.grant(d, "hinowa")
		local _, x = Collection.find(d, "hinowa")
		table.insert(out, line(r.kind == "koban" and r.koban == 200 and d.wallet.koban == k0 + 200 and d.lifetime.koban == l0 + 200 and x.stars == 5 and x.copies == 0,
			"m5collection/Q15 past 5 stars", `kind {r.kind}, koban {k0} to {d.wallet.koban}, stars {x.stars}`))
		-- every rarity's refund
		local refunds = {}
		for _, id in { "kaen", "okibi", "noroshi" } do
			local dd = Template.new()
			Collection.own(dd, id, 1, 5, 0)
			table.insert(refunds, Collection.grant(dd, id).koban)
		end
		table.insert(out, line(refunds[1] == 20 and refunds[2] == 40 and refunds[3] == 80, "m5collection/refunds", `Common {refunds[1]}, Rare {refunds[2]}, Epic {refunds[3]}`))
	end

	-- Full climb: the copies in section 5 take each rarity from 0 to 5 stars exactly.
	do
		local bad = {}
		for _, rarity in Rarity.ORDER do
			local id
			for _, u in Units.list do
				if u.rarity == rarity then
					id = u.id
					break
				end
			end
			local d = Template.new()
			Collection.own(d, id, 1, 0, 0)
			local n, total = 0, 0
			for _, c in Rarity.COPIES[rarity] do
				total += c
			end
			while true do
				local r = Collection.grant(d, id)
				n += 1
				if r.stars == 5 or n > 40 then
					break
				end
			end
			if n ~= total then
				table.insert(bad, `{rarity} took {n}, want {total}`)
			end
		end
		table.insert(out, line(#bad == 0, "m5collection/star climb", if #bad == 0 then "30, 15, 9, 7 copies to 5 stars" else table.concat(bad, "; ")))
	end

	-- Validator additions and repair (5): unknown id, two of one id, stars 6, copies past need.
	do
		local d = Template.new()
		local ok0 = Schema.validate(d)
		local function fails(mut: (any) -> ()): boolean
			local x = Schema.copy(d)
			mut(x)
			return not (Schema.validate(x))
		end
		local f1 = fails(function(x)
			x.units.owned.u9 = { id = "nobody", level = 1, xp = 0, stars = 0, copies = 0 }
		end)
		local f2 = fails(function(x)
			x.units.owned.u9 = { id = "kaen", level = 1, xp = 0, stars = 0, copies = 0 }
		end)
		local f3 = fails(function(x)
			x.units.owned.u1.stars = 6
		end)
		local f4 = fails(function(x)
			x.units.owned.u1.copies = 2 -- Common star 1 needs 2: at most 1 banked
		end)
		local f5 = fails(function(x)
			x.recruit.pity.oath = -1
		end)
		table.insert(out, line(ok0 and f1 and f2 and f3 and f4 and f5, "m5collection/validator", `template ok {ok0}; rejects unknown {f1}, twice {f2}, stars 6 {f3}, copies {f4}, pity {f5}`))

		-- repair: fold two kaen (higher Level kept, copies summed and merged), drop unknown, clamp
		local x = Schema.copy(d)
		x.units.owned.u1 = { id = "kaen", level = 3, xp = 0, got = 0, src = "starter", stars = 0, copies = 1 }
		x.units.owned.u9 = { id = "kaen", level = 7, xp = 0, got = 0, src = "recruit", stars = 0, copies = 1 }
		x.units.owned.u8 = { id = "nobody", level = 1, xp = 0 }
		x.units.owned.u2.stars = 9
		x.loadout.slots = { "u1", "u9", "u8", "u3", "u4" }
		local fixes = Schema.repair(x, "test")
		local okAfter, why = Schema.validate(x)
		local k = x.units.owned.u9
		local good = okAfter and fixes >= 3 and x.units.owned.u1 == nil and x.units.owned.u8 == nil and k and k.level == 7 and k.stars == 1 and k.copies == 0
			and x.units.owned.u2.stars == 5 and x.loadout.slots[1] == "u9" and x.loadout.slots[2] == "" and x.loadout.slots[3] == ""
		table.insert(out, line(good, "m5collection/repair", `{fixes} fixes, valid {okAfter} {why or ""}; kaen L{k and k.level} {k and k.stars}* {k and k.copies}c; slots {table.concat(x.loadout.slots, ",")}`))

		-- a pre-M5 profile (no stars, copies, recruit.log) loads clean
		local old = Schema.copy(d)
		for _, u in old.units.owned do
			u.stars, u.copies = nil, nil
		end
		old.recruit = { pulls = 0, pity = {} }
		local loaded, lwhy = Schema.load(old, Template.VERSION)
		table.insert(out, line(loaded ~= nil and loaded.units.owned.u1.stars == 0 and loaded.units.owned.u1.copies == 0 and type(loaded.recruit.log) == "table",
			"m5collection/old profile loads", `loaded {loaded ~= nil} {lwhy or ""}`))
	end

	-- Q23 power: Level 6 with 2 stars is x1.18 (20 -> 24 neutral, 35 on Wind)
	do
		local p = Progress.power(6, 2)
		local n = math.floor(20 * p + 0.5)
		local w = math.floor(20 * p * 1.5 + 0.5)
		table.insert(out, line(math.abs(p - 1.18) < 1e-9 and n == 24 and w == 35 and math.abs(Progress.power(25, 5) - 1.68) < 1e-9 and Progress.round(20 * p) == 24,
			"m5collection/Q23 power", `power {p}, neutral {n}, Wind {w}; panel rounds to {Progress.round(20 * p)}; max {Progress.power(25, 5)}`))
	end
	return out
end

-- Q23 in a match: the real player's Kaen at Level 6 with 2 stars, placed through PlaceUnit.
function checks.m5power()
	local out = {}
	local p, prof = profileOf()
	if not prof then
		return { line(false, "m5power/Q23 damage with stars", "no profile") }
	end
	local M5Traits = require(script.Parent.M5Traits)
	local tapi = M5Traits.api
	local _, x = Collection.find(prof.data, "kaen")
	local keep = { level = x.level, stars = x.stars, copies = x.copies }
	Checks.api.newMatch()
	tapi.clearField()
	api.own("kaen", 6, 2, 0)
	Checks.api.coins(2000)
	local placed = Checks.api.place(H.SPOT.X, H.SPOT.Z, 0, "kaen")
	local t = placed.ok and tapi._towerFor(placed.id)
	local results = {}
	if t then
		for _, el in { "Earth", "Wind" } do
			local e = tapi.dummy("gaki", el, 100000, H.SPOT.X + 6, H.SPOT.Z)
			local hits = tapi._watch(function(h)
				tapi._gameFor(3, function()
					return #h > 0
				end)
			end)
			local a = tapi._of(hits, e.id)
			results[el] = a[1]
			require(ServerScriptService.Server.Match.Enemies).remove(e)
		end
	end
	local attrs = t and `{t.model:GetAttribute("OwnerLevel")}/{t.model:GetAttribute("OwnerStars")}` or "-"
	tapi.clearField()
	x.level, x.stars, x.copies = keep.level, keep.stars, keep.copies
	Save.main:touch(prof)
	Checks.api.newMatch()
	table.insert(out, line(placed.ok and results.Earth == 24 and results.Wind == 35 and attrs == "6/2",
		"m5power/Q23 damage with stars", `placed {placed.ok} {placed.code or ""}, OwnerLevel/Stars {attrs}, neutral {results.Earth}, Wind {results.Wind}`))
	return out
end

-- Q1 to Q4: the pure recruit tables ----------------------------------------------

function checks.m5odds()
	local out = {}
	-- Q1 weights
	local sums = {}
	local q1 = true
	for _, id in Recruit.TABLE_IDS do
		local s = 0
		for _, w in Recruit.TABLES[id] do
			s += w
		end
		table.insert(sums, `{id} {s}`)
		q1 = q1 and s == 10000
	end
	table.insert(out, line(q1, "m5odds/Q1 weights", table.concat(sums, ", ")))

	-- Q2 sheet equals roll: every table on every scroll sums to 100%, and each shown row is its
	-- exact chance (2 places, or 4 for the ones that do not end).
	local q2, worst, sample, unequal = true, 0, "", 0
	for _, lucky in { false, true } do
		for _, scroll in Recruit.SCROLLS do
			for _, id in Recruit.TABLE_IDS do
				local odds = Recruit.oddsList(id, scroll, lucky)
				local pct = Recruit.percentList(odds)
				local sum = 0
				local seen = {}
				for i, row in pct do
					sum += odds[i].bp
					local shown = tonumber(string.match(row.text, "^[%d%.]+")) or -1
					local diff = math.abs(shown * 100 - odds[i].bp)
					worst = math.max(worst, diff)
					if diff > 0.006 or row.unitId ~= odds[i].unitId then
						q2 = false
					end
					-- review L7: equal odds show the same digits
					local key = string.format("%.6f", odds[i].bp)
					if seen[key] and seen[key] ~= row.text then
						unequal += 1
						q2 = false
					end
					seen[key] = seen[key] or row.text
				end
				if math.abs(sum - 10000) > 1e-6 or #pct ~= 16 then
					q2 = false
				end
				if scroll == "scroll_fire" and id == "standard" and not lucky then
					local f = Recruit.featured(scroll)
					for _, row in pct do
						if row.unitId == f.legendary or row.unitId == f.epic or row.unitId == "kaen" or row.unitId == "okibi" then
							sample ..= `{row.unitId} {row.text} `
						end
					end
				end
			end
		end
	end
	table.insert(out, line(q2, "m5odds/Q2 sheet equals roll", `16 rows x 4 tables x 4 scrolls, plain and Luck, sum to 100%; worst rounding {string.format("%.5f", worst / 100)} points; equal odds with unequal digits {unequal}; {sample}`))

	-- Q3 rates and Q4 featured share
	local rng = Random.new(7)
	local N = 200000
	local off = Recruit.simulate(rng, N, false, "scroll_fire")
	local on = Recruit.simulate(Random.new(7), N, true, "scroll_fire")
	local function pctOf(s, r)
		return 100 * (s.byRarity[r] or 0) / s.n
	end
	local want = { Common = 60, Rare = 28, Epic = 9, Legendary = 3 }
	local wantOn = { Common = 56.7, Rare = 26.4, Epic = 12.3, Legendary = 4.6 }
	local q3, txt = true, {}
	for _, r in Rarity.ORDER do
		local a, b = pctOf(off, r), pctOf(on, r)
		q3 = q3 and math.abs(a - want[r]) <= 0.3 and math.abs(b - wantOn[r]) <= 0.5
		table.insert(txt, `{r} {string.format("%.2f", a)}/{string.format("%.2f", b)}`)
	end
	table.insert(out, line(q3, "m5odds/Q3 rates", `off/on: {table.concat(txt, ", ")}; tables {on.byTable.standard or 0}/{on.byTable.oath or 0}/{on.byTable.legend or 0}`))
	local f = Recruit.featured("scroll_fire")
	local legShare = 100 * (off.byUnit[f.legendary] or 0) / math.max(1, off.byRarity.Legendary or 0)
	local epShare = 100 * (off.byUnit[f.epic] or 0) / math.max(1, off.byRarity.Epic or 0)
	table.insert(out, line(math.abs(legShare - 50) <= 2 and math.abs(epShare - 50) <= 2, "m5odds/Q4 featured share",
		`{f.legendary} {string.format("%.1f", legShare)}% of Legendaries, {f.epic} {string.format("%.1f", epShare)}% of Epics`))

	-- Scroll clock and table order, pure (Q16, Q10 data side)
	local s0, el0, ends0 = Recruit.scrollAt(4 * 86400 + 5)
	local s1 = Recruit.scrollAt(5 * 86400)
	local s4 = Recruit.scrollAt(8 * 86400 + 100)
	local order = { Recruit.tableFor({ oath = 0, legend = 0 }, {}), Recruit.tableFor({ oath = 9, legend = 49 }, { firstCall = true }), Recruit.tableFor({ oath = 9, legend = 0 }, { firstCall = true }), Recruit.tableFor({ oath = 8, legend = 48 }, { firstCall = true }) }
	table.insert(out, line(s0 == "scroll_fire" and el0 == "Fire" and ends0 == 5 * 86400 and s1 == "scroll_wind" and s4 == "scroll_fire" and order[1] == "first" and order[2] == "legend" and order[3] == "oath" and order[4] == "standard",
		"m5odds/scroll clock and order", `{s0} ends {ends0}, next {s1}, day 8 {s4}; tables {table.concat(order, ", ")}`))
	return out
end

return { api = api, checks = checks, order = { "m5odds", "m5collection", "m5power" } }
