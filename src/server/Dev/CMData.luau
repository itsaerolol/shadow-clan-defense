-- Clan Map data and rules (clan-map-spec 11.1, T1 to T6): `run cmdata`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Checks = require(script.Parent.Checks)
local Shared = ReplicatedStorage.Shared
local Islands = require(Shared.Islands)
local Maps = require(Shared.Maps)
local Omens = require(Shared.Omens)
local Progress = require(Shared.Progress)
local Difficulties = require(Shared.Difficulties)

local line = Checks.line
local api, checks = {}, {}

local function ids(list): string
	local out = {}
	for _, x in list do
		table.insert(out, if type(x) == "string" then x else x.id)
	end
	table.sort(out)
	return table.concat(out, ",")
end

-- progress.maps with the named "mapId/diff" rows won once.
local function won(...): any
	local out = {}
	for _, key in { ... } do
		local mapId, diff = table.unpack(string.split(key, "/"))
		out[mapId] = out[mapId] or {}
		out[mapId][diff] = { wins = 1 }
	end
	return out
end

local function cellsClear(fw: number, fh: number, cw: number, ch: number, home: number): (boolean, string)
	local rects = { { id = "home", x = 0.05 * fw - home / 2, y = 0.5 * fh - home / 2, w = home, h = home } }
	for _, x in Islands.list do
		local cx, cy = Islands.cell(x.at, fw, fh, cw, ch)
		table.insert(rects, { id = x.id, x = cx - cw / 2, y = cy - ch / 2, w = cw, h = ch })
	end
	for i, a in rects do
		if a.x < 0 or a.y < 0 or a.x + a.w > fw or a.y + a.h > fh then
			return false, `{a.id} leaves the {fw}x{fh} field`
		end
		for j = i + 1, #rects do
			local b = rects[j]
			if a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h then
				return false, `{a.id} overlaps {b.id} at {fw}x{fh}`
			end
		end
	end
	return true, `clear at {fw}x{fh}`
end

function checks.cmdata()
	local out = {}

	-- T1 registry
	local mains, bad, seen = 0, {}, {}
	for _, x in Islands.list do
		if seen[x.id] then
			table.insert(bad, `{x.id} twice`)
		end
		seen[x.id] = true
		if x.kind == "main" then
			mains += 1
			if x.id ~= x.map then
				table.insert(bad, `main {x.id} on {x.map}`)
			end
		end
		if not Maps.get(x.map) then
			table.insert(bad, `{x.id}: arena {x.map}`)
		end
		if x.unlock and not Islands.get(x.unlock) then
			table.insert(bad, `{x.id}: unlock {x.unlock}`)
		end
		for _, o in x.twist do
			if not Omens.get(o) then
				table.insert(bad, `{x.id}: omen {o}`)
			end
		end
		local at, steps = x, 0
		while at and at.unlock and steps <= #Islands.list do
			at, steps = Islands.get(at.unlock), steps + 1
		end
		if steps > #Islands.list then
			table.insert(bad, `{x.id}: unlock cycle`)
		end
	end
	table.insert(out, line(#Islands.list == 9 and mains == 3 and #bad == 0, "cmdata/T1 registry", `{#Islands.list} islands, {mains} main; {table.concat(bad, "; ")}`))

	-- T2 omens
	bad = {}
	for _, x in Islands.list do
		for _, d in Difficulties.list do
			local got = Islands.omens(x.id, d.id)
			local once = {}
			for _, o in got do
				if once[o] then
					table.insert(bad, `{x.id} {d.id}: {o} twice`)
				end
				once[o] = true
			end
			for i, o in x.twist do
				if got[i] ~= o then
					table.insert(bad, `{x.id} {d.id}: twist not first`)
				end
			end
			if x.kind == "main" and table.concat(got, ",") ~= table.concat(Maps.omens(x.map, d.id), ",") then
				table.insert(bad, `{x.id} {d.id}: differs from the arena`)
			end
		end
	end
	local moss = table.concat(Islands.omens("crow_mossback", "nightfall"), ",")
	table.insert(out, line(#bad == 0 and moss == "ironhide,swift,siege", "cmdata/T2 omens", `mossback nightfall {moss}; {table.concat(bad, "; ")}`))

	-- T3 unlock regression: the three map ids answer as before (expected values typed here).
	local C, B, E = "crow_pine_pass", "bamboo_marsh", "ember_pass"
	-- { progress, open C B E, unlocked hard C B E, unlocked nightfall C B E }
	local samples = {
		{ won(), "TFF", "FFF", "FFF" },
		{ won(`{C}/normal`), "TTF", "TFF", "FFF" },
		{ won(`{C}/normal`, `{C}/hard`), "TTF", "TFF", "TFF" },
		{ won(`{C}/normal`, `{B}/normal`), "TTT", "TTF", "FFF" },
		{ won(`{C}/normal`, `{B}/normal`, `{B}/hard`), "TTT", "TTF", "FTF" },
		{ won(`{C}/normal`, `{B}/normal`, `{E}/normal`, `{E}/hard`), "TTT", "TTT", "FFT" },
		{ won(`{C}/hard`), "TFF", "FFF", "TFF" },
		{ won(`{B}/normal`), "TFT", "FFF", "FFF" },
	}
	bad = {}
	local function flags(fn): string
		local s = ""
		for _, id in { C, B, E } do
			s ..= if fn(id) then "T" else "F"
		end
		return s
	end
	for i, s in samples do
		local maps = s[1]
		local open = flags(function(id)
			return Progress.mapOpen(maps, id)
		end)
		local hard = flags(function(id)
			return Progress.unlocked(maps, id, Difficulties.byId.hard)
		end)
		local night = flags(function(id)
			return Progress.unlocked(maps, id, Difficulties.byId.nightfall)
		end)
		if open ~= s[2] or hard ~= s[3] or night ~= s[4] then
			table.insert(bad, `sample {i}: {open} {hard} {night}`)
		end
	end
	table.insert(out, line(#bad == 0, "cmdata/T3 unlocks unchanged", table.concat(bad, "; ")))

	-- T4 side unlock
	local one = won(`{C}/normal`)
	local open = {}
	for _, x in Islands.list do
		if Progress.mapOpen(one, x.id) then
			table.insert(open, x.id)
		end
	end
	table.insert(out, line(ids(open) == ids({ C, "crow_mossback", "crow_hollow", B }), "cmdata/T4 side unlock", ids(open)))

	-- T5 no overlap at both sizes
	local a, why1 = cellsClear(852, 536, 150, 132, 40)
	local b, why2 = cellsClear(464, 216, 84, 66, 40)
	table.insert(out, line(a and b, "cmdata/T5 nodes fit", `{why1}; {why2}`))

	-- T6 one row adds an island; a new map row yields its main island
	local row = { id = "t_ice", name = "Test Ice", map = C, theme = "ice", kind = "main", province = 2, twist = { "swift" }, at = { 0.5, 0.5 }, order = 40 }
	table.insert(Islands.rows, row)
	Islands.rebuild()
	local ice = Islands.get("t_ice")
	local okRow = ice ~= nil and ice.theme == "ice" and ice.province == 2 and Islands.list[#Islands.list] == ice
		and table.concat(Islands.omens("t_ice", "normal"), ",") == "swift"
	table.remove(Islands.rows)
	local map = table.clone(Maps.list[1]) :: any
	map.id, map.name, map.order, map.at, map.province = "t_map", "Test Map", 9, { 0.1, 0.9 }, 2
	table.insert(Maps.list, map)
	Maps.byId.t_map = map
	Islands.rebuild()
	local made = Islands.of("t_map")
	local okMap = made ~= nil and made.kind == "main" and made.at[1] == 0.1 and made.province == 2
	table.remove(Maps.list)
	Maps.byId.t_map = nil
	Islands.rebuild()
	table.insert(out, line(okRow and okMap and #Islands.list == 9 and Islands.get("t_ice") == nil, "cmdata/T6 one row adds", `row {okRow}, map {okMap}, back to {#Islands.list}`))

	return out
end

return { api = api, checks = checks, order = { "cmdata" } }
