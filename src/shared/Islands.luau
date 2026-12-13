--!strict
-- The nodes of the Clan Map (clan-map-spec 1). Maps.luau holds arenas (road, art, waves). This
-- holds what a party picks and what progress and rewards are keyed by. A main island is derived
-- from its Maps row, with the same id; side islands and rethemes are rows here. Ids are never
-- reused. Pure: no services.
local Config = require(script.Parent.Config)
local Maps = require(script.Parent.Maps)
local Omens = require(script.Parent.Omens)
local Forge = require(script.Parent.Forge)
local Boosts = require(script.Parent.Boosts)
local Strings = require(script.Parent.Strings)

export type Island = {
	id: string,
	name: string,
	kind: string, -- "main" | "side"
	map: string, -- arena: the Maps id whose road, art and waves it plays
	theme: string?, -- retheme id. nil: the arena's own look
	twist: { string }, -- omen ids always on, every difficulty
	province: number,
	at: { number }, -- x, y in 0..1 of the node field (3.2)
	unlock: string?, -- island to win on Normal first (leader's profile). nil: open
	factor: number, -- reward factor m
	material: string, -- Forge material this island drops
	reward: any?, -- Rewards.give bundle, paid once on the first win
	order: number,
}

local I = {}

I.provinces = { { id = 1, name = Strings["clanmap.province.1"] } }

-- Rows that are not derived (1.3). `factor` nil: the arena's factor plus CLAN_MAP.sideFactor.
-- `material` nil: the arena's.
I.rows = {
	{ id = "crow_mossback", name = "Mossback Trail", kind = "side", map = "crow_pine_pass", twist = { "ironhide" }, unlock = "crow_pine_pass", at = { 0.30, 0.16 }, order = 11, reward = { mats = { horn_earth = 2 } } },
	{ id = "crow_hollow", name = "Old Pine Hollow", kind = "side", map = "crow_pine_pass", twist = { "mending" }, unlock = "crow_pine_pass", at = { 0.34, 0.84 }, order = 12, reward = { rerolls = 2 } },
	{ id = "marsh_ford", name = "Reedbreak Ford", kind = "side", map = "bamboo_marsh", twist = { "siege" }, unlock = "bamboo_marsh", at = { 0.60, 0.12 }, order = 21, reward = { boosts = { drum = 1 } } },
	{ id = "marsh_still", name = "Stillwater Bend", kind = "side", map = "bamboo_marsh", twist = { "ironhide" }, unlock = "bamboo_marsh", at = { 0.62, 0.80 }, order = 22, reward = { mats = { horn_water = 2, reed = 8 } } },
	{ id = "ember_run", name = "Cinder Run", kind = "side", map = "ember_pass", twist = { "swift" }, unlock = "ember_pass", at = { 0.90, 0.16 }, order = 31, reward = { koban = 1000 } },
	{ id = "ember_ash", name = "Ashfall Rest", kind = "side", map = "ember_pass", twist = { "mending" }, unlock = "ember_pass", at = { 0.88, 0.86 }, order = 32, reward = { mats = { horn_fire = 2, coal = 8 } } },
} :: { any }

I.list = {} :: { Island }
local byId = {} :: { [string]: Island }

-- Derives the main islands from Maps and adds the rows. Called once here; a check calls it again
-- after adding a row in memory.
function I.rebuild()
	table.clear(I.list)
	table.clear(byId)
	local function add(island: Island)
		if byId[island.id] then
			error(`island id {island.id} used twice`)
		end
		byId[island.id] = island
		table.insert(I.list, island)
	end
	for _, m in Maps.list do
		local row = m :: any
		add({
			id = m.id, name = m.name, kind = "main", map = m.id, theme = nil, twist = {},
			province = row.province or 1, at = row.at or { 0.5, 0.5 }, unlock = m.unlock,
			factor = m.factor, material = m.material, reward = nil, order = m.order * 10,
		})
	end
	for _, r in I.rows do
		local m = Maps.get(r.map)
		if m then -- an island whose arena is not built is not listed
			add({
				id = r.id, name = r.name, kind = r.kind or "side", map = r.map, theme = r.theme,
				twist = r.twist or {}, province = r.province or 1, at = r.at, unlock = r.unlock,
				factor = r.factor or (m.factor + Config.CLAN_MAP.sideFactor),
				material = r.material or m.material, reward = r.reward, order = r.order or (m.order * 10 + 5),
			})
		end
	end
	table.sort(I.list, function(a, b)
		return a.order < b.order
	end)
end
I.rebuild()

I.first = I.list[1].id

function I.get(id: any): Island?
	if type(id) ~= "string" then
		return nil
	end
	return byId[id]
end

-- The main island of an arena.
function I.of(mapId: any): Island?
	local x = I.get(mapId)
	return if x and x.map == x.id then x else nil
end

-- Islands opened by winning `id` on Normal.
function I.children(id: string): { Island }
	local out = {}
	for _, x in I.list do
		if x.unlock == id then
			table.insert(out, x)
		end
	end
	return out
end

-- The twist, then the arena's omens for the difficulty, no repeats.
function I.omens(id: string, diffId: string): { string }
	local x = I.get(id)
	if not x then
		return {}
	end
	local out, seen = {}, {}
	for _, list in { x.twist, Maps.omens(x.map, diffId) } do
		for _, omen in list do
			if not seen[omen] and Omens.get(omen) then
				seen[omen] = true
				table.insert(out, omen)
			end
		end
	end
	return out
end

local MATERIAL_MARK = { iron = "Iron", cord = "Cord", reed = "Reed", coal = "Coal" }

-- The mark on a node's reward tag: horns, then boosts, rerolls, koban, the material. nil: no reward.
function I.tagOf(island: Island): string?
	local r = island.reward
	if not r then
		return nil
	end
	local material = nil
	for id in r.mats or {} do
		if string.sub(id, 1, 5) == "horn_" then
			return "Horn"
		end
		material = MATERIAL_MARK[id]
	end
	if r.boosts then
		return "Lantern"
	elseif r.rerolls then
		return "Tag"
	elseif r.koban then
		return "Koban"
	end
	return material
end

local function thousands(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- A bundle in words: "2 Stone Horn, 8 Marsh Reed". "" for nothing.
function I.rewardText(bundle: any): string
	if type(bundle) ~= "table" then
		return ""
	end
	local out = {}
	if (bundle.koban or 0) > 0 then
		table.insert(out, string.format(Strings["clanmap.reward.koban"], thousands(bundle.koban)))
	end
	for _, m in Forge.MATERIALS do
		local n = bundle.mats and bundle.mats[m.id]
		if n and n > 0 then
			table.insert(out, `{n} {m.name}`)
		end
	end
	for _, b in Boosts.list do
		local n = bundle.boosts and bundle.boosts[b.id]
		if n and n > 0 then
			table.insert(out, `{n} {b.name}`)
		end
	end
	if (bundle.rerolls or 0) > 0 then
		table.insert(out, string.format(Strings["clanmap.reward.rerolls"], bundle.rerolls))
	end
	return table.concat(out, ", ")
end

-- The centre of a node cell in a field of fw x fh (3.2): at * size, kept whole inside the field.
function I.cell(at: { number }, fw: number, fh: number, cw: number, ch: number): (number, number)
	local x = math.clamp(at[1] * fw, cw / 2, fw - cw / 2)
	local y = math.clamp(at[2] * fh, ch / 2, fh - ch / 2)
	return x, y
end

return I
