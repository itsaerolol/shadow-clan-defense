-- The match's gate requests: GateAction (world-pass 3.5.1, one tap on the gate panel's button, plus
-- recall) and PlaceGate (gate-system-spec 7.1). The player who taps pays the whole price. Guard has
-- already checked rate, types, roster and match state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local GateRules = require(ReplicatedStorage.Shared.GateRules)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Economy = require(script.Parent.Economy)
local Gates = require(script.Parent.Gates)
local Map = require(script.Parent.Map)
local Roster = require(script.Parent.Roster)

local G = Config.GATES

local GateRequests = {}

local ACTIONS = { fortify = true, repair = true, rebuild = true, recall = true }

-- The one action a gate's state allows: broken, rebuild; at the last level, repair; else fortify.
local function fits(g): string
	if g.broken then
		return "rebuild"
	end
	return if g.model:GetAttribute("Repair") then "repair" else "fortify"
end

local function err(code: string): string
	return Strings["gate.err." .. code]
end

-- Returns ok, code?, detail?, text? (see Guard).
function GateRequests.act(p: Instance, gateId: string, action: string)
	if not ACTIONS[action] or (action == "recall" and not Gates.placed) then
		return false, "BAD_KIND", `action {action}`
	end
	local g = Gates.byId[gateId]
	if not g then
		if Gates.issued(gateId) then
			return false, "GATE_GONE", `gate {gateId}`, err("GATE_GONE")
		end
		return false, "UNKNOWN_GATE", `gate {gateId}`
	end
	local uid = Roster.userId(p)
	if action == "recall" then
		if g.owner ~= uid then
			return false, "NOT_OWNER", `gate {gateId} owner {g.owner}`, err("NOT_OWNER")
		end
		for who, n in Gates.recall(g, p) do
			Economy.refundId(who, n)
		end
		return true
	end
	if g.raiseUntil then
		return false, "RAISING", `{gateId} {action}`, err("RAISING")
	end
	if action ~= fits(g) then
		return false, "GATE_CHANGED", `{gateId} {action}, the gate wants {fits(g)}`, Strings["code.GATE_CHANGED"]
	end
	if action == "repair" and g.hp >= g.max then
		return false, "MAX_LEVEL", `{gateId} full at level {g.level}`
	end
	local cost = if g.broken then g.rebuild.cost else g.fortify.cost
	if not Economy.spend(p, cost) then
		return false, "NO_COINS", `need {cost} have {Economy.coins(p)}`
	end
	p:SetAttribute("GatePaid", (p:GetAttribute("GatePaid") or 0) + cost)
	if g.payments then
		g.payments[uid] = (g.payments[uid] or 0) + cost
		if action == "fortify" then
			g.fortifyPaid += cost
		end
	end
	if g.broken then
		Gates.stat(p, "gatesRebuilt")
		Gates.rebuildDone(g, p)
	else
		Gates.fortify(g, p)
	end
	return true
end

-- PlaceGate(slot, pos). The client sends only a ground point: the server snaps it itself.
-- Returns ok, code?, detail?, text?, gateId.
function GateRequests.place(p: Instance, slot: number, pos: Vector3)
	if not Gates.placed then
		return false, "BAD_STATE", "preset gates"
	end
	if slot % 1 ~= 0 or slot < 1 or slot > G.rackSlots then
		return false, "BAD_SLOT", `slot {slot}`
	end
	local own = Gates.rackOf(p)[slot] -- the server's copy of the player's rack
	local row = own and GateRoster.get(own.gateId)
	if not row then
		return false, "EMPTY_SLOT", `slot {slot}`, err("EMPTY_SLOT")
	end
	local b = (Map.data and Map.data.bounds) or Config.PLACE.bounds
	local m = G.snapReach
	if pos.X < b.minX - m or pos.X > b.maxX + m or pos.Z < b.minZ - m or pos.Z > b.maxZ + m then
		return false, "OUT_OF_BOUNDS", `at {math.floor(pos.X)},{math.floor(pos.Z)}`
	end
	local code, spot = GateRules.spot(Gates.lanes, pos, Gates.list)
	if code then
		return false, code, `at {math.floor(pos.X)},{math.floor(pos.Z)}`, err(code)
	end
	local uid = Roster.userId(p)
	if Gates.owned(uid) >= Gates.postsFor(p) or #Gates.list >= G.fieldCap then
		return false, "NO_POSTS", `{Gates.owned(uid)} of {Gates.postsFor(p)}, field {#Gates.list}`, err("NO_POSTS")
	end
	local cost = if Gates.freeFor(p) then 0 else row.cost
	if cost > 0 and not Economy.spend(p, cost) then
		return false, "NO_COINS", `need {cost} have {Economy.coins(p)}`
	end
	p:SetAttribute("GatePaid", (p:GetAttribute("GatePaid") or 0) + cost)
	local g = Gates.place(p, spot, row, cost, workspace:GetAttribute("MatchState") == "Wave", own)
	Gates.stat(p, "gatesPlaced")
	return true, nil, nil, nil, g.id
end

return GateRequests
