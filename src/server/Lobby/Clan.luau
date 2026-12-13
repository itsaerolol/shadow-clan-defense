-- ClanGet, ClanNameSet, TrainBuy, ArtBuy and OathRenew (m7-spec 4, 6, 13.1). The client sends ids
-- only: never a price, a rank or an amount. A change is made in one frame with no yield: fully or
-- not at all (13.3). Lobby only (on a Match build these remotes do not exist).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = script.Parent.Parent.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Services = require(Core.Services)
local Schema = require(Core.Profile.Schema)
local Clan = require(ReplicatedStorage.Shared.Clan)
local ClanNames = require(ReplicatedStorage.Shared.ClanNames)
local Oath = require(ReplicatedStorage.Shared.Oath)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Training = require(ReplicatedStorage.Shared.Training)
local Party = require(script.Parent.Party)

local NEXT_ROWS = 3 -- HALL's NEXT UNLOCKS

local ClanServer = {}
-- Studio checks: the next validator run fails, so the rollback can be seen.
ClanServer.failValidate = false

local inFlight: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local LOCKED = { Departing = true, Traveling = true }

local function sceneOk(e: Instance): boolean
	local s = e:GetAttribute("Scene")
	return s == nil or s == "Lobby"
end

-- The checks every request shares. Returns the profile, or nil, code, detail.
local function profileFor(e: Instance): (any, string?, string?)
	if not sceneOk(e) then
		return nil, "BAD_STATE", `scene {e:GetAttribute("Scene")}`
	end
	local prof = Save.of(e)
	if not prof then
		return nil, "NO_PROFILE", nil
	end
	if prof.releaseQueued or prof.lost or Save.main.closing then
		return nil, "BAD_STATE", "profile releasing" -- would not be saved
	end
	return prof, nil, nil
end

-- The ClanGet data for a profile (also what the panels redraw from).
function ClanServer.state(d: any): any
	local c, up = d.clan, d.upgrades
	local thrift = Oath.thrift(up)
	local tracks = {}
	for _, t in Training.TRACKS do
		local rank = up[t.id] or 0
		table.insert(tracks, {
			id = t.id, name = t.name, group = t.group, text = t.text, unlock = t.unlock,
			open = c.unlocks[t.unlock] == true, rank = rank, cost = Training.cost(t.id, rank, thrift),
		})
	end
	local arts = {}
	for _, a in Oath.ARTS do
		local rank = up[a.id] or 0
		table.insert(arts, { id = a.id, name = a.name, text = a.text, rank = rank, max = a.max, cost = Oath.artCost(a.id, rank) })
	end
	local nextRows = {}
	for _, u in Clan.next(c.level, NEXT_ROWS, c.unlocks) do
		table.insert(nextRows, { id = u.id, level = u.level, text = u.text, look = u.look })
	end
	return {
		level = c.level, xp = c.xp, need = Progress.clanNeed(c.level), totalXp = c.totalXp,
		prestige = c.prestige, marks = c.marks, koban = d.wallet.koban or 0,
		name = c.name, label = ClanNames.label(c.name), -- label: nil until a name is picked
		unlocks = table.clone(c.unlocks), next = nextRows,
		training = tracks, ceiling = table.clone(Training.CEILING), arts = arts,
		oath = {
			open = c.unlocks.oath == true,
			ready = c.unlocks.oath == true and c.level >= Oath.MIN_LEVEL,
			minLevel = Oath.MIN_LEVEL,
			marks = Oath.marks(c.level), -- paid if renewed now
			bonus = Oath.kobanBonus(c.prestige),
			bonusAfter = Oath.kobanBonus(c.prestige + 1),
			after = Oath.reset(up), -- the ranks left after a renewal (the confirm dialog)
		},
	}
end

-- 13.3: snapshot, change, validate, restore on failure. `change` returns the reply data.
local function commit(e: Instance, prof: any, change: (any) -> any)
	local d = prof.data
	inFlight[e] = true
	local snap = {
		clan = Schema.copy(d.clan),
		upgrades = Schema.copy(d.upgrades),
		wallet = Schema.copy(d.wallet),
		stats = Schema.copy(d.progress.stats),
		oath = d.ledger.oath,
	}
	local okRun, data = pcall(change, d)
	local ok, bad = false, nil
	if okRun then
		ok, bad = Schema.validate(d)
		if ClanServer.failValidate then
			ClanServer.failValidate = false
			ok, bad = false, "forced by a check"
		end
	else
		bad = tostring(data)
	end
	if not ok then
		d.clan, d.upgrades, d.wallet, d.progress.stats, d.ledger.oath = snap.clan, snap.upgrades, snap.wallet, snap.stats, snap.oath
		inFlight[e] = nil
		warn(`[clan] user {Guard.roster.userId(e)} change rolled back, nothing was charged: {bad}`)
		return false, "ERROR", tostring(bad)
	end
	Save.main:touch(prof) -- ProfileSync carries clan and upgrades in the view
	Save.main:enqueue(prof, "checkpoint")
	inFlight[e] = nil
	local party = Party.of(e)
	if party then
		Party.send(party) -- the Mission screen's War Banner row
	end
	return true, nil, nil, nil, data
end

function ClanServer.get(e: Instance)
	local prof, code, detail = profileFor(e)
	if not prof then
		return false, code, detail
	end
	return true, nil, nil, nil, ClanServer.state(prof.data)
end

function ClanServer.name(e: Instance, a: string, b: string)
	local prof, code, detail = profileFor(e)
	if not prof then
		return false, code, detail
	end
	if not prof.data.clan.unlocks.clan_name then
		return false, "LOCKED", "clan_name"
	end
	if not ClanNames.valid(a, b) then
		return false, "BAD_NAME", `{string.sub(a, 1, 16)}|{string.sub(b, 1, 16)}`
	end
	return commit(e, prof, function(d)
		d.clan.name = ClanNames.join(a, b)
		return { name = d.clan.name, label = ClanNames.label(d.clan.name) }
	end)
end

function ClanServer.train(e: Instance, trackId: string)
	local track = Training.byId[trackId]
	if not track then
		return false, "BAD_TRACK", `track {string.sub(trackId, 1, 24)}`
	end
	local prof, code, detail = profileFor(e)
	if not prof then
		return false, code, detail
	end
	local d = prof.data
	if not d.clan.unlocks[track.unlock] then
		return false, "LOCKED", trackId
	end
	local party = Party.of(e)
	if party and LOCKED[party.state] then
		return false, "BAD_STATE", `party {party.state}`
	end
	if inFlight[e] then
		return false, "BUSY"
	end
	local rank = d.upgrades[trackId] or 0
	local cost = Training.cost(trackId, rank, Oath.thrift(d.upgrades))
	if (d.wallet.koban or 0) < cost then
		return false, "NO_KOBAN", `{d.wallet.koban or 0} of {cost}`
	end
	return commit(e, prof, function(data)
		data.wallet.koban -= cost
		data.upgrades[trackId] = rank + 1
		data.progress.stats.trainRanks = (data.progress.stats.trainRanks or 0) + 1
		return { id = trackId, rank = rank + 1, paid = cost, cost = Training.cost(trackId, rank + 1, Oath.thrift(data.upgrades)), koban = data.wallet.koban }
	end)
end

function ClanServer.art(e: Instance, artId: string)
	local art = Oath.byId[artId]
	if not art then
		return false, "BAD_ART", `art {string.sub(artId, 1, 24)}`
	end
	local prof, code, detail = profileFor(e)
	if not prof then
		return false, code, detail
	end
	local d = prof.data
	if d.clan.prestige < 1 then
		return false, "LOCKED", artId
	end
	local rank = d.upgrades[artId] or 0
	local cost = Oath.artCost(artId, rank)
	if not cost then
		return false, "MAXED", artId
	end
	if inFlight[e] then
		return false, "BUSY"
	end
	if d.clan.marks < cost then
		return false, "NO_MARKS", `{d.clan.marks} of {cost}`
	end
	return commit(e, prof, function(data)
		data.clan.marks -= cost
		data.upgrades[artId] = rank + 1
		return { id = artId, rank = rank + 1, cost = Oath.artCost(artId, rank + 1), marks = data.clan.marks }
	end)
end

-- The one request that removes progress (6.1, 13.3). expectLevel: what the confirm dialog showed.
function ClanServer.oath(e: Instance, expectLevel: number)
	local prof, code, detail = profileFor(e)
	if not prof then
		return false, code, detail
	end
	local d = prof.data
	local level = d.clan.level
	if not d.clan.unlocks.oath then
		return false, "LOCKED", "oath"
	end
	if level < Oath.MIN_LEVEL then
		return false, "LOW_LEVEL", `level {level}`
	end
	local party = Party.of(e)
	if party then
		return false, "BAD_STATE", `party {party.state}`
	end
	if expectLevel ~= level then
		return false, "STALE", `level {level}, the client saw {expectLevel}`
	end
	if inFlight[e] then
		return false, "BUSY"
	end
	return commit(e, prof, function(data)
		local marks = Oath.marks(level)
		local ranks = {}
		for id, rank in data.upgrades do
			if Training.byId[id] then
				ranks[id] = rank
			end
		end
		data.ledger.oath = { t = math.floor(Services.Clock.now()), level = level, marks = marks, ranks = ranks }
		data.upgrades = Oath.reset(data.upgrades)
		data.clan.level, data.clan.xp = 1, 0 -- totalXp, unlocks and everything else stay
		data.clan.marks += marks
		data.clan.prestige += 1
		return { marks = data.clan.marks, gained = marks, prestige = data.clan.prestige, level = 1, upgrades = table.clone(data.upgrades) }
	end)
end

local function wrap(name: string, args: { string }, fn)
	return Guard.wrap(name, { args = args, member = false, profile = true }, fn)
end

ClanServer.getHandler = wrap("ClanGet", {}, ClanServer.get)
ClanServer.nameHandler = wrap("ClanNameSet", { "string16", "string16" }, ClanServer.name)
ClanServer.trainHandler = wrap("TrainBuy", { "string16" }, ClanServer.train)
ClanServer.artHandler = wrap("ArtBuy", { "string16" }, ClanServer.art)
ClanServer.oathHandler = wrap("OathRenew", { "number" }, ClanServer.oath)

return ClanServer
