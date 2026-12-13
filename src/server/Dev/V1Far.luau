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
		-- Starting the match queues wave 1. Held at `foes`, its oni fill the same places as ours
		-- instead of arriving on top (the 2026-12-13 runs measured 55 to 60 for an asked 45).
		ctx.waves.capOverride = foes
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
	Checks.context().waves.capOverride = nil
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

	-- The cap: fewer full builds as the field on screen grows, never under the floor.
	local caps = `{FarBuild.cap(30, false)} {FarBuild.cap(60, false)} {FarBuild.cap(96, false)} {FarBuild.cap(120, false)} {FarBuild.cap(120, true)}`
	local least = cfg.crowd.least
	add(FarBuild.cap(30, false) == cfg.maxFull.full and FarBuild.cap(cfg.crowd.over, false) == cfg.maxFull.full
		and FarBuild.cap(96, false) < cfg.maxFull.full and FarBuild.cap(1000, false) == least.full
		and FarBuild.cap(1000, true) == least.low, "cap by crowd", `30 60 96 120 low120: {caps}`)

	-- Off screen: no place taken, and full within the distance.
	local mixed = {}
	for i = 1, 60 do
		mixed[i] = { dist = 10 + i * 0.1, far = false, seen = i > 20 }
	end
	mixed[61] = { dist = cfg.distance.full + 100, far = false, seen = false }
	local out2 = FarBuild.choose(mixed, false)
	local unseen, shown = 0, 0
	for i = 1, 60 do
		if not out2[i] then
			if i > 20 then
				shown += 1
			else
				unseen += 1
			end
		end
	end
	add(unseen == 20 and shown == FarBuild.cap(40, false) and out2[61] == true, "off screen",
		`{unseen} of 20 unseen full, {shown} of 40 seen full, past the distance far={tostring(out2[61])}`)

	local cf = CFrame.lookAt(Vector3.new(0, 38, 46), Vector3.zero)
	local ahead = FarBuild.inView(cf, 70, 1.9, Vector3.zero, cfg.viewReach)
	local behind = FarBuild.inView(cf, 70, 1.9, Vector3.new(0, 38, 120), cfg.viewReach)
	local aside = FarBuild.inView(cf, 70, 1.9, Vector3.new(200, 0, 0), cfg.viewReach)
	add(ahead and not behind and not aside, "in view", `ahead {tostring(ahead)} behind {tostring(behind)} aside {tostring(aside)}`)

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
		local want = FarBuild.cap(120, low)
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
