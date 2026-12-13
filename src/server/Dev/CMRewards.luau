-- Rewards per island (clan-map-spec 11.2, T7 to T11): `run cmrewards`. The real grant on plain
-- profile tables.
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Core = ServerScriptService.Server.Core
local Rewards = require(Core.Rewards)
local Template = require(Core.Profile.Template)

local line = Checks.line
local api, checks = {}, {}
local seq = 0

local function run(data: any, extra: any?): any
	seq += 1
	local placed = {}
	for _, uid in data.loadout.slots do
		if uid ~= "" then
			placed[uid] = 100
		end
	end
	local info: any = {
		matchId = `cm-{seq}-{os.clock()}`, mapId = "crow_pine_pass", difficultyId = "normal", wavesCleared = 12, waveMax = 12,
		won = true, friends = 0, placed = placed, playtime = 500,
	}
	for k, v in extra or {} do
		info[k] = v
	end
	return (Rewards.grant(data, info))
end

local function wins(data: any, id: string, diff: string): number
	local m = data.progress.maps[id]
	local row = m and m[diff]
	return row and row.wins or 0
end

function checks.cmrewards()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `cmrewards/{name}`, detail))
	end

	-- T7 a main island pays as the map did.
	local d = Template.new()
	local r = run(d)
	add(r.koban == 900 and r.firstClear == 300 and r.clan.xp == 100 and r.mats.iron == 30 and r.mats.cord == 8
		and r.island.id == "crow_pine_pass" and r.bundle == nil and wins(d, "crow_pine_pass", "normal") == 1,
		"T7 main unchanged", `koban {r.koban}, clan {r.clan.xp}, iron {r.mats.iron}, cord {r.mats.cord}`)

	-- T8 a side island.
	local d2 = Template.new()
	local s = run(d2, { islandId = "crow_mossback" })
	local last = d2.ledger.last
	add(s.koban - s.firstClear == 660 and s.firstClear == 330 and wins(d2, "crow_mossback", "normal") == 1 and d2.progress.maps.crow_pine_pass == nil
		and d2.items.stacks.horn_earth == 2 and last.islandId == "crow_mossback" and last.bundle ~= nil and last.bundle.mats.horn_earth == 2
		and last.waves == 12 and last.firstClear == 330,
		"T8 side island", `koban {s.koban - s.firstClear} + {s.firstClear}, horns {d2.items.stacks.horn_earth}`)

	-- T9 the bundle once; a loss pays none.
	local again = run(d2, { islandId = "crow_mossback", difficultyId = "hard" })
	local d3 = Template.new()
	local lost = run(d3, { islandId = "crow_mossback", won = false, wavesCleared = 5 })
	add(again.bundle == nil and d2.items.stacks.horn_earth == 2 and lost.bundle == nil and d3.items.stacks.horn_earth == nil,
		"T9 bundle once", `second {again.bundle}, loss {lost.bundle}`)

	-- T10 what a first Normal win opens.
	local d4 = Template.new()
	run(d4)
	local opened = table.clone(d4.ledger.last.opened)
	table.sort(opened)
	run(d4)
	add(table.concat(opened, ",") == "bamboo_marsh,crow_hollow,crow_mossback" and #d4.ledger.last.opened == 0,
		"T10 opened", `{table.concat(opened, ",")}; again {#d4.ledger.last.opened}`)

	-- T11 a bad island id falls back to the arena's main island.
	local d5 = Template.new()
	local a = run(d5, { islandId = "nope" })
	local b = run(d5, { islandId = 7 })
	local c = run(d5, { islandId = "marsh_ford" }) -- another arena
	add(a ~= nil and b ~= nil and c ~= nil and a.island.id == "crow_pine_pass" and b.island.id == "crow_pine_pass" and c.island.id == "crow_pine_pass"
		and d5.progress.maps.marsh_ford == nil and wins(d5, "crow_pine_pass", "normal") == 3,
		"T11 bad island", `{a.island.id}, {b.island.id}, {c.island.id}`)

	return out
end

return { api = api, checks = checks, order = { "cmrewards" } }
