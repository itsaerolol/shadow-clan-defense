-- Match rewards (m4-spec 7.1, 7.5). The only inputs are the server's own match state; no remote
-- asks for a reward. grant() changes one profile table in one frame with no yield, is harmless to
-- repeat (ledger), and returns the MatchResult payload.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progress = require(ReplicatedStorage.Shared.Progress)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Forge = require(ReplicatedStorage.Shared.Forge)
local Config = require(ReplicatedStorage.Shared.Config)
local Services = require(script.Parent.Services)

local Rewards = {}

-- Roblox friends in the team, counted for `userId` (7.1). Each pair inside pcall: a failed
-- check counts as not friends. Bots and test ids (<= 0) never count.
function Rewards.countFriends(userId: number, team: { number }): number
	local n = 0
	for _, other in team do
		if other ~= userId and other > 0 and userId > 0 then
			local ok, yes = pcall(Services.Social.isFriend, userId, other)
			if ok and yes then
				n += 1
			end
		end
	end
	return n
end

-- info: { matchId, mapId, difficultyId, wavesCleared, waveMax, won, friends, placed = { [uid] = damage },
--         playtime, kills?, bossKills?, bosses? = { element of each boss killed } }
-- Returns the MatchResult payload, or nil and "duplicate" / "nothing".
function Rewards.grant(data: any, info: any): (any, string?)
	local ledger = data.ledger
	for _, id in ledger.matches do
		if id == info.matchId then
			return nil, "duplicate"
		end
	end
	if (info.wavesCleared or 0) <= 0 then
		return nil, "nothing"
	end
	local diff = Difficulties.get(info.difficultyId) or Difficulties.byId.normal
	local mapId = if Maps.get(info.mapId) then info.mapId else Maps.first
	local f = diff.reward
	local mapRow = Maps.row(mapId)
	local m = if mapRow then mapRow.factor else 1 -- m6-spec 7.4
	local waves = math.min(info.wavesCleared, if mapRow then mapRow.waves else info.wavesCleared)
	info.wavesCleared = waves
	local r = Progress.reward(waves, info.won == true, f, info.friends or 0, m)

	-- From here to the end: one frame, no yield (7.5 step 4).
	local maps = data.progress.maps
	maps[mapId] = maps[mapId] or {}
	local row = maps[mapId][diff.id] or { wins = 0, losses = 0, bestWave = 0, bestTime = 0, firstWin = 0 }
	maps[mapId][diff.id] = row
	local firstClear = 0
	if info.won and (row.wins or 0) == 0 then
		firstClear = Progress.firstClear(f, m)
		row.firstWin = math.floor(info.now or os.time())
	end
	if info.won then
		row.wins = (row.wins or 0) + 1
		local t = math.floor(info.playtime or 0)
		if t > 0 and ((row.bestTime or 0) == 0 or t < row.bestTime) then
			row.bestTime = t
		end
	else
		row.losses = (row.losses or 0) + 1
	end
	row.bestWave = math.max(row.bestWave or 0, info.wavesCleared)

	local koban = r.koban + firstClear
	data.wallet.koban = (data.wallet.koban or 0) + koban
	data.lifetime.koban = (data.lifetime.koban or 0) + koban

	local c = data.clan
	local cl0, cx0 = c.level, c.xp
	c.level, c.xp = Progress.roll(c.level, c.xp, r.clanXp, Progress.clanNeed)
	c.totalXp = (c.totalXp or 0) + r.clanXp

	local units = {}
	local seen = {} -- L8: a unit in two slots earns once
	for _, uid in data.loadout.slots do
		local u = uid ~= "" and not seen[uid] and data.units.owned[uid]
		seen[uid] = true
		if u and info.placed and info.placed[uid] ~= nil then
			local l0, x0 = u.level, u.xp
			local gain = if u.level >= Progress.UNIT_LEVEL_CAP then 0 else r.unitXp
			u.level, u.xp = Progress.roll(u.level, u.xp, gain, Progress.unitNeed, Progress.UNIT_LEVEL_CAP)
			table.insert(units, {
				uid = uid, id = u.id, damage = math.floor(info.placed[uid] or 0), xp = gain,
				levelBefore = l0, xpBefore = x0, levelAfter = u.level, xpAfter = u.xp,
				need = if u.level >= Progress.UNIT_LEVEL_CAP then 0 else Progress.unitNeed(u.level),
			})
		end
	end

	local stats = data.progress.stats
	stats.matches = (stats.matches or 0) + 1
	if info.won then
		stats.wins = (stats.wins or 0) + 1
	end
	if info.kills then
		stats.kills = (stats.kills or 0) + info.kills
	end
	if info.bossKills then
		stats.bossKills = (stats.bossKills or 0) + info.bossKills
	end

	table.insert(ledger.matches, info.matchId)
	while #ledger.matches > Progress.LEDGER_CAP do
		table.remove(ledger.matches, 1)
	end

	-- M6 materials (m6-spec 9.2): fixed amounts, paid in the same step behind the same ledger.
	-- What does not fit under the stack cap is not added; `mats` shows what was.
	local mats = {}
	local drops = Forge.drops(info.wavesCleared, info.won == true, f, m, if mapRow then mapRow.material else "cord", diff.horns, info.bosses or {})
	for id, n in drops do
		local added = Forge.add(data.items.stacks, id, n, Config.FORGE.stackCap)
		if added > 0 then
			mats[id] = added
		end
	end
	if next(mats) then
		data.flags.forgeNew = true -- the belt badge (9.6), cleared by ForgeGet
	end

	local result = {
		matchId = info.matchId, won = info.won == true, mapId = mapId, difficultyId = diff.id,
		wavesCleared = info.wavesCleared, waveMax = info.waveMax or 0, playtime = math.floor(info.playtime or 0),
		koban = koban, kobanBase = r.kobanBase, friendBonus = r.friendBonus, firstClear = firstClear,
		clan = { xp = r.clanXp, levelBefore = cl0, xpBefore = cx0, levelAfter = c.level, xpAfter = c.xp, need = Progress.clanNeed(c.level) },
		units = units,
		mats = mats,
	}
	ledger.last = { matchId = info.matchId, won = result.won, mapId = mapId, difficultyId = diff.id, koban = koban, t = math.floor(info.now or os.time()), shown = false }
	return result, nil
end

return Rewards
