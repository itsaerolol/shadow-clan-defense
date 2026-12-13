-- M6 Forge hooks (m6-spec 13.1 mats, forge, gear) and checks F1 to F13 and D9 (13.2, 13.5).
-- F6 and F7 also run from a real client: DevClient:Invoke("remote", "GearEquip", uid, slot, gear).
-- F14 and F15 are in M6Gear.luau. F16 is captures: `forge demo` sets the screens up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Core = Server.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Services = require(Core.Services)
local Schema = require(Core.Profile.Schema)
local Template = require(Core.Profile.Template)
local Rewards = require(Core.Rewards)
local Collection = require(Core.Collection)
local Lobby = Server:FindFirstChild("Lobby")
local ForgeServer = require(Lobby.Forge)
local LobbyRemotes = require(Lobby.Remotes)
local Party = require(Lobby.Party)
local Forge = require(ReplicatedStorage.Shared.Forge)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Progress = require(ReplicatedStorage.Shared.Progress)

local line = Checks.line
local api, checks = {}, {}
local seq = 0

local function me(name: string?): Player
	return assert(Checks.player(name), "no player")
end

local function profile(name: string?): any
	return assert(Save.of(me(name)), "no profile")
end

-- One remote, through the same Guard wrapper the client reaches.
local function call(e: Instance, name: string, ...)
	Guard.refill(e)
	ForgeServer.resetFloor(e)
	return LobbyRemotes.handlers[name](e, ...)
end

local function synced(prof: any)
	Save.main:touch(prof)
	local ok, bad = Schema.validate(prof.data)
	return ok, bad
end

-- mats <id> <n> [player]: sets a material stack.
function api.mats(id: string, n: any, name: string?)
	assert(Forge.byId[id], `unknown material {id}`)
	local prof = profile(name)
	prof.data.items.stacks[id] = math.clamp(math.floor(tonumber(n) or 0), 0, 9999)
	local ok, bad = synced(prof)
	return { stacks = prof.data.items.stacks, valid = ok, why = bad }
end

-- gear give <gearId> [level] | gear equip <unitId> <slot> <gearUid or ->
function api.gear(op: string, a: any, b: any, c: any)
	local p = me()
	local prof = profile()
	if op == "give" then
		assert(Gear.get(a), `unknown gear {a}`)
		local uid = ForgeServer.give(prof.data, a, math.clamp(math.floor(tonumber(b) or 0), 0, Gear.MAX_LEVEL))
		local ok, bad = synced(prof)
		return { uid = uid, valid = ok, why = bad }
	elseif op == "equip" then
		local uid = Collection.find(prof.data, a)
		assert(uid, `{a} is not owned (use own {a})`)
		local ok, code, _, data = call(p, "GearEquip", uid, b, if c == nil or c == "-" then "" else c)
		return { ok = ok, code = code, data = data }
	end
	return "gear give <gearId> [level] | gear equip <unitId> <slot> <gearUid or ->"
end

-- forge state | forge craft <gearId> | forge temper <gearUid> | forge fail | forge demo
function api.forge(op: string, a: any)
	local p = me()
	if op == "state" then
		local _, _, _, data = call(p, "ForgeGet")
		return data or "no data"
	elseif op == "craft" or op == "temper" then
		local ok, code, text, data = call(p, if op == "craft" then "ForgeCraft" else "ForgeTemper", a)
		return { ok = ok, code = code, text = text, data = data }
	elseif op == "fail" then
		ForgeServer.failValidate = true
		return "the next change fails the validator once"
	elseif op == "demo" then
		-- F16 captures: a short row (no horns for Storm Kunai), one piece at +5, two at +2, one
		-- worn pair, materials of most kinds, enough koban for some rows.
		local prof = profile()
		local d = prof.data
		d.items = { stacks = { iron = 60, cord = 9, reed = 8, coal = 3, horn_wind = 1, horn_fire = 4, horn_earth = 2 }, gear = {}, nextUid = 1 }
		for _, x in d.units.owned do
			x.gear = nil
		end
		d.wallet.koban = math.max(d.wallet.koban or 0, 1500)
		d.flags.forgeSeen, d.flags.forgeNew = nil, true
		local kunai = ForgeServer.give(d, "iron_kunai", 5)
		local blade = ForgeServer.give(d, "cinder_blade", 2)
		local charm = ForgeServer.give(d, "ember_charm", 2)
		ForgeServer.give(d, "paper_charm", 0)
		local kaen = Collection.find(d, "kaen")
		if kaen then
			d.units.owned[kaen].gear = { weapon = blade, charm = charm }
		end
		local soyo = Collection.find(d, "soyo")
		if soyo then
			d.units.owned[soyo].gear = { weapon = kunai }
		end
		local ok, bad = synced(prof)
		return { pieces = ForgeServer.state(d).gear, valid = ok, why = bad }
	end
	return "forge state|craft|temper|fail|demo"
end

---------------------------------------------------------------------------

-- Replaces the player's live data with a fresh template; returns the restore function.
local function freshData(prof: any)
	local saved = Schema.copy(prof.data)
	prof.data = Template.new()
	Save.main:touch(prof)
	return saved
end

local function grantWin(prof: any, mapId: string, diff: string, won: boolean, waves: number, bosses: { string }?)
	seq += 1
	local placed = {}
	for _, uid in prof.data.loadout.slots do
		if uid ~= "" then
			placed[uid] = 100
		end
	end
	local id = `forge-{seq}-{os.clock()}`
	local r, why = Rewards.grant(prof.data, {
		matchId = id, mapId = mapId, difficultyId = diff, wavesCleared = waves, waveMax = waves,
		won = won, friends = 0, placed = placed, playtime = 500, bosses = bosses,
	})
	return r, why, id
end

local function stacks(d: any): string
	local out = {}
	for _, m in Forge.MATERIALS do
		local n = d.items.stacks[m.id]
		if n and n > 0 then
			table.insert(out, `{m.id}={n}`)
		end
	end
	return table.concat(out, " ")
end

function checks.m6forge()
	local out = {}
	local A = Checks.api
	A.scene("Lobby")
	local p = me()
	A.me("PartyLeave")

	-- D9 power
	local high = Progress.power(25, 5, Gear.value("cinder_blade", 5))
	local plain = Progress.power(25, 5)
	table.insert(out, line(math.abs(high - 1.83) < 1e-9 and math.abs(plain - 1.68) < 1e-9, "m6forge/D9 power", `{high} with Cinder Blade +5, {plain} without`))

	local prof = profile()
	local saved = freshData(prof)
	local d = prof.data

	-- F1 first craft
	local r = grantWin(prof, "crow_pine_pass", "normal", true, 12, { "Earth" })
	local iron0, koban0 = d.items.stacks.iron, d.wallet.koban
	local ok1 = call(p, "ForgeCraft", "iron_kunai")
	local g1 = d.items.gear.g1
	table.insert(out, line(iron0 == 30 and koban0 == 1100 and r.mats.iron == 30 and r.mats.cord == 8 and r.mats.horn_earth == 1 and ok1 and d.items.stacks.iron == 22 and d.wallet.koban == 900 and g1 and g1.level == 0 and g1.id == "iron_kunai",
		"m6forge/F1 first craft", `drops iron {iron0} cord {r.mats.cord} horn {r.mats.horn_earth}; koban {koban0} to {d.wallet.koban}; iron {d.items.stacks.iron}; g1 {g1 and g1.id} +{g1 and g1.level}`))

	-- F2 short
	local before = stacks(d)
	local k2 = d.wallet.koban
	local ok2, c2 = call(p, "ForgeCraft", "storm_kunai")
	table.insert(out, line(not ok2 and c2 == "NO_MATS" and stacks(d) == before and d.wallet.koban == k2, "m6forge/F2 short", `{c2}; {stacks(d)}`))

	-- F3 temper to +5 and past it. The plain line also needs cord, reed and coal (A172).
	A.mats("iron", 100)
	A.mats("cord", 4)
	A.mats("reed", 4)
	A.mats("coal", 4)
	d.wallet.koban = 5000
	local levels = {}
	for _ = 1, 5 do
		local ok, code = call(p, "ForgeTemper", "g1")
		table.insert(levels, if ok then tostring(d.items.gear.g1.level) else tostring(code))
	end
	local k3, s3 = d.wallet.koban, stacks(d)
	local ok6, c6 = call(p, "ForgeTemper", "g1")
	table.insert(out, line(table.concat(levels, ",") == "1,2,3,4,5" and d.items.stacks.iron == 28 and k3 == 2700 and d.items.stacks.cord == 0 and d.items.stacks.coal == 0
		and not ok6 and c6 == "MAX_TEMPER" and d.wallet.koban == k3 and stacks(d) == s3, "m6forge/F3 temper",
		`levels {table.concat(levels, ",")}; iron left {d.items.stacks.iron} (28), koban {k3} (2700); sixth {c6}`))

	local kaen = Collection.find(d, "kaen") :: string
	local soyo = Collection.find(d, "soyo") :: string

	-- F4 equip
	local ok4 = call(p, "GearEquip", kaen, "weapon", "g1")
	local state = ForgeServer.state(d)
	table.insert(out, line(ok4 and d.units.owned[kaen].gear.weapon == "g1" and state.gear.g1.wornBy == kaen, "m6forge/F4 equip", `kaen weapon {d.units.owned[kaen].gear.weapon}, wornBy {state.gear.g1.wornBy}`))

	-- F5 swap
	local ok5, _, _, data5 = call(p, "GearEquip", soyo, "weapon", "g1")
	local both = data5 and data5.changed[kaen] and data5.changed[soyo]
	table.insert(out, line(ok5 and both and d.units.owned[kaen].gear == nil and d.units.owned[soyo].gear.weapon == "g1", "m6forge/F5 swap",
		`kaen {d.units.owned[kaen].gear == nil and "empty" or "still worn"}, soyo {d.units.owned[soyo].gear and d.units.owned[soyo].gear.weapon}, reply lists both {both ~= nil}`))

	-- F6 wrong element
	local storm = ForgeServer.give(d, "storm_kunai", 0)
	local forged0 = Guard.counts.WRONG_ELEMENT or 0
	local ok6b, c6b = call(p, "GearEquip", kaen, "weapon", storm)
	table.insert(out, line(not ok6b and c6b == "WRONG_ELEMENT" and Guard.counts.WRONG_ELEMENT == forged0 + 1 and Guard.FORGED.WRONG_ELEMENT and d.units.owned[kaen].gear == nil,
		"m6forge/F6 wrong element", `{c6b}, forged`))

	-- F7 forged set: nothing changes
	local snap = game:GetService("HttpService"):JSONEncode({ d.items, d.units.owned, d.wallet })
	local got = {}
	local function try(want: string, ...)
		local ok, code = call(p, ...)
		table.insert(got, `{code or (if ok then "ok" else "?")}`)
		return not ok and code == want
	end
	local f7 = try("BAD_GEAR", "ForgeCraft", "dragon_sword")
	f7 = try("NOT_OWNED", "ForgeTemper", "g999") and f7
	f7 = try("BAD_SLOT", "GearEquip", kaen, "boots", "g1") and f7
	f7 = try("BAD_ARGS", "ForgeCraft", string.rep("a", 300)) and f7
	f7 = try("BAD_ARGS", "ForgeCraft", 5) and f7
	Guard.refill(p)
	local rate = 0
	for _ = 1, 30 do
		local ok, code = LobbyRemotes.handlers.ForgeGet(p)
		if not ok and code == "RATE" then
			rate += 1
		end
	end
	Guard.refill(p)
	local same = snap == game:GetService("HttpService"):JSONEncode({ d.items, d.units.owned, d.wallet })
	table.insert(out, line(f7 and rate > 0 and same, "m6forge/F7 forged set", `{table.concat(got, ",")}; RATE {rate} of 30; unchanged {same}`))

	-- F8 cap
	while true do
		local n = 0
		for _ in d.items.gear do
			n += 1
		end
		if n >= 40 then
			break
		end
		ForgeServer.give(d, "paper_charm", 0)
	end
	A.mats("iron", 100)
	d.wallet.koban = 5000
	local ok8, c8 = call(p, "ForgeCraft", "iron_kunai")
	table.insert(out, line(not ok8 and c8 == "GEAR_CAP" and d.wallet.koban == 5000 and Schema.validate(d), "m6forge/F8 cap", `{c8} at 40 pieces`))

	-- F9 departing
	d.items.gear = { g1 = d.items.gear.g1 }
	d.units.owned[soyo].gear = { weapon = "g1" }
	A.me("PartyCreate")
	local party = Party.of(p)
	if party then
		party.state = "Departing"
	end
	local ok9, c9 = call(p, "ForgeCraft", "iron_kunai")
	local ok9e, c9e = call(p, "GearEquip", kaen, "weapon", "g1")
	if party then
		party.state = "Forming"
	end
	A.me("PartyLeave")
	table.insert(out, line(party ~= nil and not ok9 and c9 == "BAD_STATE" and not ok9e and c9e == "BAD_STATE" and d.wallet.koban == 5000, "m6forge/F9 departing", `craft {c9}, equip {c9e}`))

	-- F13 validator rollback
	local s13, k13 = stacks(d), d.wallet.koban
	ForgeServer.failValidate = true
	local ok13, c13 = call(p, "ForgeCraft", "iron_kunai")
	d = prof.data
	table.insert(out, line(not ok13 and c13 == "ERROR" and stacks(d) == s13 and d.wallet.koban == k13, "m6forge/F13 rollback", `{c13}; {stacks(d)}, koban {d.wallet.koban}`))

	-- F12 double grant (same match id)
	local r12, _, id12 = grantWin(prof, "crow_pine_pass", "hard", true, 12, { "Earth" })
	local after = stacks(d)
	local again, why = Rewards.grant(d, { matchId = id12, mapId = "crow_pine_pass", difficultyId = "hard", wavesCleared = 12, won = true, friends = 0, placed = {}, bosses = { "Earth" } })
	table.insert(out, line(r12 ~= nil and again == nil and why == "duplicate" and stacks(d) == after, "m6forge/F12 double grant", `second grant {why}; {after}`))

	-- F10 save: craft, temper, equip, save, rejoin
	d.items = { stacks = { iron = 60, cord = 8 }, gear = {}, nextUid = 1 }
	for _, x in d.units.owned do
		x.gear = nil
	end
	d.wallet.koban = 3000
	local okC = call(p, "ForgeCraft", "paper_charm")
	local okT = call(p, "ForgeTemper", "g1")
	local okE = call(p, "GearEquip", kaen, "charm", "g1")
	d = prof.data
	local H = game:GetService("HttpService")
	local function shape(x: any): string
		local o = x.units.owned[kaen]
		return `{x.items.nextUid} {x.items.stacks.iron} {x.items.stacks.cord} {x.items.gear.g1 and x.items.gear.g1.id} {x.items.gear.g1 and x.items.gear.g1.level} {o.gear and o.gear.charm} {x.wallet.koban}`
	end
	local want = shape(d)
	Save.main:saveNow(prof, "checkpoint")
	local rj = A.rejoin(p.Name)
	prof = profile()
	local env = Services.Store:dump(Save.key(p.UserId))
	local json = env ~= nil and pcall(H.JSONEncode, H, env)
	table.insert(out, line(okC and okT and okE and rj.reload == "ok" and shape(prof.data) == want and json, "m6forge/F10 save", `before {want} | after {shape(prof.data)}; envelope JSON {json}`))

	-- F11 seeded profile with a worn uid that does not exist
	local seeded = Template.new()
	seeded.items = { stacks = { iron = 60, horn_wind = 3, reed = 8 }, gear = { g1 = { id = "storm_kunai", level = 2, got = 0 } }, nextUid = 2 }
	seeded.units.owned.u2.gear = { weapon = "g1", charm = "g7" }
	Save.main:leave(p)
	Services.Store:seed(Save.key(p.UserId), { v = Template.VERSION, data = seeded, n = 9, t = Services.Clock.now() })
	Save.main:join(p)
	prof = profile()
	local w = prof.data.units.owned.u2.gear
	table.insert(out, line(w ~= nil and w.weapon == "g1" and w.charm == nil and prof.data.items.gear.g1.id == "storm_kunai" and prof.data.items.stacks.iron == 60,
		"m6forge/F11 seeded", `weapon {w and w.weapon}, bad charm removed {w ~= nil and w.charm == nil}`))

	prof.data = saved
	Save.main:touch(prof)
	Save.main:saveNow(prof, "checkpoint")
	A.scene("Match") -- the checks after this one expect a match
	return out
end

return { api = api, checks = checks, order = { "m6forge" } }
