-- M4 S4 hook and checks (m4-spec 12.1 `grant`, 12.5 R1 to R11): the real grant on plain data.
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local Checks = require(script.Parent.Checks)
local Core = ServerScriptService.Server.Core
local Rewards = require(Core.Rewards)
local Save = require(Core.Save)
local Services = require(Core.Services)
local Template = require(Core.Profile.Template)

local line = Checks.line
local api, checks = {}, {}
local seq = 0

local function allPlaced(data)
	local placed = {}
	for _, uid in data.loadout.slots do
		if uid ~= "" then
			placed[uid] = 100
		end
	end
	return placed
end

-- grant <wavesCleared> <won> [difficulty]: the real grant for the local player, every squad
-- unit counted as placed, a new match id each call, then a checkpoint save.
function api.grant(waves: any, won: any, difficulty: string?)
	local p = assert(Players:GetPlayers()[1], "no player")
	local prof = assert(Save.of(p), "no profile")
	seq += 1
	local result, why = Rewards.grant(prof.data, {
		matchId = `dev-{seq}-{os.clock()}`, mapId = "crow_pine_pass", difficultyId = difficulty or "normal",
		wavesCleared = tonumber(waves) or 0, waveMax = 12, won = won == true or won == "true", friends = 0,
		placed = allPlaced(prof.data), playtime = 600,
	})
	Save.main:touch(prof)
	Save.main:saveNow(prof)
	return result or why
end

local function run(data, waves, won, diff, opts)
	seq += 1
	local o = opts or {}
	return Rewards.grant(data, {
		matchId = o.matchId or `chk-{seq}`, mapId = "crow_pine_pass", difficultyId = diff or "normal",
		wavesCleared = waves, waveMax = 12, won = won, friends = o.friends or 0,
		placed = o.placed or allPlaced(data), playtime = 500,
	})
end

function checks.rewards()
	local out = {}
	-- R1 Normal win.
	local d = Template.new()
	local r1 = run(d, 12, true, "normal")
	table.insert(out, line(r1.koban == 900 and r1.kobanBase == 600 and r1.firstClear == 300 and r1.clan.xp == 100 and r1.units[1].xp == 180,
		"rewards/R1 normal win", `koban {r1.kobanBase} + first clear {r1.firstClear}, clan {r1.clan.xp}, unit {r1.units[1].xp}`))
	-- R6 first clear once; R11 same match id twice.
	local r1b = run(d, 12, true, "normal")
	local again, why = Rewards.grant(d, { matchId = "chk-" .. seq, mapId = "crow_pine_pass", difficultyId = "normal", wavesCleared = 12, won = true, placed = allPlaced(d) })
	table.insert(out, line(r1b.firstClear == 0 and r1b.koban == 600, "rewards/R6 first clear once", `second win first clear {r1b.firstClear}`))
	table.insert(out, line(again == nil and why == "duplicate" and d.wallet.koban == 200 + 900 + 600 + 140, "rewards/R11 same match twice", `{why}, koban {d.wallet.koban}`))
	-- R2 loss after 5.
	local d2 = Template.new()
	local r2 = run(d2, 5, false, "normal")
	table.insert(out, line(r2.koban == 50 and r2.clan.xp == 25 and r2.units[1].xp == 50 and r2.firstClear == 0, "rewards/R2 loss", `{r2.koban}, {r2.clan.xp}, {r2.units[1].xp}`))
	-- R3 zero.
	local d3 = Template.new()
	local r3, w3 = run(d3, 0, false, "normal")
	table.insert(out, line(r3 == nil and w3 == "nothing" and #d3.ledger.matches == 0 and d3.wallet.koban == 200, "rewards/R3 zero", `{w3}, ledger {#d3.ledger.matches}`))
	-- R4 Nightfall.
	local d4 = Template.new()
	local r4 = run(d4, 12, true, "nightfall")
	table.insert(out, line(r4.kobanBase == 1350 and r4.firstClear == 675 and r4.clan.xp == 225 and r4.units[1].xp == 405, "rewards/R4 nightfall", `{r4.kobanBase} + {r4.firstClear}, {r4.clan.xp}, {r4.units[1].xp}`))
	-- R5 friend bonus: 1 friend 660, 3 friends 780 (cap), a failed check counts as none.
	local Social = Services.Social
	local a, b, c, e = 910001, 910002, 910003, 910004
	Social.setFriends(a, b, true)
	local t5 = os.clock()
	local one = Rewards.countFriends(a, { a, b })
	local yielded = os.clock() - t5 >= Social.latency * 0.8 -- the mock check yields like the web call
	Social.setFriends(a, c, true)
	Social.setFriends(a, e, true)
	local three = Rewards.countFriends(a, { a, b, c, e })
	Social.failing(true)
	local failed = Rewards.countFriends(a, { a, b, c, e })
	Social.failing(false)
	for _, x in { b, c, e } do
		Social.setFriends(a, x, false)
	end
	local d5a, d5b = Template.new(), Template.new()
	d5a.progress.maps.crow_pine_pass = { normal = { wins = 1 } }
	d5b.progress.maps.crow_pine_pass = { normal = { wins = 1 } }
	local r5a = run(d5a, 12, true, "normal", { friends = one })
	local r5b = run(d5b, 12, true, "normal", { friends = 5 })
	table.insert(out, line(yielded and one == 1 and three == 3 and failed == 0 and r5a.koban == 660 and r5b.koban == 780, "rewards/R5 friend bonus", `friends {one}, {three}, failed check {failed}; koban {r5a.koban}, cap {r5b.koban}; check yields {yielded}`))
	-- R7 unit level up (curve 7.2): +180 from new is Level 2 with 80; +405 more is Level 4 with 135
	-- (the spec's 35 is an arithmetic slip, A87: 585 total XP less 450 for Level 4).
	local d7 = Template.new()
	run(d7, 12, true, "normal")
	local u = d7.units.owned.u1
	local l2, x2 = u.level, u.xp
	run(d7, 12, true, "nightfall")
	table.insert(out, line(l2 == 2 and x2 == 80 and u.level == 4 and u.xp == 135, "rewards/R7 unit level up", `Level {l2} with {x2}, then Level {u.level} with {u.xp}`))
	-- R8 cap.
	local d8 = Template.new()
	d8.units.owned.u1.level = 25
	local r8 = run(d8, 12, true, "normal")
	table.insert(out, line(d8.units.owned.u1.level == 25 and d8.units.owned.u1.xp == 0 and r8.units[1].xp == 0, "rewards/R8 cap", `Level {d8.units.owned.u1.level}, xp {d8.units.owned.u1.xp}`))
	-- R9 clan level up: +100 twice from new is Level 2 with 50.
	local d9 = Template.new()
	d9.progress.maps.crow_pine_pass = { normal = { wins = 1 } }
	run(d9, 12, true, "normal")
	local r9 = run(d9, 12, true, "normal")
	table.insert(out, line(d9.clan.level == 2 and d9.clan.xp == 50 and r9.clan.levelBefore == 1 and r9.clan.levelAfter == 2, "rewards/R9 clan level up", `Level {d9.clan.level} with {d9.clan.xp}`))
	-- R10 unplaced unit: 0 XP and not listed.
	local d10 = Template.new()
	local r10 = run(d10, 12, true, "normal", { placed = { u1 = 50, u3 = 10 } })
	local ids = {}
	for _, x in r10.units do
		table.insert(ids, x.uid)
	end
	table.insert(out, line(#r10.units == 2 and d10.units.owned.u2.xp == 0 and d10.units.owned.u2.level == 1, "rewards/R10 unplaced unit", `listed {table.concat(ids, ",")}, u2 xp {d10.units.owned.u2.xp}`))
	-- Ledger cap.
	local dl = Template.new()
	for _ = 1, 25 do
		run(dl, 1, false, "normal")
	end
	table.insert(out, line(#dl.ledger.matches == 20, "rewards/ledger cap", `{#dl.ledger.matches} kept`))
	return out
end

return { api = api, checks = checks, order = { "rewards" } }
