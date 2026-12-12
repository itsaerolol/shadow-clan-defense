-- M5 review checks (reviews/m5-review.md R3, R5, R6, R10, L5). In the suite as `m5review`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Core = Server.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Services = require(Core.Services)
local Template = require(Core.Profile.Template)
local LobbyRemotes = require(Server.Lobby.Remotes)
local RecruitServer = require(Server.Lobby.Recruit)
local Towers = require(Server.Match.Towers)
local Enemies = require(Server.Match.Enemies)
local Recruit = require(ReplicatedStorage.Shared.Recruit)
local Rarity = require(ReplicatedStorage.Shared.Rarity)

local line = Checks.line
local H = Checks.helpers
local checks = {}

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function call(e: Instance, name: string, ...)
	Guard.refill(e)
	RecruitServer.resetFloor(e)
	return LobbyRemotes.handlers[name](e, ...)
end

-- Everything a recruit call may touch, as a sorted string (key order in a copy can differ).
local function flat(v, prefix: string, out: { string })
	if type(v) == "table" then
		for k, x in v do
			flat(x, prefix .. "/" .. tostring(k), out)
		end
	else
		table.insert(out, prefix .. "=" .. tostring(v))
	end
	return out
end
local function picture(d): string
	local out = flat({ wallet = d.wallet, units = d.units, recruit = d.recruit, first = d.flags.firstCall, calls = d.progress.stats.calls or 0 }, "", {})
	table.sort(out)
	return table.concat(out, ";")
end

local function fresh(p: Player): () -> ()
	local prof = assert(Save.of(p), "no profile")
	local real = prof.data
	local f = Template.new()
	f.meta = real.meta
	prof.data = f
	Save.main:touch(prof)
	table.clear(RecruitServer.forced)
	return function()
		local now = Save.of(p)
		if now then
			now.data = real
			Save.main:touch(now)
		end
		RecruitServer.failValidate, RecruitServer.failGrant = nil, nil
		table.clear(RecruitServer.forced)
		RecruitServer.resetFloor(p)
	end
end

function checks.m5review()
	local out = {}
	local p = me()
	local A = Checks.api
	A.scene("Lobby")
	local done = fresh(p)
	local scroll = Recruit.scrollAt(Services.Clock.now())

	-- R3 rollback (review L1): a validator failure and a throw inside the grant both leave the
	-- profile as it was, reply ERROR, clear the in-flight flag; the next call works.
	A.koban(1000)
	local d = Save.of(p).data
	local before = picture(d)
	RecruitServer.failValidate = true
	local ok1, c1 = call(p, "RecruitCall", scroll, 1)
	local ok5, c5 = call(p, "RecruitCall", scroll, 5)
	RecruitServer.failValidate = nil
	local same1 = picture(Save.of(p).data) == before
	RecruitServer.failGrant = true
	local okG, cG = call(p, "RecruitCall", scroll, 5)
	RecruitServer.failGrant = nil
	local same2 = picture(Save.of(p).data) == before
	local okN, _, _, dN = call(p, "RecruitCall", scroll, 1)
	table.insert(out, line(not ok1 and c1 == "ERROR" and not ok5 and c5 == "ERROR" and same1 and not okG and cG == "ERROR" and same2 and okN and dN and dN.wallet == 900,
		"m5review/R3 rollback", `validator {c1} {c5}, unchanged {same1}; grant throws {cG}, unchanged {same2}; next call {okN}, koban {dN and dN.wallet}`))

	-- R5 closing profile (review L2): with a release queued, RecruitCall and LoadoutSet answer
	-- BAD_STATE and change nothing. (The flag is set by hand; no real release is started.)
	local prof = Save.of(p)
	local b5 = picture(prof.data) .. table.concat(prof.data.loadout.slots, ",")
	prof.releaseQueued = true
	local okR, cR = call(p, "RecruitCall", scroll, 1)
	local okL, cL = call(p, "LoadoutSet", { prof.data.loadout.slots[1], "", "", "", "" })
	prof.releaseQueued = false
	local a5 = picture(prof.data) .. table.concat(prof.data.loadout.slots, ",")
	table.insert(out, line(not okR and cR == "BAD_STATE" and not okL and cL == "BAD_STATE" and a5 == b5, "m5review/R5 releasing profile", `RecruitCall {cR}, LoadoutSet {cL}, unchanged {a5 == b5}`))
	done()

	-- R6 pity property (2,000 players, 200 calls each, singles and fives mixed, seeded): never
	-- 10 calls in a row without Epic or better, never 50 without a Legendary, counters in range.
	local rng = Random.new(5)
	local worstE, worstL, badRange, calls = 0, 0, 0, 0
	for player = 1, 2000 do
		local pity = { oath = 0, legend = 0 }
		local flags = { firstCall = false }
		local sinceE, sinceL, made = 0, 0, 0
		while made < 200 do
			local n = if rng:NextNumber() < 0.5 then 1 else 5
			for _ = 1, n do
				local t = Recruit.tableFor(pity, flags)
				local _, rarity = Recruit.roll(rng, t, scroll)
				Recruit.advance(pity, rarity)
				flags.firstCall = true
				made += 1
				calls += 1
				local rk = Rarity.rank[rarity]
				sinceE = if rk >= Rarity.rank.Epic then 0 else sinceE + 1
				sinceL = if rarity == "Legendary" then 0 else sinceL + 1
				worstE, worstL = math.max(worstE, sinceE), math.max(worstL, sinceL)
				if pity.oath < 0 or pity.oath > Recruit.OATH_SIZE - 1 or pity.legend < 0 or pity.legend > Recruit.LEGEND_SIZE - 1 then
					badRange += 1
				end
			end
		end
		if player % 100 == 0 then
			task.wait()
		end
	end
	table.insert(out, line(worstE <= Recruit.OATH_SIZE - 1 and worstL <= Recruit.LEGEND_SIZE - 1 and badRange == 0, "m5review/R6 pity property",
		`{calls} calls: longest run without Epic+ {worstE}, without Legendary {worstL}, counters out of range {badRange}`))

	-- R10 rally on burn (review L4, now applied): Okibi tier 1 next to a Noroshi burns for 7 a tick
	-- (6 x 1.10, rounded half up); U1 has 6 without one. L5: the Damage attribute counts the burn.
	A.scene("Match")
	A.newMatch()
	local at, towerFor, drop = A._at, A._towerFor, A._drop
	for i = #Towers.list, 1, -1 do
		drop(Towers.list[i])
	end
	local e = A.dummy("gaki", "Earth", 100000, at(0))
	local o = towerFor(A.unitAt("okibi", at(-10)))
	local n = towerFor(A.unitAt("noroshi", at(-10, 8)))
	local ticks = {}
	local old = Enemies.onHit
	Enemies.onHit = function(pos, amount, matchup, element, oniId)
		if oniId == e.id then
			table.insert(ticks, amount)
		end
		old(pos, amount, matchup, element, oniId)
	end
	H.waitFor(function()
		return o.burnDamage ~= nil and o.burnDamage > 0 and #ticks >= 4
	end, H.realTime(4) + 2)
	task.wait(0.1)
	Enemies.onHit = old
	local tick = nil
	for _, a in ticks do
		if a ~= 11 and a ~= 14 then -- Okibi's hit is 10 x 1.10 = 11, Noroshi's own hit 14; the rest are ticks
			tick = tick or a
		end
	end
	local attr = o.model:GetAttribute("Damage")
	table.insert(out, line(o.rally > 1 and tick == 7, "m5review/R10 rally on burn", `Okibi rally {o.rally}, amounts {table.concat(ticks, " ")}, first tick {tick}`))
	table.insert(out, line(attr == o.damage and (o.burnDamage or 0) > 0, "m5review/L5 burn in Damage", `attribute {attr}, record {o.damage}, of it burn {o.burnDamage}`))
	drop(n)
	drop(o)
	Enemies.remove(e)
	return out
end

return { api = {}, checks = checks, order = { "m5review" } }
