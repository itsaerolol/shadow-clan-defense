--!strict
-- Missions (m4-spec 5.3, m6-spec 7.1). Ids never reused.
-- `built`: the match server can build and run the map. Only built maps are offered or accepted
-- (`get`, `list`); `row` and `all` see every row, for data checks.
-- `unlock`: the map that must be won on Normal first (leader's profile); nil means open.
-- `factor` (m): reward factor on koban, XP and iron (7.4). `omens`: fixed per difficulty (7.3).
-- `types`: oni looks the client preloads (6.1). `marks`: element marks on the Mission card (7.1).
export type Map = {
	id: string,
	name: string,
	waves: number,
	order: number,
	built: boolean,
	unlock: string?,
	factor: number,
	material: string,
	omens: { [string]: { string } },
	types: { string },
	marks: { string },
	province: number?, -- Clan Map page, default 1 (clan-map-spec 1.1)
	at: { number }?, -- x, y of the main island in the node field, 0..1
}

local rows: { Map } = {
	{
		id = "crow_pine_pass",
		name = "Crow Pine",
		waves = 12,
		order = 1,
		built = true,
		at = { 0.22, 0.50 },
		unlock = nil,
		factor = 1.0,
		material = "cord",
		omens = { normal = {}, hard = { "swift" }, nightfall = { "swift", "siege" } },
		types = { "gaki", "kakeri", "dozan", "boss" },
		marks = { "Earth", "Fire" },
	},
	{
		id = "bamboo_marsh",
		name = "Bamboo",
		waves = 14,
		order = 2,
		built = true,
		at = { 0.52, 0.48 },
		unlock = "crow_pine_pass",
		factor = 1.15,
		material = "reed",
		omens = { normal = {}, hard = { "mending" }, nightfall = { "mending", "swift" } },
		types = { "gaki", "kakeri", "dozan", "tobi", "boss" },
		marks = { "Wind", "Water" },
	},
	{
		id = "ember_pass",
		name = "Ember",
		waves = 15,
		order = 3,
		built = true,
		at = { 0.84, 0.52 },
		unlock = "bamboo_marsh",
		factor = 1.3,
		material = "coal",
		omens = { normal = {}, hard = { "siege" }, nightfall = { "siege", "ironhide" } },
		types = { "gaki", "kakeri", "dozan", "tobi", "kanabo", "boss" },
		marks = { "Fire", "Wind", "Earth", "Water" },
	},
}

local M = {}
M.byId = {} :: { [string]: Map }
M.all = rows
M.list = {} :: { Map }
for _, m in rows do
	M.byId[m.id] = m
end
table.sort(rows, function(a, b)
	return a.order < b.order
end)
for _, m in rows do
	if m.built then
		table.insert(M.list, m)
	end
end
M.first = M.list[1].id

-- Every row, built or not (data checks, the Mission screen's locked cards).
function M.row(id: any): Map?
	if type(id) ~= "string" then
		return nil
	end
	return M.byId[id]
end

-- A map the match server can run, or nil.
function M.get(id: any): Map?
	local m = M.row(id)
	return if m and m.built then m else nil
end

-- Samples each lane from its roads once (world-pass-spec 2.2): `lanes[i].points`, `.step`,
-- `.total`, `.segs`, and `lane` on a one lane map. A lane that fails the turn check never loads.
local function lay(data: any)
	local Road = require(script.Parent:WaitForChild("Road") :: ModuleScript)
	local lanes = data.lanes
	if not lanes then
		lanes = { { id = "main", road = data.road } }
	end
	for _, l in lanes do
		local road = l.road
		if not road.pieces then -- a list of road names, joined end to end
			road = {}
			for i, name in l.road do
				road[i] = data.roads[name]
			end
		end
		local built = Road.build(road)
		local ok, faults = Road.check(built)
		if not ok then
			local f = faults[1]
			error(`{data.id} lane {l.id}: {#faults} turn check faults, first at d {f.d} ({f.why}, {f.turnDeg} deg, radius {f.radius})`)
		end
		l.points, l.step, l.total, l.segs = built.points, built.step, built.total, built.segs
	end
	if not data.lanes then
		data.lanes, data.lane = lanes, lanes[1].points
	end
end

-- The map's data and wave table (shared/maps, shared/waves).
local laid: { [any]: boolean } = {}
function M.data(id: string): any
	local data = require(script.Parent:WaitForChild("maps"):WaitForChild(id) :: ModuleScript) :: any
	if not laid[data] then
		lay(data)
		laid[data] = true
	end
	return data
end
function M.waves(id: string): any
	return require(script.Parent:WaitForChild("waves"):WaitForChild(id) :: ModuleScript)
end

-- A map's lanes with the defaults filled (m6-spec 3): `lanes`, else one lane "main" from `lane`.
function M.lanes(data: any): { { id: string, points: { Vector3 }, step: number?, total: number?, segs: any } }
	if data.lanes then
		return data.lanes
	end
	return { { id = "main", points = data.lane } }
end

-- Path length of a point list (XZ).
function M.length(points: { Vector3 }): number
	local d = 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		d += Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
	end
	return d
end

-- The map's omens on a difficulty, in order (none on Normal).
function M.omens(id: string, diffId: string): { string }
	local m = M.row(id)
	return m and m.omens[diffId] or {}
end

-- Who a map sends, for the Mission screen's enemy list (playtest G6): one row per oni type in the
-- map's `types` order, then one per boss in wave order. `elements`: every element that row arrives
-- in, in wheel order. Read from the wave table, so a new wave shows up by itself.
export type Foe = { id: string, name: string, boss: boolean, elements: { string } }
function M.roster(id: string): { Foe }
	local map = M.row(id)
	if not map then
		return {}
	end
	local Oni = require(script.Parent:WaitForChild("Oni") :: ModuleScript)
	local Elements = require(script.Parent:WaitForChild("Elements") :: ModuleScript)
	local types: { [string]: { [string]: boolean } } = {}
	local bosses: { [string]: { [string]: boolean } } = {}
	local bossOrder = {}
	for _, wave in M.waves(id) do
		for _, group in wave.groups do
			local key, seen = group.type, types
			if group.type == "boss" then
				key, seen = group.boss, bosses
				if not seen[key] then
					table.insert(bossOrder, key)
				end
			end
			seen[key] = seen[key] or {}
			seen[key][group.element] = true
		end
	end
	local out: { Foe } = {}
	local function add(key: string, name: string, boss: boolean, seen: { [string]: boolean })
		local elements = {}
		for _, e in Elements.LIST do
			if seen[e] then
				table.insert(elements, e)
			end
		end
		table.insert(out, { id = key, name = name, boss = boss, elements = elements })
	end
	for _, typeId in map.types do
		if types[typeId] then
			add(typeId, Oni.types[typeId].name, false, types[typeId])
		end
	end
	for _, bossId in bossOrder do
		add(bossId, Oni.bosses[bossId].name, true, bosses[bossId])
	end
	return out
end

-- Oni elements a map shows on the Mission screen (m4-spec 5.3): every element in its wave
-- table, in Elements.LIST order.
function M.elements(id: string): { string }
	local Elements = require(script.Parent:WaitForChild("Elements") :: ModuleScript)
	local seen = {}
	local function scan(t: any, depth: number)
		if type(t) ~= "table" or depth > 6 then
			return
		end
		if type(t.element) == "string" then
			seen[t.element] = true
		end
		for _, v in t do
			scan(v, depth + 1)
		end
	end
	if M.row(id) then
		scan(M.waves(id), 0)
	end
	local out = {}
	for _, e in Elements.LIST do
		if seen[e] then
			table.insert(out, e)
		end
	end
	return out
end

return M
