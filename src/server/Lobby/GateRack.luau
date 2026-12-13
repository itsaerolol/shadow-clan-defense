-- GateRackSet, GateReinforce and GatePostBuy (gate-system-spec 7.2). The client sends slots and
-- ids only; prices, levels and ownership come from the server's profile. One profile write each.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = script.Parent.Parent.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Schema = require(Core.Profile.Schema)
local GateProgress = require(ReplicatedStorage.Shared.GateProgress)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local GateSquad = require(ReplicatedStorage.Shared.GateSquad)
local Party = require(script.Parent.Party)

local GateRack = {}

local LOCKED = { Departing = true, Traveling = true }

local function writable(e: Instance): (any, string?, string?)
	local scene = e:GetAttribute("Scene")
	if scene ~= nil and scene ~= "Lobby" then
		return nil, "BAD_STATE", `scene {scene}`
	end
	local prof = Save.of(e)
	if not prof then
		return nil, "NO_PROFILE"
	end
	if prof.releaseQueued or prof.lost or Save.main.closing then
		return nil, "BAD_STATE", "profile releasing"
	end
	return prof
end

-- Applies `change(d)` and puts it all back if it throws or the validator refuses.
local function commit(e: Instance, prof: any, change: (any) -> ()): (boolean, string?)
	local d = prof.data
	local snap = { wallet = Schema.copy(d.wallet), items = Schema.copy(d.items), gates = Schema.copy(d.gates) }
	local okRun, err = pcall(change, d)
	local ok, bad = false, tostring(err)
	if okRun then
		ok, bad = Schema.validate(d)
	end
	if not ok then
		d.wallet, d.items, d.gates = snap.wallet, snap.items, snap.gates
		warn(`[gates] user {Guard.roster.userId(e)} write rolled back: {bad}`)
		return false, bad
	end
	Save.main:touch(prof)
	return true
end

function GateRack.set(e: Instance, slots: any)
	if not GateSquad.shape(slots) then
		return false, "BAD_ARGS", "rack shape"
	end
	local party = Party.of(e)
	if party and LOCKED[party.state] then
		return false, "BAD_STATE", `party {party.state}`
	end
	local prof, code, detail = writable(e)
	if not prof then
		return false, code, detail
	end
	local ok, why = GateSquad.validate(slots, prof.data.gates.owned)
	if not ok then
		local text = if why == "EMPTY_RACK" then "Your rack needs at least one gate."
			elseif why == "DUPLICATE" then "A gate can only be in the rack once"
			else "You do not have that gate"
		return false, why, table.concat(slots, ","), text
	end
	local wrote, bad = commit(e, prof, function(d)
		d.gates.rack = table.clone(slots)
	end)
	if not wrote then
		return false, "ERROR", bad
	end
	if party then
		Party.send(party) -- the Mission screen's rack rows
	end
	return true, nil, nil, nil, { rack = table.clone(prof.data.gates.rack) }
end

function GateRack.reinforce(e: Instance, uid: string)
	local prof, code, detail = writable(e)
	if not prof then
		return false, code, detail
	end
	local d = prof.data
	local x = d.gates.owned[uid]
	if not x or not GateRoster.get(x.id) then
		return false, "NOT_OWNED", string.sub(uid, 1, 16), "You do not have that gate"
	end
	local cost = GateProgress.gradeCost(x.grade)
	if not cost then
		return false, "MAXED", `grade {x.grade}`
	end
	local koban, iron = d.wallet.koban or 0, d.items.stacks.iron or 0
	if koban < cost.koban then
		return false, "NO_KOBAN", `{koban} of {cost.koban}`, `Need {cost.koban - koban} more koban`
	end
	if iron < cost.iron then
		return false, "NO_MATS", `iron {iron} of {cost.iron}`, `Need {cost.iron - iron} more Iron Sand`
	end
	local ok, bad = commit(e, prof, function(data)
		data.wallet.koban -= cost.koban
		data.items.stacks.iron = iron - cost.iron
		data.gates.owned[uid].grade += 1
	end)
	if not ok then
		return false, "ERROR", bad
	end
	return true, nil, nil, nil, { uid = uid, grade = prof.data.gates.owned[uid].grade, wallet = prof.data.wallet.koban, iron = prof.data.items.stacks.iron }
end

function GateRack.postBuy(e: Instance)
	local prof, code, detail = writable(e)
	if not prof then
		return false, code, detail
	end
	local d = prof.data
	local offer = GateProgress.postOffer(d.gates.posts, d.clan.level)
	if not offer then
		return false, "MAXED", `posts {d.gates.posts}`
	end
	if offer.locked then
		return false, "LOW_LEVEL", `level {d.clan.level} of {offer.level}`, `Clan Level {offer.level} needed`
	end
	local koban = d.wallet.koban or 0
	if koban < offer.price then
		return false, "NO_KOBAN", `{koban} of {offer.price}`, `Need {offer.price - koban} more koban`
	end
	local ok, bad = commit(e, prof, function(data)
		data.wallet.koban -= offer.price
		data.gates.posts = offer.posts
	end)
	if not ok then
		return false, "ERROR", bad
	end
	return true, nil, nil, nil, { posts = prof.data.gates.posts, wallet = prof.data.wallet.koban }
end

GateRack.setHandler = Guard.wrap("GateRackSet", { args = { "table" }, member = false, profile = true }, GateRack.set)
GateRack.reinforceHandler = Guard.wrap("GateReinforce", { args = { "string" }, member = false, profile = true }, GateRack.reinforce)
GateRack.postHandler = Guard.wrap("GatePostBuy", { args = {}, member = false, profile = true }, GateRack.postBuy)

return GateRack
