-- Clan Level (m7-spec 3): what each level pays and what it opens. The XP curve is M4's and
-- lives in Progress.clanNeed. Pure data: no services, no time.
local Progress = require(script.Parent.Progress)

local C = {}

C.STIPEND = { base = 100, step = 20, max = 600 } -- koban paid on reaching level L (3.2)

-- XP from level 1 to level L.
function C.total(level: number): number
	local n = 0
	for l = 1, level - 1 do
		n += Progress.clanNeed(l)
	end
	return n
end

function C.stipend(level: number): number
	return math.min(C.STIPEND.max, C.STIPEND.base + C.STIPEND.step * level)
end

-- 3.3, in level order. `look` names a Cosmetics row. Stored in clan.unlocks, never derived:
-- Renew the Oath lowers the level and must not close a screen.
C.UNLOCKS = {
	{ id = "hall", level = 1, text = "The Clan Hall" },
	{ id = "gift", level = 1, text = "The Daily Gift" },
	{ id = "market", level = 1, text = "The Market" },
	{ id = "orders_daily", level = 2, text = "Daily Orders and the Clan Path" },
	{ id = "train_1", level = 3, text = "Training: Sharper Steel and Full Purse" },
	{ id = "clan_name", level = 3, text = "Name your clan" },
	{ id = "orders_weekly", level = 4, text = "Weekly Orders" },
	{ id = "ranks", level = 5, text = "Ranks" },
	{ id = "look_crest_pines", level = 5, text = "Crest: Twin Pines", look = "crest_pines" },
	{ id = "train_2", level = 6, text = "Training: Stout Gates and Quick Study" },
	{ id = "reroll", level = 7, text = "One free Order reroll a day" },
	{ id = "train_3", level = 8, text = "Training: War Chest and Iron Tithe" },
	{ id = "look_dye_indigo", level = 10, text = "Scarf dye: Indigo", look = "dye_indigo" },
	{ id = "look_title_gatekeeper", level = 10, text = "Title: Gatekeeper", look = "title_gatekeeper" },
	{ id = "look_mark_inkring", level = 12, text = "Deploy mark: Ink Ring", look = "mark_inkring" },
	{ id = "look_crest_crow", level = 15, text = "Crest: Crow in Flight", look = "crest_crow" },
	{ id = "look_title_warden", level = 15, text = "Title: Warden", look = "title_warden" },
	{ id = "oath", level = 20, text = "Renew the Oath" },
	{ id = "look_crest_oath", level = 20, text = "Crest: Oathkeeper", look = "crest_oath" },
	{ id = "look_title_25", level = 25, text = "Title: Elder", look = "title_25" },
	{ id = "look_title_30", level = 30, text = "Title: Shadow Elder", look = "title_30" },
	{ id = "look_title_40", level = 40, text = "Title: Mountain Shadow", look = "title_40" },
	{ id = "look_title_50", level = 50, text = "Title: Legend of the Hold", look = "title_50" },
}
C.byId = {} :: { [string]: any }
for _, u in C.UNLOCKS do
	C.byId[u.id] = u
end

-- The unlock rows at or below `level`.
function C.upTo(level: number): { any }
	local out = {}
	for _, u in C.UNLOCKS do
		if u.level <= level then
			table.insert(out, u)
		end
	end
	return out
end

-- Writes every unlock at or below the level into a profile table (3.3). Stored, never removed,
-- safe to repeat. Pays no koban. An M4 to M6 save gets its unlocks here on load. A look that
-- comes with a level is owned from then on, so it can be worn and a renewal keeps it (6.1).
function C.sync(data: any)
	for _, u in C.upTo(data.clan.level) do
		data.clan.unlocks[u.id] = true
		if u.look then
			data.shop.cosmetics.owned[u.look] = true
		end
	end
	data.flags.m7Sync = true
end

-- The next `n` rows above `level` (HALL's NEXT UNLOCKS). `open`: unlocks already held, left out
-- (after Renew the Oath the level is low and most rows are open).
function C.next(level: number, n: number, open: { [string]: boolean }?): { any }
	local out = {}
	for _, u in C.UNLOCKS do
		if u.level > level and not (open and open[u.id]) and #out < n then
			table.insert(out, u)
		end
	end
	return out
end

return C
