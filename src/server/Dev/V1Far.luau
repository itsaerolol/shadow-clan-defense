-- Far-ninja render test (gap 2, VP1): a field of ninjas to measure, and the pure rules.
--   DevChecks farfill [n=120] [tier=2] [oni=45]   every ninja type in turn, four owners, held waves
--   DevChecks farclear
-- Then on the client: D:Invoke("farPerf", 3) reports draw calls and triangles, far builds on and off.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local FarBuild = require(ReplicatedStorage.Shared.FarBuild)
local Placement = require(ReplicatedStorage.Shared.Placement)
local UnitLooks = require(ReplicatedStorage.Shared.UnitLooks)
local Units = require(ReplicatedStorage.Shared.Units)
local Checks = require(script.Parent.Checks)
local Match = script.Parent.Parent.Match
local Towers = require(Match.Towers)
local Gates = require(Match.Gates)
local Enemies = require(Match.Enemies)
local Debug = require(Match.Debug)

local line = Checks.line
local H = Checks.helpers
local A = Checks.api
local api, checks = {}, {}

local job = 0

local function holdGates()
	for _, g in Gates.list do
		g.max, g.hp, g.broken = 1000000, 1000000, false
		if g.model then
			g.model:SetAttribute("Hp", g.hp)
			g.model:SetAttribute("Max", g.max)
		end
	end
end

function api.farfill(n: number?, tier: number?, oni: number?)
	local count, level, foes = n or 120, tier or 2, oni or 45
	job += 1
	local mine = job
	A.newMatch()
	local ctx = Checks.context()
	local me = assert(Checks.player(), "no player")
	-- Apart from each other where the map allows, then filling in.
	local placed, taken = 0, {}
	local spots = H.spots(H.SPOT)
	local used: { [number]: boolean } = {}
	for pass = 1, 2 do
		for i, spot in spots do
			if placed >= count then
				break
			end
			if not used[i] and (pass == 2 or Placement.check(spot, taken)) then
				used[i] = true
				local owner = if placed % 4 == 0 then me.UserId else -(placed % 4)
				Towers.devPlace(owner, Units.list[(placed % #Units.list) + 1].id, spot, level)
				table.insert(taken, spot)
				placed += 1
			end
		end
	end
	if foes > 0 then
		Debug.noDamage = true
		ctx.waves.hold = true
		Debug.startMatch()
		Enemies.clear()
		local types = { "gaki", "gaki", "gaki", "kakeri", "dozan" }
		local elements = { "Fire", "Wind", "Earth", "Water" }
		task.spawn(function()
			local spawned = 0
			while job == mine do
				if spawned < foes and Enemies.count() < ctx.waves.oniCap() then
					Debug.spawn(types[(spawned % #types) + 1], elements[(spawned % 4) + 1], 1000)
					spawned += 1
				end
				holdGates()
				task.wait(0.25)
			end
		end)
	end
	return { units = placed, tier = level, oni = foes }
end

function api.farclear()
	job += 1
	Debug.noDamage = false
	A.newMatch()
	Checks.context().waves.hold = false
	return true
end

function checks.farunits()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `farunits/{name}`, detail))
	end
	local cfg = Config.FAR_UNITS

	-- Every ninja keeps its element pieces and at least one big piece; the body and the hood go.
	local bad = {}
	for _, u in Units.list do
		local element, silhouette = 0, 0
		for _, p in UnitLooks.get(u.id).pieces do
			local longest = math.max(p.size.X, p.size.Y, p.size.Z)
			if FarBuild.KEEP[p.name] then
				element += 1
			elseif not p.fit and FarBuild.keeps(p.name, longest) then
				silhouette += 1
			end
		end
		if element < 3 or silhouette < 1 then
			table.insert(bad, `{u.id} {element}/{silhouette}`)
		end
	end
	add(#bad == 0, "element and silhouette kept", table.concat(bad, ", "))
	add(not FarBuild.keeps("Head", 1.2) and not FarBuild.keeps("Hood", 1.46) and not FarBuild.keeps("GearCharm", 0.5)
		and FarBuild.keeps("TierTail", 0.2, true) and FarBuild.keeps("Sash", 0.1), "keep rules", "body and hood go, tier and sash stay")

	-- 120 ninjas in one place: only the cap stays full, in both detail settings.
	for _, low in { false, true } do
		local items = {}
		for i = 1, 120 do
			items[i] = { dist = 10 + i * 0.1, far = false }
		end
		local far = FarBuild.choose(items, low)
		local full = 0
		for i = 1, 120 do
			full += if far[i] then 0 else 1
		end
		local want = if low then cfg.maxFull.low else cfg.maxFull.full
		add(full == want and not far[1] and far[120] == true, `cap {if low then "low" else "full"}`, `{full} full of 120, want {want}`)
	end

	-- Distance, slack and the open panel.
	local d = cfg.distance.full
	local r = FarBuild.choose({
		{ dist = d + cfg.hysteresis - 1, far = false }, -- stays full inside the slack
		{ dist = d - cfg.hysteresis + 1, far = true }, -- stays far inside the slack
		{ dist = d + 100, far = false },
		{ dist = d + 100, far = true, picked = true },
	}, false)
	add(not r[1] and r[2] == true and r[3] == true and not r[4], "distance", `{tostring(r[1])} {tostring(r[2])} {tostring(r[3])} {tostring(r[4])}`)
	return out
end

return { api = api, checks = checks, order = { "farunits" } }
