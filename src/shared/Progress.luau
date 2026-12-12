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

local function round(x: number): number
	return math.floor(x + 0.5)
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
function Progress.power(level: number?, stars: number?): number
	return 1 + 0.02 * ((level or 1) - 1) + Progress.STAR_BONUS * (stars or 0)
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

-- One match's reward (7.1). f: the difficulty's reward factor. Nothing when no wave was cleared.
function Progress.reward(wavesCleared: number, won: boolean, f: number, friends: number)
	if wavesCleared <= 0 then
		return { koban = 0, kobanBase = 0, clanXp = 0, unitXp = 0, friendBonus = 0 }
	end
	local R = Progress.RATES
	local w = if won then 1 else 0
	local base = (R.koban.wave * wavesCleared + R.koban.win * w) * f
	local bonus = Progress.friendBonus(friends)
	return {
		koban = round(base * (1 + bonus)),
		kobanBase = round(base),
		clanXp = round((R.clanXp.wave * wavesCleared + R.clanXp.win * w) * f),
		unitXp = round((R.unitXp.wave * wavesCleared + R.unitXp.win * w) * f),
		friendBonus = bonus,
	}
end

function Progress.firstClear(f: number): number
	return round(Progress.FIRST_CLEAR * f)
end

-- Is `diffId` open on `mapId` for this progress.maps table? A difficulty opens once the one it
-- names in `unlock` was won on the same map (5.3).
function Progress.unlocked(maps: any, mapId: string, diff: { unlock: string? }): boolean
	if not diff.unlock then
		return true
	end
	local m = type(maps) == "table" and maps[mapId]
	local row = type(m) == "table" and m[diff.unlock]
	return type(row) == "table" and (row.wins or 0) > 0
end

return Progress
