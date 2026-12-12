-- Gates stop the oni (owner playtest 1, G8). Two checks:
--   G8 stale: nothing outside the Rojo tree runs. A place saved before the source moved into
--     folders still held the old `Server.Main`, which called `Gates.setup` without the map data:
--     that emptied the gate list, so every oni walked through full-health gates.
--   G8 stops: on every map and difficulty, oni of every type that does not leap walk from the start
--     of each lane and stop at every standing gate in turn, hitting it, as the gates are broken.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

local Checks = require(script.Parent.Checks)
local Match = ServerScriptService.Server.Match
local Debug = require(Match.Debug)
local Enemies = require(Match.Enemies)
local Gates = require(Match.Gates)
local Waves = require(Match.Waves)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Config = require(ReplicatedStorage.Shared.Config)
local Oni = require(ReplicatedStorage.Shared.Oni)

local line = Checks.line
local H = Checks.helpers
local checks = {}

local STRONG = 1e7

-- Children of `node` that are not in `want`.
local function extras(node: Instance, want: { [string]: boolean }, label: string): { string }
	local out = {}
	for _, c in node:GetChildren() do
		if not want[c.Name] then
			table.insert(out, `{label}.{c.Name}`)
		end
	end
	return out
end

local function types(): { string }
	local out = {}
	for id, def in Oni.types do
		if not def.leapsGates then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

-- The first standing gate on a lane, by path distance.
local function front(lane: string): any
	local best = nil
	for _, g in Gates.list do
		if not g.broken and (g.data.lane == nil or g.data.lane == lane) and (not best or g.d < best.d) then
			best = g
		end
	end
	return best
end

-- One map on one difficulty. Returns nil, or what went wrong.
local function walk(mapId: string, diffId: string): string?
	local data = Maps.data(mapId)
	Checks.api.scene("Match", mapId, diffId)
	Waves.lockTeam() -- a roster change would reset gate HP mid-test
	if #Gates.list ~= #data.gates then
		return `{#Gates.list} gates loaded, the map has {#data.gates}`
	end
	for _, g in Gates.list do
		g.max, g.hp = STRONG, STRONG
	end
	local mine = {}
	for _, l in Maps.lanes(data) do
		for _, id in types() do
			local e = Debug.hooks.spawn(id, "Fire", 100, 0, l.id)
			table.insert(mine, { e = e, lane = l.id, type = id })
		end
	end
	while true do
		local want = {} -- [lane] = the gate every oni on it must stop at next
		local any = false
		for _, m in mine do
			want[m.lane] = front(m.lane)
			any = any or want[m.lane] ~= nil
		end
		if not any then
			return nil
		end
		-- The slowest walker (a boss) from the portal to the farthest of these gates, plus slack.
		local far = 0
		for _, g in want do
			far = math.max(far, g.d)
		end
		local limit = far / 3.5 + 8
		local t0 = Enemies.time
		local function arrived(): boolean
			for _, m in mine do
				local g = want[m.lane]
				if g and (m.e.stopped ~= g.id) then
					return false
				end
			end
			return true
		end
		H.waitFor(function()
			return arrived() or Enemies.time - t0 > limit
		end, H.realTime(limit + 5))
		for _, m in mine do
			local g = want[m.lane]
			if not g then
				continue
			end
			if not m.e.alive then
				return `{m.type} on {m.lane} left the field before {g.name} (d {g.d})`
			end
			if m.e.stopped ~= g.id or m.e.d > g.d - Config.GATE_STOP.distance + 1e-3 then
				return `{m.type} on {m.lane} at d {math.floor(m.e.d)}, stopped {m.e.stopped or "nowhere"}, wants {g.name} (d {g.d})`
			end
		end
		-- Every gate reached takes damage.
		local hp = {}
		for _, g in want do
			hp[g.id] = g.hp
		end
		local t1 = Enemies.time
		H.waitFor(function()
			return Enemies.time - t1 >= 2
		end, H.realTime(5))
		local broke = {}
		for _, g in want do
			if not broke[g.id] then
				if g.hp >= hp[g.id] then
					return `{g.name} took no damage`
				end
				broke[g.id] = true
				Debug.hooks.damageGate(g.id, STRONG * 2)
			end
		end
	end
end

function checks.m6gates()
	local out = {}

	local stale = extras(ServerScriptService.Server, { Boot = true, Core = true, Dev = true, Match = true, Lobby = true }, "Server")
	for _, x in extras(StarterPlayer.StarterPlayerScripts.Client, { Core = true, Dev = true, Match = true, Lobby = true }, "Client") do
		table.insert(stale, x)
	end
	table.insert(out, line(#stale == 0, "m6gates/G8 stale scripts", if #stale == 0 then "only the Rojo tree runs" else table.concat(stale, ", ")))

	local rows, ok = {}, true
	for _, m in Maps.list do
		for _, d in Difficulties.list do
			local bad = walk(m.id, d.id)
			if bad then
				ok = false
				table.insert(rows, `{m.id} {d.id}: {bad}`)
			end
		end
	end
	table.insert(out, line(ok, "m6gates/G8 stops", if ok then `{#Maps.list} maps x {#Difficulties.list} difficulties: {table.concat(types(), ", ")} stopped at every standing gate on every lane and hit it` else table.concat(rows, "; ")))

	Checks.api.scene("Match")
	return out
end

return { checks = checks, order = { "m6gates" } }
