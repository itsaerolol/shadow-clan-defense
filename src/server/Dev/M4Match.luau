-- M4 S5 hooks and checks (m4-spec 12.1 `endMatch`, 12.5 R12 to R15, R17, 12.4 T13): the match
-- reads the profile. Old checks keep passing (T15) with the starter squad.
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Save = require(Server.Core.Save)
local Services = require(Server.Core.Services)
local Match = Server.Match
local Debug = require(Match.Debug)
local Enemies = require(Match.Enemies)
local Towers = require(Match.Towers)
local Waves = require(Match.Waves)
local Difficulties = require(game:GetService("ReplicatedStorage").Shared.Difficulties)
local Guard = require(Match.Guard)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}

local function progression()
	return Debug.hooks.progression
end

-- endMatch won|lost: finish the running match now through the real end path.
function api.endMatch(result: string)
	local r = if result == "won" or result == "Won" then "Won" else "Lost"
	Waves.finishNow(r)
	return r
end

-- difficulty <id>: the running match's difficulty (the ticket sets it from S12).
function api.difficulty(id: string)
	workspace:SetAttribute("Difficulty", id)
	return id
end

local function setLevel(p: Player, uid: string, level: number)
	local prof = Save.of(p)
	prof.data.units.owned[uid].level = level
	prof.data.units.owned[uid].xp = 0
	Save.main:touch(prof)
	progression().sendLoadout(p)
end

-- setLevel <uid> <level>: the local player's saved unit level, and a fresh Loadout.
function api.setLevel(uid: string, level: any)
	local p = assert(Checks.player(), "no player")
	setLevel(p, uid, tonumber(level) or 1)
	return level
end

function checks.m4match()
	local out = {}
	local A = Checks.api
	local p = assert(Checks.player(), "no player")
	local prof = assert(Save.of(p), "no profile")

	-- R12 damage: a Level 6 Kaen at tier 1 deals 22 to a neutral oni and 33 to a Wind oni.
	setLevel(p, "u1", 6)
	A.newMatch()
	A.coins(5000)
	Enemies.frozen = true
	local k = A.place(H.LANE3.X, H.LANE3.Z, 0, "kaen")
	local t = k.ok and H.towerFor(k.id)
	local got = {}
	for _, el in { "Earth", "Wind" } do
		local e = Debug.spawn("gaki", el, 10000, 120)
		local hits = H.watchHits(function(h)
			H.waitFor(function()
				return #h > 0
			end, H.realTime(3))
		end)
		got[el] = hits[1] and hits[1].amount
		Enemies.remove(e)
	end
	Enemies.frozen = false
	table.insert(out, line(t and t.model:GetAttribute("OwnerLevel") == 6 and got.Earth == 22 and got.Wind == 33, "m4match/R12 level damage", `OwnerLevel {t and t.model:GetAttribute("OwnerLevel")}, neutral {got.Earth}, Wind {got.Wind}`))
	setLevel(p, "u1", 1)

	-- R15 a unit id not in the squad: refused UNKNOWN_UNIT, logged forged.
	A.newMatch()
	A.coins(5000)
	local slots = prof.data.loadout.slots
	local saved = slots[2]
	slots[2] = ""
	local f0 = p:GetAttribute("Forged") or 0
	local ok15, code15 = Debug.call(p, "PlaceUnit", "soyo", H.SPOT, 0)
	slots[2] = saved
	table.insert(out, line(not ok15 and code15 == "UNKNOWN_UNIT" and (p:GetAttribute("Forged") or 0) == f0 + 1, "m4match/R15 unit not in squad", `-> {code15}, forged +{(p:GetAttribute("Forged") or 0) - f0}`))

	-- R14 difficulty at spawn, read from Difficulties (m6-spec 7.2 retuned M4's 1.6 and 2.4 to 1.4 and 1.8).
	local base = Debug.spawn("gaki", "Fire", 1, 5)
	local hp1, sp1 = base.maxHp, Enemies.speed(base)
	Enemies.remove(base)
	api.difficulty("hard")
	local hard = Debug.spawn("gaki", "Fire", 1, 5)
	local hp2 = hard.maxHp
	Enemies.remove(hard)
	api.difficulty("nightfall")
	local night = Debug.spawn("gaki", "Fire", 1, 5)
	local hp3, sp3 = night.maxHp, Enemies.speed(night)
	Enemies.remove(night)
	api.difficulty("normal")
	table.insert(out, line(hp2 == math.floor(hp1 * Difficulties.byId.hard.hp + 0.5) and hp3 == math.floor(hp1 * Difficulties.byId.nightfall.hp + 0.5) and math.abs(sp3 - sp1 * Difficulties.byId.nightfall.speed) < 1e-6,
		"m4match/R14 difficulty", `HP {hp1}, {hp2}, {hp3}; speed {sp1} -> {string.format("%.2f", sp3)}`))

	-- R17 checkpoint, plus the grant at the real match end: place, clear 3 waves, win.
	A.newMatch()
	A.coins(5000)
	local before = prof.data.wallet.koban
	A.place(H.LANE3.X, H.LANE3.Z, 0, "kaen")
	Waves.cleared = 12
	api.endMatch("won")
	local last = progression().last[p.UserId]
	task.wait(0.3)
	local env = Services.Store:dump(prof.key)
	table.insert(out, line(last ~= nil and last.won and prof.data.wallet.koban > before and env.data.wallet.koban == prof.data.wallet.koban and #last.units == 1 and last.units[1].uid == "u1",
		"m4match/R17 checkpoint", `koban {before} -> {prof.data.wallet.koban}, stored {env.data.wallet.koban}, units {last and #last.units}`))

	-- T13 leave mid-match after 3 waves: 30 koban, 15 clan XP, 30 unit XP, then released.
	local bot = Debug.addBot("Leaver")
	local fake = Save.main:load(bot:GetAttribute("UserId"), bot)
	A.newMatch()
	Debug.setCoins(bot, 5000)
	Debug.call(bot, "PlaceUnit", "kaen", H.SPOT, 0)
	local Progression = progression()
	-- A bot has no loadout; give its tower the saved uid the way a player's would have.
	for _, tw in Towers.list do
		if tw.ownerId == bot:GetAttribute("UserId") then
			tw.uid = "u1"
		end
	end
	Waves.startWave(1)
	Waves.cleared = 3
	local k0, c0, x0 = fake.data.wallet.koban, fake.data.clan.xp, fake.data.units.owned.u1.xp
	local rel = Save.main:leave(bot)
	local env13 = Services.Store:dump(fake.key)
	table.insert(out, line(fake.data.wallet.koban - k0 == 30 and fake.data.clan.xp - c0 == 15 and fake.data.units.owned.u1.xp - x0 == 30 and rel == "ok" and env13.lock == nil and env13.data.wallet.koban == fake.data.wallet.koban,
		"m4match/T13 leave mid-match", `+{fake.data.wallet.koban - k0} koban, +{fake.data.clan.xp - c0} clan, +{fake.data.units.owned.u1.xp - x0} unit, release {rel}`))
	Debug.removeBot(bot)

	-- R2 (review H2): friend checks yield (mock 0.3 s each). They run at wave 1; the grant at the
	-- end runs for everyone in one frame, so a leave right after it keeps the reward.
	local Social = Services.Social
	Social.latency = 0.3
	local b1, b2 = Debug.addBot("Pal"), Debug.addBot("Quick")
	b1:SetAttribute("UserId", 930001) -- positive ids: the friend count skips bots' negative ones
	b2:SetAttribute("UserId", 930002)
	local f1 = Save.main:load(b1:GetAttribute("UserId"), b1)
	local f2 = Save.main:load(b2:GetAttribute("UserId"), b2)
	Social.setFriends(p.UserId, b1:GetAttribute("UserId"), true)
	A.newMatch()
	Waves.startWave(1)
	local looked = H.waitFor(function()
		return Progression.current.friends[p.UserId] ~= nil and Progression.current.friends[b2:GetAttribute("UserId")] ~= nil
	end, 5)
	Waves.cleared = 12
	local id2 = workspace:GetAttribute("MatchId")
	local k2 = f2.data.wallet.koban
	api.endMatch("won")
	-- Straight after: every grant is done (no yield happened inside finish).
	local lp, l1, l2 = Progression.last[p.UserId], Progression.last[b1:GetAttribute("UserId")], Progression.last[b2:GetAttribute("UserId")]
	local sameFrame = lp ~= nil and l1 ~= nil and l2 ~= nil and lp.matchId == id2 and l1.matchId == id2 and l2.matchId == id2
	local rel2 = Save.main:leave(b2)
	local env2 = Services.Store:dump(f2.key)
	table.insert(out, line(looked and sameFrame and (lp.friendBonus or 0) > 0 and (l2.friendBonus or 0) == 0 and rel2 == "ok" and env2.data.wallet.koban == k2 + l2.koban,
		"m4match/H2 friend checks before the grant", `looked up {looked}, all granted in the end frame {sameFrame} ({lp and lp.matchId == id2}/{l1 and l1.matchId == id2}/{l2 and l2.matchId == id2}), friends {Progression.current.friends[p.UserId]}, bonus p {lp and lp.friendBonus} b2 {l2 and l2.friendBonus}, stored {env2.data.wallet.koban} want {k2 + (l2 and l2.koban or 0)}`))
	Save.main:leave(b1)
	Social.setFriends(p.UserId, b1:GetAttribute("UserId"), false)
	Social.latency = 0.05
	Debug.removeBot(b1)
	Debug.removeBot(b2)
	local _f = f1
	local _ = Progression
	local _g = Guard
	A.newMatch()
	return out
end

return { api = api, checks = checks, order = { "m4match" } }
