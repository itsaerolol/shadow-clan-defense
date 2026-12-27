-- Rewards. The only inputs are the server's own state; no remote asks for a reward.
--   grant(data, info)          the match reward (m4-spec 7.1, 7.5): one profile table, one frame
--                              with no yield, harmless to repeat (ledger). Returns MatchResult.
--   give(data, bundle, source) a bundle (m7-spec 7.7) for the Gift, Orders, the Clan Path,
--                              receipts and the inbox. deliver(profile, ...) also saves and syncs.
--   keep(data, ...), claim     the inbox (m7-spec 7.8).
-- A bundle: { koban, clanXp, mats = { [id] = n }, boosts = { [id] = n }, looks = { id, ... },
-- rerolls }. Every part is optional.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progress = require(ReplicatedStorage.Shared.Progress)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Islands = require(ReplicatedStorage.Shared.Islands)
local Forge = require(ReplicatedStorage.Shared.Forge)
local Config = require(ReplicatedStorage.Shared.Config)
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Clan = require(ReplicatedStorage.Shared.Clan)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Endless = require(ReplicatedStorage.Shared.Endless)
local Oath = require(ReplicatedStorage.Shared.Oath)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Training = require(ReplicatedStorage.Shared.Training)
local Services = require(script.Parent.Services)
local Save = require(script.Parent.Save)
local Template = require(script.Parent.Profile.Template)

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

local function addKoban(data: any, n: number)
	data.wallet.koban = (data.wallet.koban or 0) + n
	data.lifetime.koban = (data.lifetime.koban or 0) + n
end

-- Called in the same frame when the level rises from `from` to `to` (m7-spec 3.2, 3.3): writes
-- the unlocks, pays every level's stipend and returns the koban paid. A renewed clan is paid
-- again on the way back up.
function Rewards.onClanLevel(data: any, from: number, to: number): number
	Clan.sync(data)
	local paid = 0
	for level = from + 1, to do
		paid += Clan.stipend(level)
	end
	addKoban(data, paid)
	return paid
end

-- Adds clan XP. Returns level before, XP before and the stipend koban paid.
function Rewards.clanXp(data: any, xp: number): (number, number, number)
	local c = data.clan
	local level0, xp0 = c.level, c.xp
	c.level, c.xp = Progress.roll(c.level, c.xp, xp, Progress.clanNeed)
	c.totalXp = (c.totalXp or 0) + xp
	local stipend = 0
	if c.level > level0 then
		stipend = Rewards.onClanLevel(data, level0, c.level)
	end
	return level0, xp0, stipend
end

local function amount(v: any): number
	return if type(v) == "number" and v == v and v > 0 and v < 2 ^ 50 then math.floor(v) else 0
end

-- Writes a bundle into the profile table in one frame. Returns what was really added.
function Rewards.give(data: any, bundle: any, _source: string?): any
	local got = {} :: any
	local b = bundle or {}
	local koban = amount(b.koban)
	if koban > 0 then
		addKoban(data, koban)
		got.koban = koban
	end
	local xp = amount(b.clanXp)
	if xp > 0 then
		local _, _, stipend = Rewards.clanXp(data, xp)
		got.clanXp = xp
		if stipend > 0 then
			got.stipend = stipend
		end
	end
	for id, n in b.mats or {} do
		local added = Forge.add(data.items.stacks, id, amount(n), Config.FORGE.stackCap)
		if added > 0 then
			got.mats = got.mats or {}
			got.mats[id] = added
		end
	end
	for id, n in b.boosts or {} do
		if Boosts.byId[id] and amount(n) > 0 then
			local row = data.shop.boosts[id] or { ["until"] = 0, charges = 0 }
			data.shop.boosts[id] = row
			row.charges = math.min(Boosts.CHARGE_CAP, row.charges + amount(n))
			got.boosts = got.boosts or {}
			got.boosts[id] = amount(n)
		end
	end
	for _, id in b.looks or {} do
		if Cosmetics.byId[id] and not data.shop.cosmetics.owned[id] then
			data.shop.cosmetics.owned[id] = true
			got.looks = got.looks or {}
			table.insert(got.looks, id)
		end
	end
	local rerolls = amount(b.rerolls)
	if rerolls > 0 then
		data.flags.rerollBank = (data.flags.rerollBank or 0) + rerolls
		got.rerolls = rerolls
	end
	return got
end

-- give() on a loaded profile, then a checkpoint save and a ProfileSync.
function Rewards.deliver(profile: any, bundle: any, source: string?): any
	local got = Rewards.give(profile.data, bundle, source)
	Save.main:touch(profile)
	Save.main:enqueue(profile, "checkpoint")
	return got
end

-- Keeps a bundle in the inbox until it is claimed. An id already there is not added again. Past
-- the cap the oldest is granted at once, then dropped. Returns whether it was added.
function Rewards.keep(data: any, id: string, kind: string, bundle: any, now: number): boolean
	for _, item in data.inbox do
		if item.id == id then
			return false
		end
	end
	table.insert(data.inbox, { id = id, kind = kind, payload = bundle, t = math.floor(now) })
	while #data.inbox > Template.CAPS.inbox do
		local old = table.remove(data.inbox, 1) :: any
		Rewards.give(data, old.payload, old.kind)
	end
	return true
end

-- Takes one inbox item. Returns what was added, or nil when there is no such item.
function Rewards.claim(data: any, id: string): any
	for i, item in data.inbox do
		if item.id == id then
			table.remove(data.inbox, i)
			return Rewards.give(data, item.payload, item.kind)
		end
	end
	return nil
end

-- The reward bonuses of one player (m7-spec 10.6). Training, Oaths and Arts are personal and come
-- from the profile. team: the team-wide ones the match found, { bell, drum, wind, patron }.
function Rewards.bonusOf(data: any, team: any?): any
	local up = data.upgrades or {}
	local t = team or {}
	return {
		purse = Training.PER_RANK * (up.purse or 0),
		study = Training.PER_RANK * (up.study or 0),
		tithe = Training.PER_RANK * (up.tithe or 0),
		oath = Oath.kobanBonus(data.clan.prestige or 0),
		lore = Oath.lore(up),
		bell = t.bell or 0,
		drum = t.drum or 0,
		wind = t.wind or 0,
		patron = t.patron or 0,
	}
end

-- The shares each reward gets. All bonuses add; none multiply.
function Rewards.shares(b: any): any
	return {
		koban = b.purse + b.oath + b.bell,
		clanXp = b.drum + b.patron + b.lore,
		unitXp = b.drum + b.patron + b.study,
		iron = b.wind + b.tithe,
		mapMat = b.wind,
	}
end

-- Runs inside the match grant, behind its ledger, in the same frame (no yield). Orders, Ranks
-- and referrals add their line here.
function Rewards.afterMatch(data: any, info: any, result: any)
	-- Required here, not at the top: both require this module.
	for _, name in { "Quests", "Ranks" } do
		local ok, err = pcall(function()
			local mod: any = require(script.Parent[name])
			mod.afterMatch(data, info, result)
		end)
		if not ok then
			warn(`[rewards] {name}: {err}`)
		end
	end
end

-- info: { matchId, mapId, difficultyId, wavesCleared, waveMax, won, friends, placed = { [uid] = damage },
--         playtime, kills?, bossKills?, bosses? = { element of each boss killed },
--         team? = { bell, drum, wind, patron }, userId?, teamSize?, placedElements?, lordsKilled?,
--         slainTeam?, fortifies?, tainted?, islandId?, mode?, bossWaves? }
-- mode "endless" (EN-2): pays by waves cleared (shared/Endless), keeps the best wave and touches
-- no map record. No win, no first clear, no island reward.
-- The island (clan-map-spec 7.3) is the progress key and sets the factor, the material and the
-- first-win reward. mapId stays the arena.
-- Returns the MatchResult payload, or nil and "duplicate" / "nothing".
function Rewards.grant(data: any, info: any): (any, string?)
	local ledger = data.ledger
	-- A match paid in two parts (QL-1 rejoin) has one ledger id for each part.
	local ledgerId = info.ledgerId or info.matchId
	for _, id in ledger.matches do
		if id == ledgerId then
			return nil, "duplicate"
		end
	end
	if (info.wavesCleared or 0) <= 0 then
		return nil, "nothing"
	end
	local endless = info.mode == "endless"
	local diff = if endless then Difficulties.byId.normal else Difficulties.get(info.difficultyId) or Difficulties.byId.normal
	local mapId = if Maps.get(info.mapId) then info.mapId else Maps.first
	-- Missing, unknown or on another arena: the arena's main island (1.4).
	local island = Islands.get(info.islandId)
	if not island or island.map ~= mapId then
		island = Islands.of(mapId) :: any
	end
	local f = diff.reward
	local mapRow = Maps.row(mapId)
	local m = island.factor -- m6-spec 7.4; a main island carries its map's factor
	local waves = if mapRow and not endless then math.min(info.wavesCleared, mapRow.waves) else info.wavesCleared
	info.wavesCleared = waves
	local bonus = Rewards.bonusOf(data, info.team)
	local shares = Rewards.shares(bonus)
	local r = if endless then Endless.reward(waves, mapId, info.friends or 0, shares) else Progress.reward(waves, info.won == true, f, info.friends or 0, m, shares)
	bonus.friend = r.friendBonus

	-- From here to the end: one frame, no yield (7.5 step 4).
	local everWon, firstClear, newBest = false, 0, false
	local opened = {}
	if endless then
		local e = data.progress.endless
		if not info.tainted and waves > e.best then
			e.best, newBest = waves, true
		end
	else
		local maps = data.progress.maps
		maps[island.id] = maps[island.id] or {}
		for _, x in maps[island.id] do
			everWon = everWon or (x.wins or 0) > 0
		end
		local row = maps[island.id][diff.id] or { wins = 0, losses = 0, bestWave = 0, bestTime = 0, firstWin = 0 }
		maps[island.id][diff.id] = row
		-- The first part booked a loss when they dropped. The match counts once (QL-1).
		if info.resumed then
			row.losses = math.max(0, (row.losses or 0) - 1)
		end
		if info.won and diff.id == "normal" and (row.wins or 0) == 0 then
			for _, child in Islands.children(island.id) do
				table.insert(opened, child.id)
			end
		end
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
		row.bestWave = math.max(row.bestWave or 0, info.wavesCleared + (info.wavesBefore or 0))
	end

	local koban = r.koban + firstClear
	-- The 2x Koban pass (A462). The extra is bought koban, so it counts as paid (10.9).
	local passKoban = 0
	if info.kobanDouble then
		passKoban = koban * (Shop.KOBAN_FACTOR - 1)
		koban += passKoban
		data.lifetime.paidKoban = (data.lifetime.paidKoban or 0) + passKoban
	end
	addKoban(data, koban)

	local c = data.clan
	local cl0, cx0, stipend = Rewards.clanXp(data, r.clanXp)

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
	stats.matches = (stats.matches or 0) + (if info.resumed then 0 else 1)
	if info.won then
		stats.wins = (stats.wins or 0) + 1
	end
	if info.kills then
		stats.kills = (stats.kills or 0) + info.kills
	end
	if info.bossKills then
		stats.bossKills = (stats.bossKills or 0) + info.bossKills
	end

	table.insert(ledger.matches, ledgerId)
	while #ledger.matches > Progress.LEDGER_CAP do
		table.remove(ledger.matches, 1)
	end

	-- M6 materials (m6-spec 9.2): fixed amounts, paid in the same step behind the same ledger.
	-- What does not fit under the stack cap is not added; `mats` shows what was.
	local mats = {}
	local drops = if endless
		then Endless.drops(info.wavesCleared, mapId, island.material, info.bosses or {}, info.bossWaves or {}, shares)
		else Forge.drops(info.wavesCleared, info.won == true, f, m, island.material, diff.horns, info.bosses or {}, shares)
	for id, n in drops do
		local added = Forge.add(data.items.stacks, id, n, Config.FORGE.stackCap)
		if added > 0 then
			mats[id] = added
		end
	end
	-- The island's own reward, once, on the first win of any difficulty (1.4).
	local bundle = nil
	if info.won and island.reward and not everWon then
		bundle = Rewards.give(data, island.reward, "island")
	end
	if next(mats) or (bundle and bundle.mats) then
		data.flags.forgeNew = true -- the belt badge (9.6), cleared by ForgeGet
	end

	local result = {
		matchId = info.matchId, won = info.won == true, mapId = mapId, difficultyId = diff.id,
		island = { id = island.id, name = island.name }, bundle = bundle,
		wavesCleared = info.wavesCleared, waveMax = info.waveMax or 0, playtime = math.floor(info.playtime or 0),
		koban = koban, kobanBase = r.kobanBase, friendBonus = r.friendBonus, firstClear = firstClear, passKoban = passKoban,
		clan = { xp = r.clanXp, levelBefore = cl0, xpBefore = cx0, levelAfter = c.level, xpAfter = c.xp, need = Progress.clanNeed(c.level), stipend = stipend },
		bonus = bonus,
		units = units,
		mats = mats,
		mode = if endless then "endless" else nil,
		best = if endless then data.progress.endless.best else nil,
		newBest = newBest or nil,
	}
	ledger.last = {
		matchId = info.matchId, won = result.won, mapId = mapId, difficultyId = diff.id, koban = koban, t = math.floor(info.now or os.time()), shown = false,
		-- clan-map-spec 1.4: what the map's return payoff shows.
		islandId = island.id, waves = info.wavesCleared, firstClear = firstClear, bundle = bundle, opened = opened,
		mode = result.mode,
	}
	local ok, err = pcall(Rewards.afterMatch, data, info, result)
	if not ok then
		warn(`[rewards] afterMatch: {err}`)
	end
	return result, nil
end

return Rewards
