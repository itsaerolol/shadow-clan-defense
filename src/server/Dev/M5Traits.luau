-- M5 trait hooks and checks (m5-spec 13.1 dummy, unitStats; 13.5 U1 to U19). Dummies are oni
-- held at a fixed flat spot; units come from Towers.devPlace (any id, any tier, no price).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Match = ServerScriptService.Server.Match
local Enemies = require(Match.Enemies)
local Towers = require(Match.Towers)
local Debug = require(Match.Debug)
local Oni = require(ReplicatedStorage.Shared.Oni)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}

local ORIGIN = Vector3.new(-40, 0, -90) -- open ground for trait tests; dummies do not use the lane

local function me(): Player
	return assert(Checks.player(), "no player")
end

-- dummy <typeId> <element> [hp] [x z]: one oni that stands still. Returns the record.
function api.dummy(typeId: string, element: string, hp: number?, x: number?, z: number?)
	local def = assert(Oni.types[typeId], typeId)
	local base = if def.boss then 1600 else def.hp
	local want = hp or 1000
	local e = Debug.spawn(typeId, element, want / base)
	e.hp, e.maxHp = want, want
	e.fixedPos = Vector3.new(x or ORIGIN.X, 0, z or ORIGIN.Z)
	e.model:SetAttribute("Hp", want)
	e.model:SetAttribute("MaxHp", want)
	e.model:PivotTo(CFrame.new(e.fixedPos + Vector3.new(0, e.standY, 0)))
	return e
end

-- unitAt <unitId> <x> <z> [tier]: a unit for the local player through Towers.devPlace.
function api.unitAt(unitId: string, x: number, z: number, tier: number?)
	local t = Towers.devPlace(me().UserId, unitId, Vector3.new(x, 0, z), tier)
	return t.id
end

local function towerFor(id: number)
	for _, t in Towers.list do
		if t.id == id then
			return t
		end
	end
	return nil
end

-- unitStats <towerId>: what one placed unit has done.
function api.unitStats(id: number)
	local t = towerFor(id)
	if not t then
		return "no such unit"
	end
	return { damage = t.damage, hits = t.hits, kills = t.kills, burn = t.burnDamage, jumps = t.jumps, stuns = t.stuns, soaks = t.soaks }
end

local function drop(t)
	local i = table.find(Towers.list, t)
	if i then
		table.remove(Towers.list, i)
	end
	t.model:Destroy()
	Towers.recomputeRally()
end

local function clearField()
	for i = #Towers.list, 1, -1 do
		drop(Towers.list[i])
	end
	for i = #Enemies.list, 1, -1 do
		Enemies.remove(Enemies.list[i])
	end
end

-- Hits on the field while fn runs: { amount, oniId, t } in order (t: Enemies.time).
local function watch(fn)
	local old = Enemies.onHit
	local hits = {}
	Enemies.onHit = function(pos, amount, matchup, element, oniId)
		table.insert(hits, { amount = amount, oni = oniId, t = Enemies.time })
		old(pos, amount, matchup, element, oniId)
	end
	local ok, err = pcall(fn, hits)
	Enemies.onHit = old
	if not ok then
		error(err, 0)
	end
	return hits
end

-- Waits until `secs` of match time pass (or fn() is true, if given). Real-time cap from scale.
local function gameFor(secs: number, fn: (() -> boolean)?)
	local t0 = Enemies.time
	H.waitFor(function()
		return Enemies.time - t0 >= secs or (fn ~= nil and fn())
	end, H.realTime(secs) + 2)
end

local function of(hits, oniId: number)
	local out = {}
	for _, h in hits do
		if h.oni == oniId then
			table.insert(out, h.amount)
		end
	end
	return out
end

local function at(dx: number, dz: number?): (number, number)
	return ORIGIN.X + dx, ORIGIN.Z + (dz or 0)
end

function checks.m5traits()
	local out = {}
	Checks.api.newMatch()
	clearField()

	-- U1 burn: one hit 10, then 6 every 0.5 s for 3 s (36), Burning true for 3 s.
	do
		local e = api.dummy("gaki", "Earth", 1000, at(0))
		local t = towerFor(api.unitAt("okibi", at(-10)))
		-- One shot, however slow the frame: at timeScale 4 a hitch lets a 1.2 s cooldown fire twice.
		local once = table.clone(t.unit)
		once.levels = table.clone(once.levels)
		once.levels[t.level] = table.clone(once.levels[t.level])
		once.levels[t.level].cooldown = 1000
		t.unit = once
		local burningMid = false
		local hits = watch(function(h)
			gameFor(3, function()
				return #h > 0
			end)
			drop(t) -- one hit only: the burn carries on alone
			local t0 = Enemies.time
			gameFor(1.5)
			burningMid = e.model:GetAttribute("Burning") == true
			gameFor(3.2 - (Enemies.time - t0))
		end)
		local amounts = of(hits, e.id)
		local ticks, sum = 0, 0
		for i = 2, #amounts do
			ticks += 1
			sum += amounts[i]
		end
		local allSix = true
		for i = 2, #amounts do
			if amounts[i] ~= 6 then
				allSix = false
			end
		end
		table.insert(out, line(amounts[1] == 10 and ticks == 6 and sum == 36 and allSix and burningMid and e.model:GetAttribute("Burning") == false,
			"m5traits/U1 burn", `hit {amounts[1]}, then {ticks} ticks of {amounts[2]} = {sum}, burning mid {burningMid}, after {e.model:GetAttribute("Burning")}`))
		clearField()
	end

	-- U2 burn does not stack: two Okibi, burn ticks stay 6 at 2 a second.
	do
		local e = api.dummy("gaki", "Earth", 100000, at(0))
		api.unitAt("okibi", at(-10))
		api.unitAt("okibi", at(-10, 4))
		local t0
		local hits = watch(function(h)
			gameFor(3, function()
				return #h > 0
			end)
			t0 = Enemies.time
			gameFor(4)
		end)
		local ticks, other = 0, 0
		for _, h in hits do
			if h.t > t0 + 0.01 then
				if h.amount == 6 then
					ticks += 1
				elseif h.amount ~= 10 then
					other += 1
				end
			end
		end
		table.insert(out, line(ticks >= 7 and ticks <= 9 and other == 0, "m5traits/U2 burn does not stack", `{ticks} ticks of 6 in 4 s (2 a second), other amounts {other}`))
		clearField()
	end

	-- U3 burn and the wheel: Wind dummy ticks 9, Water dummy ticks 5.
	do
		local got = {}
		for _, el in { "Wind", "Water" } do
			local e = api.dummy("gaki", el, 100000, at(0))
			local t = towerFor(api.unitAt("okibi", at(-10)))
			local hits = watch(function(h)
				gameFor(3, function()
					return #h > 0
				end)
				drop(t)
				gameFor(1.2)
			end)
			local a = of(hits, e.id)
			got[el] = { a[1], a[2] }
			clearField()
		end
		table.insert(out, line(got.Wind[1] == 15 and got.Wind[2] == 9 and got.Water[1] == 8 and got.Water[2] == 5,
			"m5traits/U3 burn and the wheel", `Wind hit {got.Wind[1]} tick {got.Wind[2]}, Water hit {got.Water[1]} tick {got.Water[2]}`))
	end

	-- U4 burn kill pays: 20 HP dies to the burn; the owner gets the kill coins and Kills goes up.
	do
		local p = me()
		Checks.api.coins(0)
		local kills0 = workspace:GetAttribute("Kills") or 0
		local e = api.dummy("gaki", "Earth", 20, at(0))
		local t = towerFor(api.unitAt("okibi", at(-10)))
		gameFor(4, function()
			return not e.alive
		end)
		gameFor(0.5)
		local coins = p:GetAttribute("Coins") or 0
		table.insert(out, line(not e.alive and t.kills == 1 and t.burnDamage > 0 and coins > 0 and (workspace:GetAttribute("Kills") or 0) == kills0 + 1,
			"m5traits/U4 burn kill pays", `dead {not e.alive}, unit kills {t.kills}, burn damage {t.burnDamage}, coins {coins}, Kills +{(workspace:GetAttribute("Kills") or 0) - kills0}`))
		clearField()
	end

	-- U5 prefer: Okibi hits each of two dummies once before either twice.
	do
		local a = api.dummy("gaki", "Earth", 100000, at(0))
		local b = api.dummy("gaki", "Earth", 100000, at(0, 5))
		api.unitAt("okibi", at(-10, 2))
		local hits = watch(function(h)
			gameFor(5, function()
				local n = 0
				for _, x in h do
					if x.amount == 10 then
						n += 1
					end
				end
				return n >= 2
			end)
		end)
		local mains = {}
		for _, h in hits do
			if h.amount == 10 then
				table.insert(mains, h.oni)
			end
		end
		table.insert(out, line(#mains >= 2 and mains[1] ~= mains[2] and (mains[1] == a.id or mains[1] == b.id),
			"m5traits/U5 prefer unburned", `first two hits on {mains[1]} then {mains[2]}`))
		clearField()
	end

	-- U6 chain: three dummies 6 apart, one in range: 22, 15, 11. A fourth 9 further takes nothing.
	-- U7 chain never repeats: two dummies, each hit once by one shot.
	do
		local A = api.dummy("gaki", "Water", 100000, at(0))
		local B = api.dummy("gaki", "Water", 100000, at(6))
		local C = api.dummy("gaki", "Water", 100000, at(12))
		local D = api.dummy("gaki", "Water", 100000, at(21))
		local t = towerFor(api.unitAt("tsumuji", at(-14)))
		local hits = watch(function(h)
			gameFor(3, function()
				return #h > 0
			end)
			drop(t)
			gameFor(0.3)
		end)
		local a, b, c, d = of(hits, A.id), of(hits, B.id), of(hits, C.id), of(hits, D.id)
		table.insert(out, line(a[1] == 22 and b[1] == 15 and c[1] == 11 and #d == 0 and #a == 1,
			"m5traits/U6 chain", `{a[1]}, {b[1]}, {c[1]}; the fourth took {#d} hits`))
		clearField()
		local X = api.dummy("gaki", "Water", 100000, at(0))
		local Y = api.dummy("gaki", "Water", 100000, at(6))
		t = towerFor(api.unitAt("tsumuji", at(-14)))
		hits = watch(function(h)
			gameFor(3, function()
				return #h > 0
			end)
			drop(t)
			gameFor(0.3)
		end)
		local x, y = of(hits, X.id), of(hits, Y.id)
		table.insert(out, line(#x == 1 and #y == 1 and t.jumps == 1, "m5traits/U7 chain never repeats", `hits {#x} and {#y}, jumps {t.jumps}`))
		clearField()
	end

	-- U16 inferno: Hinowa tier 1, every oni in the splash takes 40 and burns at 14 a second.
	do
		local list = { api.dummy("gaki", "Earth", 100000, at(0)), api.dummy("gaki", "Earth", 100000, at(3)), api.dummy("gaki", "Earth", 100000, at(0, 4)) }
		local t = towerFor(api.unitAt("hinowa", at(-12)))
		local hits = watch(function(h)
			gameFor(3, function()
				return #h > 0
			end)
			drop(t)
			gameFor(0.7)
		end)
		local ok, seen = true, {}
		for _, e in list do
			local a = of(hits, e.id)
			table.insert(seen, `{a[1]}/{a[2]}`)
			if a[1] ~= 40 or a[2] ~= 7 or e.model:GetAttribute("Burning") ~= true then
				ok = false
			end
		end
		table.insert(out, line(ok, "m5traits/U16 inferno", `hit/tick per dummy {table.concat(seen, ", ")} (14 a second = 7 a tick)`))
		clearField()
	end

	-- U17 default target: Oroshi and Tsubute start on Strongest; TARGET still cycles.
	do
		local o = towerFor(api.unitAt("oroshi", at(0)))
		local s = towerFor(api.unitAt("tsubute", at(6)))
		local k = towerFor(api.unitAt("kaen", at(12)))
		local m1, m2, m3 = o.model:GetAttribute("Target"), s.model:GetAttribute("Target"), k.model:GetAttribute("Target")
		Towers.cycleTarget(me(), o.id)
		table.insert(out, line(m1 == "Strongest" and m2 == "Strongest" and m3 == "First" and o.model:GetAttribute("Target") == "First",
			"m5traits/U17 default target", `Oroshi {m1}, Tsubute {m2}, Kaen {m3}; Oroshi after TARGET {o.model:GetAttribute("Target")}`))
		clearField()
	end

	Checks.api.newMatch()
	return out
end

-- S3: stun, soak, rally (U8 to U15, U18, U19).
function checks.m5traits2()
	local out = {}
	Checks.api.newMatch()
	clearField()

	-- U8 stun: Jinari tier 1 on a walking Gaki: it stops 0.6 s; a hit inside the 3 s immunity
	-- does not stop it again. Stunned matches.
	do
		local e = Debug.spawn("gaki", "Fire", 100000 / 50, 60)
		local pos = Enemies.position(e)
		local t = towerFor(api.unitAt("jinari", pos.X + 10, pos.Z))
		H.waitFor(function()
			return t.stuns > 0
		end, H.realTime(3))
		local t0, d0, attr0 = Enemies.time, e.d, e.model:GetAttribute("Stunned")
		local length = e.stunUntil - Enemies.time
		gameFor(0.4)
		local still = e.d == d0
		gameFor(3.0)
		local stunsLater, hitsLater, moved, attr1 = t.stuns, t.hits, e.d > d0, e.model:GetAttribute("Stunned")
		table.insert(out, line(attr0 == true and still and length > 0.4 and length <= 0.61 and stunsLater == 1 and hitsLater >= 2 and moved and attr1 == false,
			"m5traits/U8 stun", `stopped {string.format("%.2f", length)} s, held {still}, then {hitsLater} hits and {stunsLater} stun in {string.format("%.1f", Enemies.time - t0)} s, moving {moved}`))
		clearField()
	end

	-- U9 stun at a gate: no gate hits while stunned, hits again after.
	do
		local e = api.dummy("gaki", "Fire", 100000, at(0))
		local hitsGate = 0
		local old = Enemies.onGateHit
		Enemies.onGateHit = function(x)
			if x == e then
				hitsGate += 1
			end
		end
		e.stopped = "test"
		e.gateTimer = 0
		Enemies.applyStun(e, 3)
		gameFor(1.5)
		local during = hitsGate
		gameFor(3.5)
		local after = hitsGate
		Enemies.onGateHit = old
		e.stopped = nil
		table.insert(out, line(during == 0 and after > 0, "m5traits/U9 stun at a gate", `gate hits while stunned {during}, after {after}`))
		clearField()
	end

	-- U10 boss stun: a quarter of the time.
	do
		local b = api.dummy("boss", "Fire", 5000, at(0))
		Enemies.applyStun(b, 0.6)
		local len = b.stunUntil - Enemies.time
		table.insert(out, line(math.abs(len - 0.15) < 0.01, "m5traits/U10 boss stun", `0.6 s stun on the boss lasts {string.format("%.2f", len)} s`))
		clearField()
	end

	-- U11 soak: Mizore tier 1, then a Kaen hit: 22. After 4 s: 20. Burn ticks x1.10.
	do
		local e = api.dummy("gaki", "Earth", 100000, at(0))
		local m = towerFor(api.unitAt("mizore", at(-12)))
		H.waitFor(function()
			return m.soaks > 0
		end, H.realTime(3))
		drop(m)
		local soakedAttr = e.model:GetAttribute("Soaked")
		local k = towerFor(api.unitAt("kaen", at(-10)))
		local h1 = watch(function(h)
			gameFor(2, function()
				return #h > 0
			end)
		end)
		drop(k)
		gameFor(4.2)
		local unsoaked = e.model:GetAttribute("Soaked")
		k = towerFor(api.unitAt("kaen", at(-10)))
		local h2 = watch(function(h)
			gameFor(2, function()
				return #h > 0
			end)
		end)
		drop(k)
		-- burn tick on a soaked dummy: Okibi's 6 becomes 7 (6.6 rounded)
		Enemies.applySoak(e, 0.10, 10)
		local o = towerFor(api.unitAt("okibi", at(-10)))
		local h3 = watch(function(h)
			gameFor(2, function()
				return #h > 0
			end)
			drop(o)
			gameFor(0.7)
		end)
		local a3 = of(h3, e.id)
		table.insert(out, line(soakedAttr == true and h1[1] and h1[1].amount == 22 and unsoaked == false and h2[1] and h2[1].amount == 20 and a3[1] == 11 and a3[2] == 7,
			"m5traits/U11 soak", `Kaen on soaked {h1[1] and h1[1].amount}, after 4 s {h2[1] and h2[1].amount}; Okibi hit {a3[1]} tick {a3[2]} (want 11 and 7)`))
		clearField()
	end

	-- U12 rally: Kaen 8 from Noroshi deals 22; at 11, 20. Rallied matches. Sell Noroshi: 20.
	-- Noroshi does not rally itself.
	do
		local function kaenHit(): number?
			local h = watch(function(h)
				gameFor(2.5, function()
					for _, x in h do
						if x.amount ~= 14 then
							return true
						end
					end
					return false
				end)
			end)
			for _, x in h do
				if x.amount ~= 14 then
					return x.amount
				end
			end
			return nil
		end
		local e = api.dummy("gaki", "Earth", 100000, at(0))
		local k = towerFor(api.unitAt("kaen", at(-10)))
		local n = towerFor(api.unitAt("noroshi", at(-10, 8)))
		local near, rallied, selfR = kaenHit(), k.model:GetAttribute("Rallied"), n.rally
		drop(n)
		n = towerFor(api.unitAt("noroshi", at(-10, 11)))
		local far, ralliedFar = kaenHit(), k.model:GetAttribute("Rallied")
		drop(n)
		n = towerFor(api.unitAt("noroshi", at(-10, 8)))
		Towers.sell(me(), n.id)
		local sold, ralliedSold = kaenHit(), k.model:GetAttribute("Rallied")
		table.insert(out, line(near == 22 and rallied == true and selfR == 1 and far == 20 and ralliedFar == false and sold == 20 and ralliedSold == false and e.alive,
			"m5traits/U12 rally", `at 8 studs {near} (Rallied {rallied}), at 11 {far}, after selling {sold}; Noroshi's own factor {selfR}`))
		clearField()

		-- U13 rally does not stack: two players' Noroshi near one Kaen: x1.10, not x1.21.
		e = api.dummy("gaki", "Earth", 100000, at(0))
		k = towerFor(api.unitAt("kaen", at(-10)))
		towerFor(api.unitAt("noroshi", at(-10, 6)))
		local other = Towers.devPlace(-1001, "noroshi", Vector3.new(ORIGIN.X - 10, 0, ORIGIN.Z - 6), 1)
		local two = kaenHit()
		table.insert(out, line(two == 22 and math.abs(k.rally - 1.10) < 1e-9 and other.ownerId == -1001, "m5traits/U13 rally does not stack", `two Noroshi: Kaen hits {two}, factor {k.rally}`))
		clearField()
	end

	-- U14 area slow: Yunagi tier 1, three dummies in the splash, all slowed 40%.
	do
		local list = { api.dummy("gaki", "Fire", 100000, at(0)), api.dummy("gaki", "Fire", 100000, at(4)), api.dummy("gaki", "Fire", 100000, at(0, 5)) }
		local y = towerFor(api.unitAt("yunagi", at(-12)))
		H.waitFor(function()
			return y.hits > 0
		end, H.realTime(3))
		local ok, seen = true, {}
		for _, e in list do
			table.insert(seen, tostring(e.slow))
			if math.abs(e.slow - 0.4) > 1e-9 or e.model:GetAttribute("Slowed") ~= true then
				ok = false
			end
		end
		table.insert(out, line(ok, "m5traits/U14 area slow", `slows {table.concat(seen, ", ")}`))
		clearField()
	end

	-- U15 quake: Ishizue tier 1, every oni in the splash takes 44 and is stunned 0.5 s.
	do
		local list = { api.dummy("gaki", "Fire", 100000, at(0)), api.dummy("gaki", "Fire", 100000, at(4)), api.dummy("gaki", "Fire", 100000, at(0, 5)) }
		local q = towerFor(api.unitAt("ishizue", at(-12)))
		local stunLen = {}
		local hits = watch(function(h)
			gameFor(3, function()
				return #h > 0
			end)
			drop(q)
		end)
		for _, e in list do
			local at0
			for _, x in hits do
				if x.oni == e.id then
					at0 = x.t
					break
				end
			end
			table.insert(stunLen, if at0 then e.stunUntil - at0 else -1)
		end
		local ok, seen = true, {}
		for i, e in list do
			local a = of(hits, e.id)
			table.insert(seen, `{a[1]}/{string.format("%.2f", stunLen[i])} s`)
			if a[1] ~= 44 or math.abs(stunLen[i] - 0.5) > 0.01 then
				ok = false
			end
		end
		table.insert(out, line(ok, "m5traits/U15 quake", `hit/stun per dummy {table.concat(seen, ", ")}`))
		clearField()
	end

	-- U18 formula order: Kaen Level 6, 2 stars, rallied 10%, on a soaked 10% Wind dummy: 43.
	do
		local e = api.dummy("gaki", "Wind", 100000, at(0))
		local k = towerFor(api.unitAt("kaen", at(-10)))
		k.ownerLevel, k.ownerStars = 6, 2
		local n = Towers.devPlace(-1001, "noroshi", Vector3.new(ORIGIN.X - 10, 0, ORIGIN.Z + 30), 1) -- out of reach of the dummy
		n.pos = Vector3.new(ORIGIN.X - 10, 0, ORIGIN.Z + 9)
		Towers.recomputeRally()
		n.cd = 1e9 -- it never fires
		Enemies.applySoak(e, 0.10, 30)
		local h = watch(function(hh)
			gameFor(2, function()
				return #hh > 0
			end)
		end)
		table.insert(out, line(h[1] and h[1].amount == 43, "m5traits/U18 formula order", `hit {h[1] and h[1].amount} (want floor(20 x 1.18 x 1.10 x 1.10 x 1.5 + 0.5) = 43)`))
		clearField()
	end

	-- U19 Hits budget: Nowaki tier 4 on a pack with two Okibi burning it: at most 10 sends a second.
	do
		local HitBatch = require(Match.HitBatch)
		local sends = 0
		local old = HitBatch.trim
		HitBatch.trim = function(b)
			sends += 1
			return old(b)
		end
		for i = 0, 7 do
			api.dummy("gaki", "Earth", 100000, at((i % 4) * 2, math.floor(i / 4) * 2))
		end
		local nx, nz = at(-12)
		local ax, az = at(-10, 4)
		local bx, bz = at(-10, -4)
		api.unitAt("nowaki", nx, nz, 4)
		api.unitAt("okibi", ax, az, 4)
		api.unitAt("okibi", bx, bz, 4)
		local r0 = os.clock()
		task.wait(3)
		local real = os.clock() - r0
		HitBatch.trim = old
		local perSec = sends / real
		table.insert(out, line(perSec <= 10.5 and sends > 0, "m5traits/U19 Hits budget", `{sends} sends in {string.format("%.1f", real)} s real ({string.format("%.1f", perSec)} a second)`))
		clearField()
	end

	Checks.api.newMatch()
	return out
end

api.clearField = clearField
api._watch = watch
api._gameFor = gameFor
api._of = of
api._at = at
api._towerFor = towerFor
api._drop = drop

return { api = api, checks = checks, order = { "m5traits", "m5traits2" } }
