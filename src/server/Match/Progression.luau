-- The match side of saved progress (m4-spec 7.5, 7.6): the squad from the player's own profile
-- (never the ticket), saved Level on placed units, rewards at match end and on early leave,
-- a checkpoint save after each grant, and the MatchResult payload.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage.Shared.Strings)
local Squad = require(ReplicatedStorage.Shared.Squad)
local Config = require(ReplicatedStorage.Shared.Config)
local GateSquad = require(ReplicatedStorage.Shared.GateSquad)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Core = script.Parent.Parent.Core
local Save = require(Core.Save)
local Rewards = require(Core.Rewards)
local Remotes = require(Core.Remotes)
local Ranks = require(Core.Ranks)
local Units = require(ReplicatedStorage.Shared.Units)
local Debug = require(script.Parent.Debug)
local Gates = require(script.Parent.Gates)
local Guard = require(script.Parent.Guard)
local Roster = require(script.Parent.Roster)
local Towers = require(script.Parent.Towers)
local Waves = require(script.Parent.Waves)
local MatchRewards = require(script.Parent.Rewards) -- boosts and the Blessing (M7 S15, S16)

local Progression = {}

local Loadout = Remotes.event("Loadout") -- ({ uid, unitId, level, stars } or false, x 5)
local GateLoadout = Remotes.event("GateLoadout") -- ({ uid, gateId, grade, stars } or false, x 3)
local MatchResult = Remotes.event("MatchResult") -- (payload, 7.5)
local Toast = Remotes.event("Toast")

local cur = {
	id = "",
	sold = {} :: { [number]: { [string]: number } }, -- [userId][uid] = damage of sold units
	team = {} :: { number }, -- user ids when wave 1 started (friend bonus)
	bosses = {} :: { string }, -- element of each boss killed this match (M6 horns)
	bossWaves = {} :: { number }, -- the wave of each, in the same order (Endless horns)
	friends = {} :: { [number]: number }, -- [userId] = friends in the team, looked up at wave 1 (7.1)
	granted = {} :: { [number]: boolean },
	paid = {} :: { [number]: any }, -- [userId] = the match totals an early leave already paid
	present = {} :: { [number]: boolean }, -- [userId] = joined this match's roster (review M2)
	started = os.clock(),
	slain = 0, -- oni the team killed (Orders, m7-spec 7.6)
	fortifies = {} :: { [number]: number }, -- [userId] = pad payments of their own
	tainted = false, -- a bot or a changed timeScale: no board is written (8.4)
}
Progression.current = cur
Progression.last = {} :: { [number]: any } -- [userId] = last MatchResult (checks read it)

-- The worn pieces of one saved ninja (m6-spec 10.3): damage share, range studs and the tag.
local function gearOf(data: any, u: any): any
	local damage, range, tag = Gear.worn(data.items, u.gear)
	return { damage = damage, range = range, tag = tag }
end

-- { [unitId] = { uid, level } } for a player, false with no profile, nil for a bot.
function Progression.loadoutOf(entry: Instance): any
	if not entry:IsA("Player") then
		return nil
	end
	local prof = Save.of(entry)
	if not prof then
		return false
	end
	local map = {}
	for _, uid in prof.data.loadout.slots do
		local u = uid ~= "" and prof.data.units.owned[uid]
		if u and not map[u.id] then
			map[u.id] = { uid = uid, level = u.level, stars = u.stars or 0, gear = gearOf(prof.data, u) }
		end
	end
	return map
end

-- Arrival read (m5-spec 7.4): Q1 to Q4 again on the saved squad. Bad entries become "", and
-- if that leaves no squad or no ninja for 500 coins, the four starters. Each fix warns. A valid
-- squad is untouched. Returns the number of fixes.
function Progression.readSquad(p: Player): number
	local prof = Save.of(p)
	if not prof then
		return 0
	end
	local slots, fixes = Squad.repair(prof.data.loadout.slots, prof.data.units.owned)
	if #fixes > 0 then
		warn(`[squad] user {p.UserId} squad repaired: {table.concat(fixes, "; ")}`)
		prof.data.loadout.slots = slots
		Save.main:touch(prof)
	end
	return #fixes
end

local function payloadOf(p: Player): { any }?
	local prof = Save.of(p)
	if not prof then
		return nil
	end
	local out = {}
	for i = 1, Squad.SIZE do
		local uid = prof.data.loadout.slots[i] or ""
		local u = uid ~= "" and prof.data.units.owned[uid]
		local g = u and gearOf(prof.data, u)
		-- `gear` is for the ghost ring and the manage panel only: the server never reads it back.
		out[i] = if u then { uid = uid, unitId = u.id, level = u.level, stars = u.stars or 0, gear = { damage = g.damage, range = g.range } } else false
	end
	return out
end

-- The gate rack as saved, repaired (gate-system-spec 4.1). The server reads it from the player's
-- own profile; a player with no profile yet, or a bot, has the Clan Gate.
local plainRack = Gates.rackOf
function Gates.rackOf(e: Instance): { any }
	local prof = Save.of(e)
	if not prof then
		return plainRack(e)
	end
	local owned = prof.data.gates.owned
	local slots = GateSquad.repair(prof.data.gates.rack, owned)
	local out = {}
	for i = 1, GateSquad.SIZE do
		local x = owned[slots[i]]
		out[i] = if x then { uid = slots[i], gateId = x.id, grade = x.grade, stars = x.stars } else false
	end
	return out
end

function Gates.ownPosts(e: Instance): number
	local prof = Save.of(e)
	return if prof then prof.data.gates.posts else Config.GATES.posts
end

function Gates.stat(e: Instance, id: string)
	local prof = Save.of(e)
	if prof then
		prof.data.progress.stats[id] = (prof.data.progress.stats[id] or 0) + 1
		if id == "gatesPlaced" then
			prof.data.flags.gateCoach = true -- the placing coach line is for players who never did
		end
		Save.main:touch(prof)
	end
end

function Progression.sendRack(p: Player)
	if Save.of(p) then
		GateLoadout:FireClient(p, Gates.rackOf(p))
		Gates.publish(p) -- GatePosts follows the saved posts
	end
end

-- GateLoadoutGet: as LoadoutGet, for a client that connected after the event was fired.
local rackGet = Guard.wrap("GateLoadoutGet", { args = {}, member = false, profile = true }, function(p: Instance)
	if not Save.of(p) then
		return false, "NO_PROFILE"
	end
	Gates.publish(p)
	return true, nil, nil, nil, Gates.rackOf(p)
end)
Remotes.func("GateLoadoutGet").OnServerInvoke = function(p: Player)
	local ok, code, _, data = rackGet(p)
	return ok, code, data
end

function Progression.sendLoadout(p: Player)
	Progression.sendRack(p)
	local out = payloadOf(p)
	if not out then
		return
	end
	Progression.lastLoadout[p.UserId] = out
	Loadout:FireClient(p, out)
end

-- LoadoutGet (review M1): the client asks once its hotbar handler is connected, so a Loadout
-- fired before the client was listening is never lost. Same payload, as the reply's data.
Progression.loadoutGets = 0
Progression.getHandler = Guard.wrap("LoadoutGet", { args = {}, member = false, profile = true }, function(p: Instance)
	local out = p:IsA("Player") and payloadOf(p :: Player)
	if not out then
		return false, "NO_PROFILE"
	end
	Progression.loadoutGets += 1
	Progression.lastLoadout[(p :: Player).UserId] = out
	return true, nil, nil, nil, out
end)
Remotes.func("LoadoutGet").OnServerInvoke = function(p: Player)
	local ok, code, _, data = Progression.getHandler(p)
	return ok, code, data
end
Progression.lastLoadout = {} :: { [number]: any } -- [userId] = last payload sent (checks read it)

function Progression.newMatch()
	cur.gateTip = false
	cur.id = HttpService:GenerateGUID(false)
	table.clear(cur.sold)
	table.clear(cur.team)
	table.clear(cur.bosses)
	table.clear(cur.bossWaves)
	table.clear(cur.friends)
	table.clear(cur.granted)
	table.clear(cur.paid)
	table.clear(cur.present)
	table.clear(cur.fortifies)
	cur.slain = 0
	cur.tainted = false
	Debug.tainted = false
	MatchRewards.reset()
	for _, e in Roster.list do
		cur.present[Roster.userId(e)] = true
	end
	cur.started = os.clock()
	workspace:SetAttribute("MatchId", cur.id)
	if workspace:GetAttribute("Difficulty") == nil then
		workspace:SetAttribute("Difficulty", "normal")
	end
	if workspace:GetAttribute("MapId") == nil then
		workspace:SetAttribute("MapId", "crow_pine_pass")
	end
end

-- Damage per saved unit for a player: units still standing plus sold ones.
local function placedFor(userId: number): { [string]: number }
	local out = table.clone(cur.sold[userId] or {})
	for _, t in Towers.list do
		if t.ownerId == userId and t.uid then
			out[t.uid] = (out[t.uid] or 0) + (t.damage or 0)
		end
	end
	return out
end

-- The elements of the ninjas a player placed at least once, from the placed saved units.
local function elementsOf(data: any, placed: { [string]: number }): { string }
	local seen, out = {}, {}
	for uid in placed do
		local u = data.units.owned[uid]
		local def = u and Units.get(u.id)
		if def and not seen[def.element] then
			seen[def.element] = true
			table.insert(out, def.element)
		end
	end
	return out
end

-- A match touched by a bot, a Debug cheat or a changed timeScale writes no board (m7-spec 8.4).
local function tainted(): boolean
	return cur.tainted or Debug.tainted or Debug.timeScale() ~= 1
end

-- The team-wide reward bonuses of this match (m7-spec 10.6): { bell, drum, wind, patron }.
-- All 0 with nothing lit and no Patron on the team.
function Progression.teamBonus(): any
	return MatchRewards.teamBonus()
end

-- After a grant: the team feed says first clears and level ups.
Progression.onGranted = function(_entry: Instance, _result: any) end

-- Grants one player's reward from the server's own match state. won: the match result, or
-- false for an early leave (loss rates for the waves cleared so far).
function Progression.grant(entry: Instance, won: boolean, playtime: number?)
	local uid = Save.userIdOf(entry)
	if cur.granted[uid] then
		return nil, "granted"
	end
	if not Progression.mayGrant(entry) then
		return nil, "not on the ticket"
	end
	-- H2: nothing in here yields. The friend count was looked up at wave 1, so the profile read
	-- below is the one the grant changes and the checkpoint writes, in the same frame.
	local prof = Save.of(entry)
	if not prof then
		return nil, "no profile"
	end
	if prof.released or prof.lost or (prof.releaseJob and prof.releaseJob.started) then
		return nil, "released" -- its last write is gone or going: never show a reward it will not keep
	end
	local team = if #cur.team > 0 then cur.team else { uid }
	local friends = if table.find(team, uid) then (cur.friends[uid] or 0) else 0
	local placed = placedFor(uid)
	-- A returner (QL-1) was paid up to where they dropped: this pays only what came after.
	local paid = cur.paid[uid]
	local since = paid or { n = 0, waves = 0, bosses = 0, slain = 0, fortifies = 0 }
	local bosses = table.move(cur.bosses, since.bosses + 1, #cur.bosses, 1, {})
	local result, why = Rewards.grant(prof.data, {
		matchId = cur.id,
		ledgerId = if paid then `{cur.id}+{paid.n}` else nil,
		resumed = paid ~= nil,
		wavesBefore = since.waves,
		mapId = workspace:GetAttribute("MapId"),
		islandId = workspace:GetAttribute("IslandId"),
		difficultyId = workspace:GetAttribute("Difficulty"),
		wavesCleared = Waves.cleared - since.waves,
		waveMax = workspace:GetAttribute("WaveMax"),
		won = won,
		friends = friends,
		placed = placed,
		userId = uid,
		teamSize = #team,
		placedElements = elementsOf(prof.data, placed),
		lordsKilled = #bosses,
		slainTeam = cur.slain - since.slain,
		fortifies = (cur.fortifies[uid] or 0) - since.fortifies,
		tainted = tainted(),
		bosses = bosses,
		mode = workspace:GetAttribute("Mode"),
		bossWaves = table.move(cur.bossWaves, since.bosses + 1, #cur.bossWaves, 1, {}),
		bossKills = #bosses,
		team = Progression.teamBonus(),
		kobanDouble = MatchRewards.kobanDouble(prof.data),
		playtime = playtime or workspace:GetAttribute("Playtime") or (os.clock() - cur.started),
		kills = nil,
	})
	cur.granted[uid] = true
	if not result then
		return nil, why
	end
	if not won then
		cur.paid[uid] = { n = since.n + 1, waves = Waves.cleared, bosses = #cur.bosses, slain = cur.slain, fortifies = cur.fortifies[uid] or 0 }
	end
	task.defer(Progression.onGranted, entry, result) -- the team feed (m7-spec 11)
	if (result.passKoban or 0) > 0 and entry:IsA("Player") then
		Remotes.event("Toast"):FireClient(entry, "reward", `2x Koban  +{result.passKoban}`)
	end
	Save.main:touch(prof)
	Save.main:enqueue(prof, "checkpoint") -- 6.4: a crash after the results screen costs nothing
	Progression.last[uid] = result
	Ranks.sync(prof) -- the boards follow the profile (m7-spec 8.2); never yields
	if entry:IsA("Player") then
		MatchResult:FireClient(entry, result)
		if result.clan.levelAfter > result.clan.levelBefore then
			Toast:FireClient(entry, "reward", string.format(Strings["clan.levelUp"], result.clan.levelAfter))
		end
	end
	return result
end

-- QL-1: back after a disconnect, so the end of the match may pay them again.
function Progression.rejoined(entry: Instance)
	cur.granted[Save.userIdOf(entry)] = nil
end

-- The gate coach line shows once, in a player's first match (world-pass 3.5.1). The client shows
-- it; this keeps it from showing again.
function Progression.gateTip()
	if cur.gateTip then
		return
	end
	cur.gateTip = true
	for _, e in Roster.list do
		local prof = Save.of(e)
		if prof and not prof.data.flags.gateTip and (prof.data.progress.stats.matches or 0) == 0 then
			prof.data.flags.gateTip = true
			Save.main:touch(prof)
		end
	end
end

-- Arrival narrows this to the ticket's members (review M5).
Progression.mayGrant = function(_entry: Instance): boolean
	return true
end

function Progression.finish(result: string)
	local won = result == "Won"
	for _, e in table.clone(Roster.list) do
		if Save.of(e) and Progression.mayGrant(e) then -- players, and lobby bots that travelled with a profile (T3)
			Progression.grant(e, won)
		end
	end
end

function Progression.start()
	Towers.loadoutOf = Progression.loadoutOf
	-- M6 horns (m6-spec 9.2): a boss that dies pays its element's horn, a leak does not.
	local Enemies = require(script.Parent.Enemies)
	local prevDeath = Enemies.onDeath
	Enemies.onDeath = function(e)
		prevDeath(e)
		cur.slain += 1
		if e.boss then
			table.insert(cur.bosses, e.element)
			table.insert(cur.bossWaves, e.wave or 1)
		end
	end
	local prevFortified = Gates.onFortified
	Gates.onFortified = function(g, by)
		prevFortified(g, by)
		if by then
			local u = Save.userIdOf(by)
			cur.fortifies[u] = (cur.fortifies[u] or 0) + 1
		end
	end
	Towers.onSold = function(t)
		if t.uid then
			cur.sold[t.ownerId] = cur.sold[t.ownerId] or {}
			cur.sold[t.ownerId][t.uid] = (cur.sold[t.ownerId][t.uid] or 0) + (t.damage or 0)
		end
	end
	local prevReset = Waves.onReset
	Waves.onReset = function()
		prevReset()
		Progression.newMatch()
	end
	local prevWave = Waves.onWaveStart
	Waves.onWaveStart = function(w)
		prevWave(w)
		MatchRewards.refreshPasses()
		if w == 1 then
			MatchRewards.waveOne()
			table.clear(cur.team)
			for _, e in Roster.list do
				table.insert(cur.team, Roster.userId(e))
			end
			-- 7.1: friends are counted when wave 1 starts. The lookups yield, so they run here,
			-- once, and the grant only reads the result (H2).
			for _, e in Roster.list do
				if Roster.isBot(e) then
					cur.tainted = true
				end
			end
			if Debug.timeScale() ~= 1 then
				cur.tainted = true
			end
			local id, team = cur.id, table.clone(cur.team)
			for _, u in team do
				task.spawn(function()
					local n = Rewards.countFriends(u, team)
					if cur.id == id then
						cur.friends[u] = n
					end
				end)
			end
		end
	end
	Waves.onFinished = Progression.finish
	-- Leaving mid-match (7.1): loss-rate reward for the waves cleared, before the release write.
	-- Reads cur.present, not Roster: PlayerRemoving handlers run in no set order, and the roster
	-- may already have dropped the leaver (review M2).
	table.insert(Save.beforeRelease, function(profile, entry)
		local st = Waves.state()
		local uid = profile.userId
		if entry and cur.present[uid] and (st == "Wave" or st == "Break") then
			Progression.grant(entry, false)
		end
		cur.present[uid] = nil
	end)
	local prevAdded = Roster.onAdded
	Roster.onAdded = function(e)
		prevAdded(e)
		cur.present[Roster.userId(e)] = true
		if Roster.isBot(e) then
			cur.tainted = true
		end
	end
	-- Leaving the match scene (Dev travel) ends presence; PlayerRemoving does not.
	local Scene = require(script.Parent.Parent.Core.Scene)
	Scene.changed:Connect(function(e, scene)
		if scene ~= "Match" then
			cur.present[Save.userIdOf(e)] = nil
		elseif e:IsA("Player") and Save.of(e) then
			Progression.readSquad(e) -- Dev travel: the squad may have changed in the lobby
			Progression.sendLoadout(e)
		end
	end)
	-- The hotbar follows the saved squad once the profile is in.
	local function watch(p: Player)
		p:GetAttributeChangedSignal("ProfileReady"):Connect(function()
			if p:GetAttribute("ProfileReady") then
				Progression.readSquad(p)
				Progression.sendLoadout(p)
			end
		end)
		if p:GetAttribute("ProfileReady") then
			Progression.readSquad(p)
			Progression.sendLoadout(p)
		end
	end
	local Players = game:GetService("Players")
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Progression.newMatch()
end

return Progression
