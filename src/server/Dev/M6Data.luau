-- M6 data checks (m6-spec 13.2 D1, D2, D4 to D7): pure, no match needed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Checks = require(script.Parent.Checks)
local Shared = ReplicatedStorage.Shared
local Maps = require(Shared.Maps)
local Road = require(Shared.Road)
local MapData = require(Shared.MapData)
local WaveData = require(Shared.Waves)
local Oni = require(Shared.Oni)
local Difficulties = require(Shared.Difficulties)
local Omens = require(Shared.Omens)
local Gear = require(Shared.Gear)
local Forge = require(Shared.Forge)
local Elements = require(Shared.Elements)

local line = Checks.line
local api, checks = {}, {}

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

-- lane <mapId>: lane ids, lengths, gate d values (13.1).
function api.lane(mapId: string?)
	local id = mapId or Maps.first
	local data = Maps.data(id)
	local out = { lanes = {}, gates = {} }
	for _, l in Maps.lanes(data) do
		table.insert(out.lanes, { id = l.id, length = l.total })
	end
	for _, g in data.gates do
		table.insert(out.gates, { id = g.id, d = g.d, lane = g.lane or "all" })
	end
	return out
end

-- The elements of every boss in a wave table, in order.
local function bossElements(waves): { string }
	local out = {}
	for _, w in waves do
		for _, g in w.groups do
			if g.type == "boss" then
				table.insert(out, (Oni.bosses[g.boss] :: any).element)
			end
		end
	end
	return out
end

function checks.m6data()
	local out = {}

	-- D1 registry
	local ids, counts, loads = {}, {}, true
	for _, m in Maps.all do
		table.insert(ids, m.id)
		local okD, data = pcall(Maps.data, m.id)
		local okW, waves = pcall(Maps.waves, m.id)
		loads = loads and okD and okW and data.id == m.id
		table.insert(counts, if okW then #waves else -1)
		loads = loads and okW and #waves == m.waves
	end
	local same = MapData == Maps.data("crow_pine_pass") and WaveData == Maps.waves("crow_pine_pass")
	table.insert(out, line(#Maps.all == 3 and loads and table.concat(counts, ",") == "12,14,15" and same and Maps.first == "crow_pine_pass",
		"m6data/D1 registry", `{table.concat(ids, ", ")}; waves {table.concat(counts, ", ")}; MapData and Waves are map 1 {same}; built {#Maps.list}`))

	-- D2 lanes (world-pass-spec 2.8): laid from roads, so lengths are road studs (tolerance 0.5).
	local ember = Maps.data("ember_pass")
	local el = Maps.lanes(ember)
	local lens, branches, tailSame = {}, {}, true
	for _, l in el do
		table.insert(lens, l.total :: number)
		local _, fork = Road.nearest(l :: any, ember.roads.tail.start)
		table.insert(branches, fork)
	end
	for i = 1, #el[1].points do
		if (i - 1) * (el[1].step :: number) >= 115 then
			tailSame = tailSame and el[1].points[i] == el[2].points[i]
		end
	end
	local function close(a: number, b: number): boolean
		return math.abs(a - b) <= 0.5
	end
	local bamboo = Maps.lanes(Maps.data("bamboo_marsh"))[1].total :: number
	table.insert(out, line(#el == 2 and close(lens[1], 200) and close(lens[2], 200) and close(branches[1], 115) and close(branches[2], 115) and tailSame and close(bamboo, 284),
		"m6data/D2 lanes", `ember lanes {lens[1]}, {lens[2]}; branches {string.format("%.2f", branches[1])}, {string.format("%.2f", branches[2])}; shared from the fork {tailSame}; bamboo {bamboo}`))

	-- D4 wave rows
	local d4, coins, bad = true, {}, {}
	for _, m in Maps.all do
		local laneIds = {}
		for _, l in Maps.lanes(Maps.data(m.id)) do
			laneIds[l.id] = true
		end
		local sum = 0
		for wi, w in Maps.waves(m.id) do
			for _, g in w.groups do
				local okType = Oni.types[g.type] ~= nil
				local okEl = table.find(Elements.LIST, g.element) ~= nil
				local okLane = g.lane == nil or laneIds[g.lane] == true
				local okBoss = g.type ~= "boss" or Oni.bosses[g.boss] ~= nil
				if not (okType and okEl and okLane and okBoss) then
					d4 = false
					table.insert(bad, `{m.id} w{wi} {g.type}`)
				end
				if g.type ~= "boss" and okType then
					sum += g.count * Oni.types[g.type].reward
				end
			end
		end
		coins[m.id] = sum
	end
	d4 = d4 and coins.bamboo_marsh == 9332 and coins.ember_pass == 10082
	table.insert(out, line(d4, "m6data/D4 wave rows", `kill coins crow {coins.crow_pine_pass}, bamboo {coins.bamboo_marsh}, ember {coins.ember_pass}; bad rows {#bad} {table.concat(bad, " ")}`))

	-- D5 difficulties and omens
	local want = { normal = { 1.0, 1.0, 20, 0, 1.0, 1 }, hard = { 1.4, 1.0, 15, 1, 1.5, 2 }, nightfall = { 1.8, 1.1, 10, 2, 2.25, 3 } }
	local d5 = #Difficulties.list == 3
	for id, w in want do
		local d = Difficulties.byId[id]
		d5 = d5 and d ~= nil and near(d.hp, w[1]) and near(d.speed, w[2]) and d.shrine == w[3] and d.omens == w[4] and near(d.reward, w[5]) and d.horns == w[6]
	end
	local omenText = {}
	for _, m in Maps.all do
		for _, d in Difficulties.list do
			local list = Maps.omens(m.id, d.id)
			d5 = d5 and #list == d.omens
			for _, o in list do
				d5 = d5 and Omens.get(o) ~= nil
			end
		end
		table.insert(omenText, `{m.id} {table.concat(Maps.omens(m.id, "hard"), "+")} / {table.concat(Maps.omens(m.id, "nightfall"), "+")}`)
	end
	table.insert(out, line(d5, "m6data/D5 difficulties and omens", `hp 1.0/1.4/1.8, speed x1.1 on Nightfall, shrine 20/15/10; omens {table.concat(omenText, "; ")}`))

	-- D6 gear and recipes
	local d6 = #Gear.list == 10
	for _, p in Gear.list do
		local w0, w5 = Gear.value(p.id, 0), Gear.value(p.id, 5)
		if p.slot == "weapon" then
			d6 = d6 and (if p.element then near(w0, 0.05) and near(w5, 0.15) else near(w0, 0.03) and near(w5, 0.08))
		else
			d6 = d6 and (if p.element then near(w0, 1.0) and near(w5, 2.0) else near(w0, 0.5) and near(w5, 1.0))
		end
		for lv = 0, 5 do
			local c = Forge.cost(p.id, lv)
			d6 = d6 and c ~= nil and #c.mats + 1 <= 4
		end
	end
	local function total(id: string)
		local mats, koban = {}, 0
		for lv = 0, 5 do
			local c = Forge.cost(id, lv) :: any
			koban += c.koban
			for _, m in c.mats do
				mats[m.id] = (mats[m.id] or 0) + m.n
			end
		end
		return mats, koban
	end
	local wm, wk = total("storm_kunai")
	local pm, pk = total("iron_kunai")
	d6 = d6 and wm.iron == 138 and wm.horn_wind == 18 and wk == 5200 and pm.iron == 80 and pk == 2500
	table.insert(out, line(d6, "m6data/D6 gear and recipes", `{#Gear.list} pieces; element weapon to +5: {wm.iron} iron, {wm.horn_wind} horns, {wk} koban; plain to +5: {pm.iron} iron, {pk} koban`))

	-- D7 drops for all 9 cells (wins) and a loss on wave 5 (4 waves cleared) on map 1
	local WANT = {
		crow_pine_pass = { iron = { 30, 45, 68 }, mat = { 8, 12, 18 } },
		bamboo_marsh = { iron = { 39, 59, 88 }, mat = { 9, 14, 20 } },
		ember_pass = { iron = { 47, 70, 105 }, mat = { 10, 14, 21 } },
	}
	local d7, cells = true, {}
	for _, m in Maps.all do
		local bosses = bossElements(Maps.waves(m.id))
		for i, d in Difficulties.list do
			local r = Forge.drops(m.waves, true, d.reward, m.factor, m.material, d.horns, bosses)
			local hornsOk = true
			local hornCount = 0
			for _, e in bosses do
				hornCount += 1
				hornsOk = hornsOk and (r[Forge.horn(e)] or 0) >= d.horns
			end
			local totalHorns = 0
			for k, n in r do
				if string.sub(k, 1, 5) == "horn_" then
					totalHorns += n
				end
			end
			local ok = r.iron == WANT[m.id].iron[i] and r[m.material] == WANT[m.id].mat[i] and hornsOk and totalHorns == hornCount * d.horns
			d7 = d7 and ok
			table.insert(cells, `{m.id} {d.id} iron {r.iron} {m.material} {r[m.material]} horns {totalHorns}`)
		end
	end
	local loss = Forge.drops(4, false, 1, 1, "cord", 1, {})
	local none = Forge.drops(0, false, 1, 1, "cord", 1, { "Earth" })
	d7 = d7 and loss.iron == 8 and loss.cord == 2 and next(none) == nil
	table.insert(out, line(d7, "m6data/D7 drops", `{table.concat(cells, "; ")}; loss on wave 5 iron {loss.iron} cord {loss.cord}; nothing at 0 waves {next(none) == nil}`))
	return out
end

return { api = api, checks = checks, order = { "m6data" } }
