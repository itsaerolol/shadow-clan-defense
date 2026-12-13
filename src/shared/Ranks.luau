-- The three boards (m7-spec 8): ids, store names, Honor points and the bounds a value must pass
-- before it is written. Pure.
local R = {}

R.BOARDS = {
	{ id = "honor", name = "Honor", weekly = true, text = "Honor earned this week" },
	{ id = "renown", name = "Renown", weekly = false, text = "All-time clan XP" },
	{ id = "nightwatch", name = "Night Watch", weekly = false, text = "Nightfall wins" },
	{ id = "endless", name = "Endless", weekly = false, text = "Best Endless wave" },
}
R.byId = {} :: { [string]: any }
for _, b in R.BOARDS do
	R.byId[b.id] = b
end
R.SCOPES = { world = true, server = true, friends = true }

R.TOP = 50 -- rows read for WORLD
R.REFRESH = 120 -- seconds between reads of one board
R.STAGGER = 40
R.WRITE_EVERY = 60 -- per player per board
R.FRIENDS = 30
R.FRIEND_CACHE = 600
R.ASK_EVERY = 2 -- RanksGet floor, per player

R.HONOR_MATCH_MAX = 5
R.HONOR_WEEK_MAX = 10000
R.ENDLESS_WAVE_MAX = 500 -- far past any run: oni HP is x1.15 a wave

local DIFFICULTY = { normal = 1, hard = 2, nightfall = 3 }
local MAP = { crow_pine_pass = 0, bamboo_marsh = 1, ember_pass = 2 }

-- Honor for one win.
function R.honor(mapId: string, difficultyId: string): number
	return (DIFFICULTY[difficultyId] or 0) + (MAP[mapId] or 0)
end

function R.store(boardId: string, week: number, studio: boolean): string
	local prefix = if studio then "LBS_" else "LB_"
	if boardId == "honor" then
		return `{prefix}honor_w{week}_v1`
	end
	return `{prefix}{boardId}_v1`
end

function R.key(userId: number): string
	return `u{userId}`
end

-- Is `value` possible for this profile (8.4)? stats: progress.stats. totalXp: clan.totalXp.
function R.inBounds(boardId: string, value: number, stats: any, totalXp: number): boolean
	if type(value) ~= "number" or value ~= value or value < 0 or value ~= math.floor(value) then
		return false
	end
	if boardId == "honor" then
		return value <= R.HONOR_WEEK_MAX
	elseif boardId == "nightwatch" then
		return value <= ((stats and stats.wins) or 0)
	elseif boardId == "renown" then
		return value == totalXp
	elseif boardId == "endless" then
		return value <= R.ENDLESS_WAVE_MAX
	end
	return false
end

return R
