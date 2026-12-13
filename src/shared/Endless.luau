--!strict
-- Endless mode (EN-1, EN-2): the waves past a map's authored table and what a run pays. Pure.
-- The server builds its waves from row(), the banner reads the same rows, and the reward comes
-- from reward() and drops(). Every dial is in Config.ENDLESS.
local Config = require(script.Parent.Config)
local Forge = require(script.Parent.Forge)
local Progress = require(script.Parent.Progress)

local C = Config.ENDLESS

local E = {}

-- The wave bonus of a wave past the table: the last authored bonus that pays.
local function bonusOf(waves: { any }): number
	for i = #waves, 1, -1 do
		if waves[i].bonus > 0 then
			return waves[i].bonus
		end
	end
	return 0
end

local function bossGroups(waves: { any }): { any }
	local out = {}
	for _, row in waves do
		for _, g in row.groups do
			if g.type == "boss" then
				table.insert(out, g)
			end
		end
	end
	return out
end

-- Wave `w` of an endless run over a map's table, in the table's own shape. Before the last
-- authored wave it is that row. The last one goes on a timer. Past it the last few authored
-- waves come round again without their bosses, every oni x growth per wave, and every
-- bossEvery-th wave brings the next of the map's bosses.
function E.row(waves: { any }, w: number): any
	local last = #waves
	if w < last then
		return waves[w]
	end
	if w == last then
		local row = table.clone(waves[last])
		row.timer, row.bonus = C.timer, bonusOf(waves)
		return row
	end
	local grow = C.growth ^ (w - last)
	local source = waves[last - C.cycle + 1 + (w - last - 1) % C.cycle]
	local groups = {}
	for _, g in source.groups do
		if g.type ~= "boss" then
			table.insert(groups, g)
		end
	end
	if w % C.bossEvery == 0 then
		local bosses = bossGroups(waves)
		local boss = table.clone(bosses[(w // C.bossEvery - 1) % #bosses + 1])
		boss.hp = math.floor(boss.hp * grow + 0.5)
		if boss.shield then
			boss.shield = math.floor(boss.shield * grow + 0.5)
		end
		boss.reward, boss.leak, boss.delay = C.bossReward, "half", C.bossDelay
		table.insert(groups, boss)
	end
	return { hp = waves[last].hp * grow, timer = C.timer, bonus = bonusOf(waves), groups = groups }
end

-- What wave `w` is worth: the first waves are quick and easy, so they pay less.
function E.weight(w: number): number
	return if w <= C.earlyWaves then C.earlyWeight else 1
end

-- The pay units of a run that cleared `cleared` waves.
function E.units(cleared: number): number
	local early = math.clamp(cleared, 0, C.earlyWaves)
	return early * C.earlyWeight + math.max(0, cleared - C.earlyWaves)
end

-- Koban and XP of a run, in Progress.reward's shape. bonus: the same extra shares a mission
-- takes (Core/Rewards.shares).
function E.reward(cleared: number, mapId: string, friends: number, bonus: any?): any
	local units = E.units(cleared) * (C.map[mapId] or 1)
	local friend = Progress.friendBonus(friends)
	local extra = bonus or {}
	local base = C.per.koban * units
	return {
		koban = Progress.round(base * (1 + friend + (extra.koban or 0))),
		kobanBase = Progress.round(base),
		clanXp = Progress.round(C.per.clanXp * units * (1 + (extra.clanXp or 0))),
		unitXp = Progress.round(C.per.unitXp * units * (1 + (extra.unitXp or 0))),
		friendBonus = friend,
	}
end

-- Materials of a run. bosses: the element of each boss killed; bossWaves: the wave of each.
function E.drops(cleared: number, mapId: string, material: string, bosses: { string }, bossWaves: { number }, bonus: any?): { [string]: number }
	local extra = bonus or {}
	local out: { [string]: number } = {}
	if cleared <= 0 then
		return out
	end
	local units = E.units(cleared) * (C.map[mapId] or 1)
	out.iron = Progress.round(C.per.iron * units * (1 + (extra.iron or 0)))
	out[material] = Progress.round(C.per.mapMat * units * (1 + (extra.mapMat or 0)))
	for i, element in bosses do
		local id = Forge.horn(element)
		out[id] = (out[id] or 0) + Progress.round(C.horns * E.weight(bossWaves[i] or 1))
	end
	return out
end

return E
