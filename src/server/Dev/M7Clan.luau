-- M7 S4 to S7 hooks and checks (m7-spec 16.3 to 16.5): Clan Level, Training, the War Banner and
-- Renew the Oath. m7clan runs the real handlers on throwaway lobby bots. m7banner runs in the match
-- and puts the local player's ranks back.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Core = Server.Core
local Guard = require(Core.Guard)
local Rewards = require(Core.Rewards)
local Save = require(Core.Save)
local Schema = require(Core.Profile.Schema)
local Template = require(Core.Profile.Template)
local Shared = ReplicatedStorage.Shared
local Clan = require(Shared.Clan)
local Config = require(Shared.Config)
local Oath = require(Shared.Oath)
local Training = require(Shared.Training)

local Lobby = Server:FindFirstChild("Lobby")
local Match = Server:FindFirstChild("Match")
local ClanServer = Lobby and require(Lobby.Clan)
local Party = Lobby and require(Lobby.Party)
local Banner = Match and require(Match.Banner)
local LobbyRemotes = Lobby and require(Lobby.Remotes)
local Ranks = Core:FindFirstChild("Ranks") and require(Core.Ranks) -- S12, not on every branch

local line = Checks.line
local api, checks = {}, {}

local function player(): Player
	return assert(Players:GetPlayers()[1], "no player")
end

-- The local player, or a match bot or player by name.
local function entryNamed(who: string?): Instance
	if not who then
		return player()
	end
	if Match then
		for _, e in require(Match.Roster).list do
			if e.Name == who then
				return e
			end
		end
	end
	return assert(Players:FindFirstChild(who), `no player {who}`)
end

-- A bot gets a mock profile the first time a hook asks for one.
local function profileOf(e: Instance): any
	if not Save.of(e) then
		Save.main:join(e)
	end
	return assert(Save.of(e), "no profile")
end

local function call(handler: any, e: Instance, ...): { any }
	Guard.refill(e)
	local ok, code, _, data = handler(e, ...)
	return { ok = ok, code = code, data = data }
end

-- clan state | clan xp <n> | clan level <L> | clan name <first> <second>
function api.clan(op: string?, a: string?, b: string?)
	local e = player()
	local prof = profileOf(e)
	local c = prof.data.clan
	if op == "xp" then
		Rewards.deliver(prof, { clanXp = tonumber(a) }, "dev")
	elseif op == "level" then
		local level = assert(tonumber(a), "level")
		if level > c.level then -- through the real level-up path: unlocks and stipend
			Rewards.deliver(prof, { clanXp = Clan.total(level) - Clan.total(c.level) - c.xp }, "dev")
		else
			c.level, c.xp = level, 0
			Clan.sync(prof.data)
			Save.main:touch(prof)
		end
	elseif op == "name" then
		return call(assert(ClanServer, "no lobby").nameHandler, e, a, b)
	end
	return if ClanServer then ClanServer.state(prof.data) else prof.data.clan
end

-- train buy <track> [n] | train set <track> <rank> [player]
function api.train(op: string, track: string, n: any?, who: string?)
	if op == "set" then
		local prof = profileOf(entryNamed(who))
		prof.data.upgrades[track] = assert(tonumber(n), "rank")
		Save.main:touch(prof)
		if Banner then
			Banner.refresh()
		end
		return prof.data.upgrades
	end
	local out = {}
	for _ = 1, tonumber(n) or 1 do
		table.insert(out, call(assert(ClanServer, "no lobby").trainHandler, player(), track))
	end
	return out
end

-- oath renew
function api.oath()
	local e = player()
	return call(assert(ClanServer, "no lobby").oathHandler, e, profileOf(e).data.clan.level)
end

-- art buy <id>
function api.art(_: string, id: string)
	return call(assert(ClanServer, "no lobby").artHandler, player(), id)
end

-- marks <n>
function api.marks(n: any)
	local prof = profileOf(player())
	prof.data.clan.marks = assert(tonumber(n), "marks")
	Save.main:touch(prof)
	return prof.data.clan.marks
end

-- banner | banner retake
function api.banner(op: string?)
	assert(Banner, "no match")
	if op == "retake" then
		Banner.reset()
	end
	local out = {}
	for _, name in { "BannerSteel", "BannerGates", "BannerChest", "BannerCeiling", "BannerFrom" } do
		out[name] = workspace:GetAttribute(name)
	end
	return out
end

---------------------------------------------------------------------------

local nextId = 0

local function won(data: any): any
	data.progress.maps.crow_pine_pass = { normal = { wins = 1, losses = 0, bestWave = 12, bestTime = 500, firstWin = 1 } }
	return (Rewards.grant(data, {
		matchId = `clan-{HttpService:GenerateGUID(false)}`, mapId = "crow_pine_pass", difficultyId = "normal",
		wavesCleared = 12, waveMax = 12, won = true, friends = 0, placed = {}, playtime = 500,
	}))
end

local function count(t: any): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local function json(v: any): string
	return HttpService:JSONEncode(v)
end

function checks.m7clan()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7clan/{name}`, detail))
	end
	if not ClanServer then
		add(true, "skipped", "no lobby in this build")
		return out
	end

	local bots: { Instance } = {}
	-- A fresh lobby bot at Clan Level `level` (through the real level-up path).
	local function fresh(level: number?): (Instance, any, any)
		nextId += 1
		local b = Instance.new("Folder")
		b.Name = `Clan{nextId}`
		b:SetAttribute("UserId", -7100000 - nextId)
		b:SetAttribute("Scene", "Lobby")
		b.Parent = ServerStorage
		table.insert(bots, b)
		Save.main:join(b)
		local prof = assert(Save.of(b), "no profile")
		if level and level > 1 then
			Rewards.deliver(prof, { clanXp = Clan.total(level) }, "check")
		end
		return b, prof, prof.data
	end

	local ok, err = pcall(function()
		-- 16.3 Clan Level
		local _, _, d1 = fresh()
		Rewards.give(d1, { clanXp = 150 })
		add(d1.clan.level == 2 and d1.wallet.koban == 340 and d1.clan.unlocks.orders_daily == true,
			"CL1 level 2", `level {d1.clan.level}, koban {d1.wallet.koban}`)

		local d2 = Template.new()
		Rewards.clanXp(d2, 11400)
		local missing = {}
		for _, u in Clan.upTo(20) do
			if not d2.clan.unlocks[u.id] then
				table.insert(missing, u.id)
			end
		end
		add(d2.clan.level == 20 and #missing == 0 and d2.clan.unlocks.oath and d2.wallet.koban == 200 + 6080,
			"CL2 level 20", `level {d2.clan.level}, koban {d2.wallet.koban}, missing {table.concat(missing, ",")}`)

		-- A level's looks are owned, so LooksEquip accepts them; a renewal keeps them.
		local d9 = Template.new()
		Rewards.clanXp(d9, Clan.total(10))
		local owned = d9.shop.cosmetics.owned
		add(owned.crest_pines == true and owned.dye_indigo == true and owned.title_gatekeeper == true and owned.mark_inkring == nil,
			"level looks owned", `{count(owned)} at level 10`)

		local d3 = Template.new()
		d3.clan.level, d3.clan.unlocks, d3.flags.m7Sync = 9, {}, nil
		local loaded, why = Schema.load(HttpService:JSONDecode(json(d3)), 1)
		add(loaded ~= nil and count(loaded.clan.unlocks) == #Clan.upTo(9) and loaded.clan.unlocks.train_3 == true
			and loaded.wallet.koban == 200 and loaded.flags.m7Sync == true,
			"CL3 old save", why or `{count(loaded and loaded.clan.unlocks or {})} unlocks`)

		local b5 = fresh()
		local g = call(ClanServer.getHandler, b5).data
		local ids = {}
		for _, row in (g and g.next or {}) do
			table.insert(ids, row.id)
		end
		add(table.concat(ids, ",") == "orders_daily,train_1,clan_name", "CL5 next rows", table.concat(ids, ","))

		local b6, _, d6 = fresh(3)
		local n1 = call(ClanServer.nameHandler, b6, "crow", "pine")
		local n2 = call(ClanServer.nameHandler, b6, "crow", "<script>")
		add(n1.ok and d6.clan.name == "crow|pine" and not n2.ok and n2.code == "BAD_NAME", "SO6 clan name", `{d6.clan.name}, {n2.code}`)

		-- CL4: a locked tab has no button, so the call is forged. OrderClaim comes with slice S9.
		local claim = LobbyRemotes.handlers.OrderClaim
		if claim then
			local b4 = fresh()
			local before = b4:GetAttribute("Forged") or 0
			local r = call(claim, b4, "daily", "d_win")
			add(r.code == "LOCKED" and b4:GetAttribute("Forged") == before + 1, "CL4 locked Orders", `{r.code}, forged {b4:GetAttribute("Forged")}`)
		else
			add(true, "CL4 skipped, no OrderClaim in this build", "")
		end

		-- 16.4 Training
		local t, _, dt = fresh(3)
		dt.wallet.koban = 300
		local r1 = call(ClanServer.trainHandler, t, "steel")
		local r2 = call(ClanServer.trainHandler, t, "steel")
		add(r1.ok and dt.upgrades.steel == 1 and dt.wallet.koban == 0 and r2.code == "NO_KOBAN", "TR1 buy", `rank {dt.upgrades.steel}, koban {dt.wallet.koban}, then {r2.code}`)
		local r3 = call(ClanServer.trainHandler, t, "gates")
		local r4 = call(ClanServer.trainHandler, t, "speed")
		add(r3.code == "LOCKED" and r4.code == "BAD_TRACK", "TR2 locked", `{r3.code}, {r4.code}`)
		dt.wallet.koban = 1000
		ClanServer.failValidate = true
		local r5 = call(ClanServer.trainHandler, t, "steel")
		add(r5.code == "ERROR" and Save.of(t).data.upgrades.steel == 1 and Save.of(t).data.wallet.koban == 1000,
			"rollback", `{r5.code}, rank {Save.of(t).data.upgrades.steel}, koban {Save.of(t).data.wallet.koban}`)

		local d7 = Template.new()
		d7.upgrades.purse = 20
		local g7 = won(d7)
		add(g7.koban == 720 and math.abs(g7.bonus.purse - 0.2) < 1e-9, "TR3 Full Purse", `koban {g7.koban}`)

		local h, _, dh = fresh(3)
		dh.upgrades.art_thrift, dh.wallet.koban = 5, 240
		local r6 = call(ClanServer.trainHandler, h, "steel")
		add(r6.ok and dh.wallet.koban == 0, "thrift", `paid to {dh.wallet.koban}`)

		-- 16.5 Oath
		local o1, p1 = fresh(19)
		local x1 = call(ClanServer.oathHandler, o1, 19)
		add(not x1.ok and (x1.code == "LOCKED" or x1.code == "LOW_LEVEL") and p1.data.clan.level == 19 and p1.data.clan.prestige == 0, "OA1 too low", `{x1.code}`)

		local o2, p2 = fresh(23)
		p2.data.upgrades = { steel = 18, purse = 9 }
		p2.data.wallet.koban = 5000
		local totalXp, unlocks, units, maps = p2.data.clan.totalXp, count(p2.data.clan.unlocks), json(p2.data.units), json(p2.data.progress.maps)
		local x3 = call(ClanServer.oathHandler, o2, 22)
		add(x3.code == "STALE" and p2.data.clan.level == 23, "OA3 stale", `{x3.code}`)
		local x2 = call(ClanServer.oathHandler, o2, 23)
		local c, led = p2.data.clan, p2.data.ledger.oath
		add(x2.ok and c.level == 1 and c.xp == 0 and (p2.data.upgrades.steel or 0) == 0 and (p2.data.upgrades.purse or 0) == 0
			and p2.data.wallet.koban == 5000 and c.marks == 8 and c.prestige == 1 and c.totalXp == totalXp
			and count(c.unlocks) == unlocks and json(p2.data.units) == units and json(p2.data.progress.maps) == maps
			and led ~= nil and led.level == 23 and led.marks == 8 and led.ranks.steel == 18 and Schema.validate(p2.data),
			"OA2 renew", `level {c.level}, marks {c.marks}, oaths {c.prestige}, koban {p2.data.wallet.koban}`)
		local again = call(ClanServer.oathHandler, o2, 1)
		add(again.code == "LOW_LEVEL", "no second renewal", `{again.code}`)
		Rewards.deliver(p2, { clanXp = 150 }, "check")
		add(p2.data.wallet.koban == 5140, "stipend paid again", `koban {p2.data.wallet.koban}`)

		-- OA8: Renown is all clan XP ever earned, so a renewal does not move it.
		local o8, p8 = fresh(20)
		local function renown(data: any): number
			return if Ranks then Ranks.value(data, "renown", Ranks.week()) else data.clan.totalXp
		end
		local was = renown(p8.data)
		local x8 = call(ClanServer.oathHandler, o8, 20)
		add(x8.ok and was == Clan.total(20) and renown(p8.data) == was, "OA8 Renown",
			`{was} then {renown(p8.data)} ({if Ranks then "board value" else "totalXp, no Ranks in this build"})`)

		local o4, p4 = fresh(20)
		p4.data.upgrades = { steel = 18, art_memory = 3 }
		local x4 = call(ClanServer.oathHandler, o4, 20)
		add(x4.ok and p4.data.upgrades.steel == 5 and p4.data.upgrades.art_memory == 3, "OA4 Lasting Memory", `steel {p4.data.upgrades.steel}`)

		local d8 = Template.new()
		d8.clan.prestige = 3
		local g8 = won(d8)
		add(g8.koban == 636 and math.abs(g8.bonus.oath - 0.06) < 1e-9, "OA5 Oath koban", `koban {g8.koban}`)

		local a, _, da = fresh()
		local no = call(ClanServer.artHandler, a, "art_order")
		da.clan.prestige, da.clan.marks = 1, 9
		local short = call(ClanServer.artHandler, a, "art_order")
		da.clan.marks = 10
		local bought = call(ClanServer.artHandler, a, "art_order")
		local maxed = call(ClanServer.artHandler, a, "art_order")
		local bad = call(ClanServer.artHandler, a, "art_power")
		add(no.code == "LOCKED" and short.code == "NO_MARKS" and bought.ok and da.clan.marks == 0 and Oath.extraOrders(da.upgrades) == 1
			and maxed.code == "MAXED" and bad.code == "BAD_ART",
			"OA6 Arts", `{no.code}, {short.code}, {bought.ok}, {maxed.code}, {bad.code}`)

		-- FB7: no remote takes a rank. An extra argument is forged and changes nothing.
		local f, fp = fresh(23)
		fp.data.upgrades = { steel = 3 }
		fp.data.wallet.koban = 100000
		local codes = {
			call(ClanServer.trainHandler, f, "steel", 30).code,
			call(ClanServer.artHandler, f, "art_thrift", 5).code,
			call(ClanServer.getHandler, f, 30).code,
			call(ClanServer.oathHandler, f, 23, 30).code,
			call(ClanServer.nameHandler, f, "crow", "pine", 30).code,
		}
		local allBad = true
		for _, code in codes do
			allBad = allBad and code == "BAD_ARGS"
		end
		add(allBad and fp.data.upgrades.steel == 3 and fp.data.upgrades.art_thrift == nil and fp.data.wallet.koban == 100000 and fp.data.clan.level == 23,
			"FB7 forged ranks", table.concat(codes, ","))

		-- FB8, the data behind the Mission screen row: the team of FB3 (steel 8 and steel 0).
		local m8, mp = fresh()
		local m0 = fresh()
		mp.data.upgrades = { steel = 8 }
		Party.create(m8, nil)
		local joined = Party.join(Party.of(m8), m0, true)
		local row = Party.view(Party.of(m8))
		add(joined and row.difficulty == "normal" and row.banner.steel == 8 and row.banner.ceiling == 10, "FB8 banner data",
			`steel {row.banner.steel}, ceiling {row.banner.ceiling} on {row.difficulty}`)
		Party.forget(m0)
		Party.forget(m8)

		local o7, p7 = fresh(20)
		Party.create(o7, nil)
		local x7 = call(ClanServer.oathHandler, o7, 20)
		add(x7.code == "BAD_STATE" and p7.data.clan.level == 20, "OA7 in a party", `{x7.code}`)
		p7.data.upgrades.steel = 30
		local view = Party.view(Party.of(o7))
		add(view.banner ~= nil and view.banner.steel == Training.ceil(30, view.difficulty), "party banner row", `steel {view.banner and view.banner.steel} on {view.difficulty}`)
		Party.forget(o7)
	end)
	if not ok then
		add(false, "error", tostring(err))
	end
	ClanServer.failValidate = false
	for _, b in bots do
		Party.forget(b)
		Guard.forget(b)
		Save.main:leave(b)
		b:Destroy()
	end
	return out
end

function checks.m7banner()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7banner/{name}`, detail))
	end
	if not Banner then
		add(true, "skipped", "no match in this build")
		return out
	end
	local Debug = require(Match.Debug)
	local Economy = require(Match.Economy)
	local Gates = require(Match.Gates)
	local Roster = require(Match.Roster)
	local Towers = require(Match.Towers)
	local Waves = require(Match.Waves)

	local me = player()
	if not Roster.has(me) then
		add(false, "setup", "run from the match scene")
		return out
	end
	local mine = profileOf(me).data
	local saved = table.clone(mine.upgrades)
	local diff = workspace:GetAttribute("Difficulty")
	local bots: { Instance } = {}

	local function bot(name: string, ranks: { [string]: number }): Instance
		local b = assert(Debug.addBot(name), "team is full")
		table.insert(bots, b)
		profileOf(b).data.upgrades = ranks
		return b
	end
	local function drop(b: Instance)
		table.remove(bots, table.find(bots, b) :: number)
		Save.main:leave(b)
		Debug.removeBot(b)
	end
	local function new(difficulty: string)
		Checks.api.newMatch()
		workspace:SetAttribute("Difficulty", difficulty)
		Banner.reset()
	end
	-- A tier 1 Kaen's shot at Level 1 with no gear.
	local function kaen(): number
		return math.floor(20 * Towers.power({ ownerLevel = 1, ownerStars = 0, gearDamage = 0 }) + 0.5)
	end
	local function attr(name: string): any
		return workspace:GetAttribute(name)
	end

	local ok, err = pcall(function()
		mine.upgrades.steel, mine.upgrades.gates, mine.upgrades.chest = 0, 0, 0
		new("normal")
		add(attr("BannerSteel") == 0 and attr("BannerGates") == 0 and attr("BannerChest") == 0 and kaen() == 20
			and Economy.coins(me) == Config.START_COINS, "RG1 no ranks", `kaen {kaen()}, coins {Economy.coins(me)}`)

		local vet = bot("Vet", { steel = 30, gates = 10, chest = 10 })
		Banner.reset()
		local from = HttpService:JSONDecode(attr("BannerFrom"))
		add(attr("BannerSteel") == 10 and attr("BannerCeiling") == 10 and from.steel == "Vet" and kaen() == 22,
			"FB1 Normal ceiling", `steel {attr("BannerSteel")}, kaen {kaen()}, from {from.steel}`)
		local gate = Gates.list[1]
		local want = math.floor(gate.data.startHp * Gates.factor * 1.10 + 0.5)
		add(attr("BannerGates") == 10 and gate.max == want and gate.hp == want, "FB4 gates", `max {gate.max} want {want}`)
		local coins = math.floor(Config.START_COINS * 1.10 / 5 + 0.5) * 5
		add(Economy.coins(me) == coins and Economy.coins(vet) == coins, "FB5 start coins", `{Economy.coins(me)} and {Economy.coins(vet)}, want {coins}`)

		workspace:SetAttribute("Difficulty", "hard")
		Banner.publish()
		local hard, hardKaen = attr("BannerSteel"), kaen()
		workspace:SetAttribute("Difficulty", "nightfall")
		Banner.publish()
		add(hard == 25 and hardKaen == 25 and attr("BannerSteel") == 30 and kaen() == 26 and attr("BannerCeiling") == nil,
			"FB2 Hard and Nightfall", `{hard} ({hardKaen}), {attr("BannerSteel")} ({kaen()})`)
		workspace:SetAttribute("Difficulty", "normal")
		Banner.publish()

		drop(vet)
		add(attr("BannerSteel") == 10, "leaver in the vote", `steel {attr("BannerSteel")}`)

		mine.upgrades.steel = 8
		new("normal")
		bot("Pal", { steel = 0 })
		add(attr("BannerSteel") == 8 and kaen() == math.floor(20 * 1.08 + 0.5), "FB3 shared", `steel {attr("BannerSteel")}, kaen {kaen()}`)
		drop(bots[1])

		mine.upgrades.steel = 0
		new("normal")
		local v2 = bot("Vet", { steel = 30, chest = 10 })
		Banner.reset()
		Waves.startWave(1)
		drop(v2)
		bot("Late", { steel = 0, chest = 40 })
		add(attr("BannerSteel") == 10 and attr("BannerChest") == 10, "FB6 fixed at wave 1", `steel {attr("BannerSteel")}, chest {attr("BannerChest")}`)
		while #bots > 0 do
			drop(bots[1])
		end

		-- FB1, solo, with a real shot: a tier 1 Kaen at Level 1 on a neutral dummy.
		mine.upgrades.steel = 30
		new("normal")
		Debug.noDamage = false
		local dummy = Checks.api.dummy("gaki", "Earth", 1000, -40, -90)
		local tower = Towers.devPlace(me.UserId, "kaen", Vector3.new(-50, 0, -90), 1)
		local H = Checks.helpers
		H.waitFor(function()
			return tower.hits > 0
		end, H.realTime(3) + 2)
		add(tower.hits > 0 and tower.damage == 22 * tower.hits and 1000 - dummy.hp == tower.damage, "FB1 real hit",
			`{tower.hits} hit(s), {tower.damage} damage, dummy at {dummy.hp}`)
	end)
	if not ok then
		add(false, "error", tostring(err))
	end
	for _, b in table.clone(bots) do
		drop(b)
	end
	mine.upgrades = saved
	new(diff or "normal")
	return out
end

return { api = api, checks = checks, order = { "m7clan", "m7banner" } }
