--!strict
-- Progression numbers and pure math (m4-spec 7). Server and client read the same functions, so
-- both sides show the same values. No services, no time.
local Progress = {}

Progress.UNIT_LEVEL_CAP = 25
Progress.FIRST_CLEAR = 300 -- koban, times the difficulty factor, once per map and difficulty
Progress.FRIEND_BONUS = 0.10 -- koban, per Roblox friend in the team
Progress.FRIEND_CAP = 0.30
Progress.LEDGER_CAP = 20

-- 7.1. Per cleared wave and for a win.
Progress.RATES = {
	koban = { wave = 10, win = 480 },
	clanXp = { wave = 5, win = 40 },
	unitXp = { wave = 10, win = 60 },
}

-- Half up, with a hair of slack for products like 110 x 1.15 = 126.49999... (the 7.4 table says 127).
local function round(x: number): number
	return math.floor(x + 0.5 + 1e-9)
end
Progress.round = round

-- XP from level L to L + 1 (7.2, 7.3).
function Progress.unitNeed(level: number): number
	return 100 + 50 * (level - 1)
end

function Progress.clanNeed(level: number): number
	return 150 + 50 * (level - 1)
end

-- Damage factor for a saved unit level (7.2): +2% a level.
function Progress.levelFactor(level: number?): number
	return 1 + 0.02 * ((level or 1) - 1)
end

-- M5 (m5-spec 5): +4% a star, added to the Level bonus. Level 25 with 5 stars is x1.68.
Progress.STAR_BONUS = 0.04
-- M6 (m6-spec 9.3): a worn weapon adds its damage share. With +5 element gear the top is x1.83.
function Progress.power(level: number?, stars: number?, weaponDamage: number?): number
	return 1 + 0.02 * ((level or 1) - 1) + Progress.STAR_BONUS * (stars or 0) + (weaponDamage or 0)
end

-- Adds `gain` XP to a level and XP into it. Returns level, xp, levels gained. At `cap` XP stops.
function Progress.roll(level: number, xp: number, gain: number, need: (number) -> number, cap: number?): (number, number, number)
	local ups = 0
	if cap and level >= cap then
		return level, 0, 0
	end
	xp += gain
	while xp >= need(level) do
		xp -= need(level)
		level += 1
		ups += 1
		if cap and level >= cap then
			return level, 0, ups
		end
	end
	return level, xp, ups
end

function Progress.friendBonus(friends: number): number
	return math.min(Progress.FRIEND_CAP, Progress.FRIEND_BONUS * math.max(0, friends))
end

-- One match's reward (m4-spec 7.1, m6-spec 7.4). f: the difficulty's reward factor. m: the map's
-- reward factor (1 on map 1). Nothing when no wave was cleared. bonus (m7-spec 10.6): extra
-- shares { koban, clanXp, unitXp }, added to the friend bonus and never multiplied with it.
function Progress.reward(wavesCleared: number, won: boolean, f: number, friends: number, m: number?, bonus: any?)
	f *= m or 1
	if wavesCleared <= 0 then
		return { koban = 0, kobanBase = 0, clanXp = 0, unitXp = 0, friendBonus = 0 }
	end
	local R = Progress.RATES
	local w = if won then 1 else 0
	local base = (R.koban.wave * wavesCleared + R.koban.win * w) * f
	local friend = Progress.friendBonus(friends)
	local extra = bonus or {}
	return {
		koban = round(base * (1 + friend + (extra.koban or 0))),
		kobanBase = round(base),
		clanXp = round((R.clanXp.wave * wavesCleared + R.clanXp.win * w) * f * (1 + (extra.clanXp or 0))),
		unitXp = round((R.unitXp.wave * wavesCleared + R.unitXp.win * w) * f * (1 + (extra.unitXp or 0))),
		friendBonus = friend,
	}
end

function Progress.firstClear(f: number, m: number?): number
	return round(Progress.FIRST_CLEAR * f * (m or 1))
end

-- Is the island open for this progress.maps table (m6-spec 7.1, clan-map-spec 1.4)? It opens once
-- the island it names in `unlock` was won on Normal. A main island's id is its map id, so map ids
-- read the same as before. Derived from wins only: nothing new is saved.
function Progress.mapOpen(maps: any, id: string): boolean
	local Islands = require(script.Parent.Islands)
	local row = Islands.get(id)
	if not row then
		return false
	end
	if not row.unlock then
		return true
	end
	local m = type(maps) == "table" and maps[row.unlock]
	local w = type(m) == "table" and m.normal
	return type(w) == "table" and (w.wins or 0) > 0
end

-- The highest main island that is open for this progress.maps table (the fallback pick).
function Progress.furthest(maps: any): string
	local Islands = require(script.Parent.Islands)
	local best = Islands.first
	for _, x in Islands.list do -- by order
		if x.kind == "main" and Progress.mapOpen(maps, x.id) then
			best = x.id
		end
	end
	return best
end

-- Is `diffId` open on `mapId` for this progress.maps table? A difficulty opens once the one it
-- names in `unlock` was won on the same map (5.3).
function Progress.unlocked(maps: any, mapId: string, diff: { unlock: string? }): boolean
	if not Progress.mapOpen(maps, mapId) then
		return false
	end
	-- A side mission has one fixed difficulty, open as soon as the mission is.
	local island = require(script.Parent.Islands).get(mapId)
	if island and island.diff then
		return (diff :: any).id == island.diff
	end
	if not diff.unlock then
		return true
	end
	local m = type(maps) == "table" and maps[mapId]
	local row = type(m) == "table" and m[diff.unlock]
	return type(row) == "table" and (row.wins or 0) > 0
end

return Progress
