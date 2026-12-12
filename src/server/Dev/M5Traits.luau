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

api.clearField = clearField
api._watch = watch
api._gameFor = gameFor
api._of = of
api._at = at
api._towerFor = towerFor
api._drop = drop

return { api = api, checks = checks, order = { "m5traits" } }
