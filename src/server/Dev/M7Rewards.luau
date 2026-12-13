-- M7 S3 hooks and checks (m7-spec 10.6, 16.17 RG2): the bundle grant, the inbox and the bonus
-- pool of the match reward, on plain profile tables.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local Checks = require(script.Parent.Checks)
local Core = ServerScriptService.Server.Core
local Rewards = require(Core.Rewards)
local Save = require(Core.Save)
local Schema = require(Core.Profile.Schema)
local Template = require(Core.Profile.Template)

local line = Checks.line
local api, checks = {}, {}

local function mine(): any
	local p = assert(Players:GetPlayers()[1], "no player")
	return assert(Save.of(p), "no profile")
end

-- give <json bundle>: the real bundle grant for the local player.
function api.give(json: string)
	return Rewards.deliver(mine(), HttpService:JSONDecode(json), "dev")
end

-- inbox | inbox claim <id> | inbox keep <id> <json bundle>
function api.inbox(op: string?, id: string?, json: string?)
	local prof = mine()
	if op == "claim" then
		local got = Rewards.claim(prof.data, id :: string)
		Save.main:touch(prof)
		return got or "no item"
	elseif op == "keep" then
		local added = Rewards.keep(prof.data, id :: string, "dev", HttpService:JSONDecode(json :: string), os.time())
		Save.main:touch(prof)
		return added
	end
	return prof.data.inbox
end

local seq = 0
local function run(data: any, extra: any?): any
	seq += 1
	local placed = {}
	for _, uid in data.loadout.slots do
		if uid ~= "" then
			placed[uid] = 100
		end
	end
	local info = {
		matchId = `m7-{seq}`, mapId = "crow_pine_pass", difficultyId = "normal", wavesCleared = 12, waveMax = 12,
		won = true, friends = 0, placed = placed, playtime = 500,
	}
	for k, v in extra or {} do
		info[k] = v
	end
	return (Rewards.grant(data, info))
end

function checks.m7rewards()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7rewards/{name}`, detail))
	end

	-- RG2: nothing owned, a Normal win on map 1. The first clear is on top of the 600.
	local d = Template.new()
	local r = run(d)
	add(r.koban - r.firstClear == 600 and r.clan.xp == 100 and r.units[1].xp == 180 and r.mats.iron == 30 and r.mats.cord == 8
		and r.bonus.purse == 0 and r.bonus.drum == 0 and r.clan.stipend == 0,
		"RG2 no bonuses", `koban {r.koban - r.firstClear}, clan {r.clan.xp}, unit {r.units[1].xp}, iron {r.mats.iron}, cord {r.mats.cord}`)

	-- Every bonus at once: they add, per reward.
	local b = Template.new()
	b.upgrades = { purse = 10, study = 20, tithe = 30, art_lore = 2 }
	b.clan.prestige = 3
	b.progress.maps.crow_pine_pass = { normal = { wins = 1, losses = 0, bestWave = 12, bestTime = 500, firstWin = 1 } }
	local x = run(b, { team = { bell = 0.25, drum = 0.5, wind = 0.5, patron = 0.1 } })
	-- koban 600 x (1 + 0.10 + 0.06 + 0.25); clan 100 x (1 + 0.5 + 0.1 + 0.1); unit 180 x (1 + 0.5 + 0.1 + 0.2)
	-- iron 30 x (1 + 0.5 + 0.3); cord 8 x 1.5
	add(x.koban == 846 and x.clan.xp == 170 and x.units[1].xp == 324 and x.mats.iron == 54 and x.mats.cord == 12,
		"bonuses add", `koban {x.koban}, clan {x.clan.xp}, unit {x.units[1].xp}, iron {x.mats.iron}, cord {x.mats.cord}`)

	local g = Template.new()
	local got = Rewards.give(g, { koban = 50, clanXp = 160, mats = { iron = 5 }, boosts = { drum = 2, nope = 1 }, looks = { "crest_wave", "crest_wave", "nope" }, rerolls = 5 })
	local after = 250 + (got.stipend or 0) -- the level stipend is slice S4's
	add(got.koban == 50 and g.wallet.koban == after and g.clan.level == 2 and g.items.stacks.iron == 5 and g.shop.boosts.drum.charges == 2
		and g.shop.boosts.nope == nil and #got.looks == 1 and g.flags.rerollBank == 5 and Schema.validate(g),
		"give", `koban {g.wallet.koban}, level {g.clan.level}, drum {g.shop.boosts.drum.charges}`)

	local neg = Rewards.give(g, { koban = -100, mats = { iron = -1 } })
	add(neg.koban == nil and g.wallet.koban == after and g.items.stacks.iron == 5, "give nothing negative", `koban {g.wallet.koban}`)

	local k = Template.new()
	for i = 1, Template.CAPS.inbox do
		Rewards.keep(k, `i{i}`, "dev", { koban = 1 }, i)
	end
	local dup = Rewards.keep(k, "i2", "dev", { koban = 1 }, 0)
	Rewards.keep(k, "last", "dev", { koban = 7 }, 99)
	local claimed = Rewards.claim(k, "last")
	add(not dup and #k.inbox == Template.CAPS.inbox - 1 and k.wallet.koban == 200 + 1 + 7 and claimed.koban == 7 and Rewards.claim(k, "last") == nil and Schema.validate(k),
		"inbox", `{#k.inbox} held, koban {k.wallet.koban}`)
	return out
end

return { api = api, checks = checks, order = { "m7rewards" } }
