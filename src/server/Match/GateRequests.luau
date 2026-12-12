-- GateAction (world-pass 3.5.1): one tap on the gate panel's button. The player who taps pays the
-- whole price. Guard has already checked rate, types, roster and match state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage.Shared.Strings)
local Economy = require(script.Parent.Economy)
local Gates = require(script.Parent.Gates)

local GateRequests = {}

local ACTIONS = { fortify = true, repair = true, rebuild = true }

-- The one action a gate's state allows: broken, rebuild; at the last level, repair; else fortify.
local function fits(g): string
	if g.broken then
		return "rebuild"
	end
	return if g.model:GetAttribute("Repair") then "repair" else "fortify"
end

-- Returns ok, code?, detail?, text? (see Guard).
function GateRequests.act(p: Instance, gateId: string, action: string)
	if not ACTIONS[action] then
		return false, "BAD_KIND", `action {action}`
	end
	local g = Gates.byId[gateId]
	if not g then
		return false, "UNKNOWN_GATE", `gate {gateId}`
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
	if g.broken then
		Gates.rebuildDone(g, p)
	else
		Gates.fortify(g, p)
	end
	return true
end

return GateRequests
