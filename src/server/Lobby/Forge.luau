-- ForgeGet, ForgeCraft, ForgeTemper and GearEquip (m6-spec 9, 10.1). The client sends ids only:
-- never a price, an amount or a stat. A call is applied in one frame with no yield: fully or not
-- at all. Lobby only (on a Match build these remotes do not exist).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = script.Parent.Parent.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Quests = require(Core.Quests)
local Services = require(Core.Services)
local Schema = require(Core.Profile.Schema)
local Config = require(ReplicatedStorage.Shared.Config)
local Forge = require(ReplicatedStorage.Shared.Forge)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Units = require(ReplicatedStorage.Shared.Units)
local Party = require(script.Parent.Party)

local CAP = Config.FORGE.gearCap

local ForgeServer = {}
-- Studio checks (F13): the next validator run fails, so the rollback can be seen.
ForgeServer.failValidate = false

local inFlight: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local lastCall: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local LOCKED = { Departing = true, Traveling = true }

local function count(t: { [any]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- [gearUid] = unit uid that wears it.
function ForgeServer.wearers(d: any): { [string]: string }
	local out = {}
	for uid, x in d.units.owned do
		for _, gu in x.gear or {} do
			out[gu] = uid
		end
	end
	return out
end

-- The ForgeGet data for a profile. Recipes are shared data and are not sent.
function ForgeServer.state(d: any): any
	local worn = ForgeServer.wearers(d)
	local gear = {}
	for gu, g in d.items.gear do
		gear[gu] = { id = g.id, level = g.level, wornBy = worn[gu] }
	end
	return { stacks = table.clone(d.items.stacks), gear = gear, cap = CAP }
end

-- Adds a piece at `level`. No cost (craft pays first; `gear give` in Studio).
function ForgeServer.give(d: any, gearId: string, level: number?): string
	while d.items.gear["g" .. d.items.nextUid] do -- a seeded or repaired save: never overwrite
		d.items.nextUid += 1
	end
	local uid = "g" .. d.items.nextUid
	d.items.nextUid += 1
	d.items.gear[uid] = { id = gearId, level = level or 0, got = math.floor(Services.Clock.now()) }
	return uid
end

local function sceneOk(e: Instance): boolean
	local s = e:GetAttribute("Scene")
	return s == nil or s == "Lobby"
end

-- The checks every change shares. Returns the profile, or nil, code, detail.
local function profileFor(e: Instance): (any, string?, string?)
	if not sceneOk(e) then
		return nil, "BAD_STATE", `scene {e:GetAttribute("Scene")}`
	end
	local party = Party.of(e)
	if party and LOCKED[party.state] then
		return nil, "BAD_STATE", `party {party.state}`
	end
	local prof = Save.of(e)
	if not prof then
		return nil, "NO_PROFILE", nil
	end
	-- A profile on its way out would not save the change.
	if prof.releaseQueued or prof.lost or Save.main.closing then
		return nil, "BAD_STATE", "profile releasing"
	end
	return prof, nil, nil
end

local function busy(e: Instance): boolean
	return inFlight[e] == true or (lastCall[e] ~= nil and os.clock() - lastCall[e] < Config.FORGE.minInterval)
end

local function pay(d: any, cost: Forge.Cost)
	for _, m in cost.mats do
		d.items.stacks[m.id] = (d.items.stacks[m.id] or 0) - m.n
	end
	d.wallet.koban = (d.wallet.koban or 0) - cost.koban
end

local function shortCode(short: { any }): (string, string)
	for _, r in short do
		if r.id ~= "koban" then
			return "NO_MATS", `{r.id} {r.have} of {r.need}`
		end
	end
	return "NO_KOBAN", `{short[1].have} of {short[1].need}`
end

-- 10.1 steps 1 to 7. `change` edits `d` in place and returns the reply data.
local function commit(e: Instance, prof: any, change: (any) -> any)
	local d = prof.data
	inFlight[e] = true
	local snap = {
		items = Schema.copy(d.items),
		wallet = Schema.copy(d.wallet),
		units = Schema.copy(d.units),
		stats = Schema.copy(d.progress.stats),
	}
	local okRun, data = pcall(change, d)
	local ok, bad = false, nil
	if okRun then
		ok, bad = Schema.validate(d)
		if ForgeServer.failValidate then
			ForgeServer.failValidate = false
			ok, bad = false, "forced by a check"
		end
	else
		bad = tostring(data)
	end
	if not ok then
		d.items, d.wallet, d.units, d.progress.stats = snap.items, snap.wallet, snap.units, snap.stats
		inFlight[e] = nil
		warn(`[forge] user {Guard.roster.userId(e)} change rolled back, nothing was charged: {bad}`)
		return false, "ERROR", tostring(bad)
	end
	Save.main:touch(prof) -- ProfileSync carries `items` in the view
	Save.main:enqueue(prof, "checkpoint")
	inFlight[e] = nil
	return true, nil, nil, nil, data
end

-- Passes a commit's reply through, counting a done craft or temper for Orders (m7-spec 7.6).
local function counted(e: Instance, event: string, ...)
	if ... == true then
		Quests.bump(e, event, 1)
	end
	return ...
end

function ForgeServer.get(e: Instance)
	if not sceneOk(e) then
		return false, "BAD_STATE", "scene"
	end
	local prof = Save.of(e)
	if not prof then
		return false, "NO_PROFILE"
	end
	-- Opening the Forge clears the belt badge (9.5 flags.forgeSeen, A171).
	local f = prof.data.flags
	if not f.forgeSeen or f.forgeNew then
		f.forgeSeen, f.forgeNew = true, nil
		Save.main:touch(prof)
	end
	return true, nil, nil, nil, ForgeServer.state(prof.data)
end

function ForgeServer.craft(e: Instance, gearId: string)
	if not Gear.get(gearId) then
		return false, "BAD_GEAR", `gear {string.sub(gearId, 1, 24)}`
	end
	if busy(e) then
		return false, "BUSY"
	end
	local prof, code, detail = profileFor(e)
	if not prof then
		return false, code, detail
	end
	local d = prof.data
	if count(d.items.gear) >= CAP then
		return false, "GEAR_CAP", `{CAP} pieces`
	end
	local cost = Forge.cost(gearId, 0) :: Forge.Cost
	local can, short = Forge.can(d.items.stacks, d.wallet.koban or 0, cost)
	if not can then
		return false, shortCode(short)
	end
	lastCall[e] = os.clock() -- the floor is for craft and temper only (10.1)
	return counted(e, "craft", commit(e, prof, function(data)
		pay(data, cost)
		local uid = ForgeServer.give(data, gearId, 0)
		data.progress.stats.crafts = (data.progress.stats.crafts or 0) + 1
		return { gearUid = uid, gear = { id = gearId, level = 0 }, stacks = table.clone(data.items.stacks), wallet = table.clone(data.wallet) }
	end))
end

function ForgeServer.temper(e: Instance, gearUid: string)
	local prof0 = Save.of(e)
	if prof0 and not prof0.data.items.gear[gearUid] then
		return false, "NOT_OWNED", `piece {string.sub(gearUid, 1, 16)}`
	end
	if busy(e) then
		return false, "BUSY"
	end
	local prof, code, detail = profileFor(e)
	if not prof then
		return false, code, detail
	end
	local d = prof.data
	local piece = d.items.gear[gearUid]
	if piece.level >= Gear.MAX_LEVEL then
		return false, "MAX_TEMPER", gearUid
	end
	local cost = Forge.cost(piece.id, piece.level + 1)
	if not cost then
		return false, "BAD_GEAR", `piece {gearUid} id {piece.id}`
	end
	local can, short = Forge.can(d.items.stacks, d.wallet.koban or 0, cost)
	if not can then
		return false, shortCode(short)
	end
	lastCall[e] = os.clock()
	return counted(e, "temper", commit(e, prof, function(data)
		pay(data, cost)
		local g = data.items.gear[gearUid]
		g.level += 1
		data.progress.stats.tempers = (data.progress.stats.tempers or 0) + 1
		return { gearUid = gearUid, level = g.level, stacks = table.clone(data.items.stacks), wallet = table.clone(data.wallet) }
	end))
end

-- gearUid "" takes the slot's piece off. Wearing a piece someone else wears moves it: if this
-- ninja already has one in that slot, the two swap in the same request (9.6).
function ForgeServer.equip(e: Instance, unitUid: string, slot: string, gearUid: string)
	local prof, code, detail = profileFor(e)
	if not prof then
		return false, code, detail
	end
	local d = prof.data
	local unit = d.units.owned[unitUid]
	if not unit then
		return false, "NOT_OWNED", `ninja {string.sub(unitUid, 1, 16)}`
	end
	if slot ~= "weapon" and slot ~= "charm" then
		return false, "BAD_SLOT", `slot {string.sub(slot, 1, 16)}`
	end
	if gearUid ~= "" then
		local piece = d.items.gear[gearUid]
		if not piece then
			return false, "NOT_OWNED", `piece {string.sub(gearUid, 1, 16)}`
		end
		local def = Gear.get(piece.id)
		if not def or def.slot ~= slot then
			return false, "BAD_SLOT", `{piece.id} in {slot}`
		end
		if not Gear.fits(piece.id, (Units.get(unit.id) :: any).element) then
			return false, "WRONG_ELEMENT", `{piece.id} on {unit.id}`
		end
	end
	return commit(e, prof, function(data)
		local x = data.units.owned[unitUid]
		x.gear = x.gear or {}
		local mine = x.gear[slot]
		local changed = {}
		local function note(uid: string)
			changed[uid] = data.units.owned[uid].gear and table.clone(data.units.owned[uid].gear) or {}
		end
		local other = gearUid ~= "" and ForgeServer.wearers(data)[gearUid]
		if other and other ~= unitUid then
			local o = data.units.owned[other]
			-- The other ninja gets the piece this one wore, when it fits them; else their slot empties.
			local back = mine and data.items.gear[mine]
			o.gear[slot] = if back and Gear.fits(back.id, (Units.get(o.id) :: any).element) then mine else nil
			if next(o.gear) == nil then
				o.gear = nil
			end
			note(other)
		end
		x.gear[slot] = if gearUid ~= "" then gearUid else nil
		if next(x.gear) == nil then
			x.gear = nil
		end
		note(unitUid)
		return { changed = changed }
	end)
end

ForgeServer.getHandler = Guard.wrap("ForgeGet", { args = {}, member = false, profile = true }, ForgeServer.get)
ForgeServer.craftHandler = Guard.wrap("ForgeCraft", { args = { "string" }, member = false, profile = true }, ForgeServer.craft)
ForgeServer.temperHandler = Guard.wrap("ForgeTemper", { args = { "string16" }, member = false, profile = true }, ForgeServer.temper)
ForgeServer.equipHandler = Guard.wrap("GearEquip", { args = { "string16", "string16", "string16" }, member = false, profile = true }, ForgeServer.equip)

-- Studio: clears the per-player floor so checks can call back to back.
function ForgeServer.resetFloor(e: Instance)
	lastCall[e] = nil
	inFlight[e] = nil
end

return ForgeServer
