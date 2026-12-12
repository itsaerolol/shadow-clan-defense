-- The gate panel's one request (v1 grill Q3). Fortify a standing gate (which also heals it, so the
-- panel calls it Repair when the gate is hurt) or rebuild a broken one. The whole price is paid at
-- once by the player who asks. Guard has already checked rate, types, roster and match state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage.Shared.Strings)
local Economy = require(script.Parent.Economy)
local Gates = require(script.Parent.Gates)

local GateRequests = {}

-- price: what the player's panel showed. A gate that changed since (a teammate bought first, a
-- double tap, the gate broke) is refused, so nobody pays for something they did not read.
-- Returns ok, code?, detail?, text? (see Guard).
function GateRequests.act(p: Instance, gateId: string, kind: string, price: number)
	if kind ~= "Fortify" and kind ~= "Rebuild" then
		return false, "BAD_KIND", `kind {kind}`
	end
	local g = Gates.byId[gateId]
	if not g then
		return false, "UNKNOWN_GATE", `gate {gateId}`
	end
	local broken = g.broken
	local cost = if broken then g.rebuild.cost else g.fortify.cost
	if kind ~= (if broken then "Rebuild" else "Fortify") or price ~= cost then
		return false, "GATE_CHANGED", `{gateId} {kind} at {price}, now broken {broken} price {cost}`, Strings["code.GATE_CHANGED"]
	end
	-- After the last level there is only the repair: a full gate has nothing to buy.
	if not broken and g.model:GetAttribute("Repair") and g.hp >= g.max then
		return false, "MAX_LEVEL", `{gateId} full at level {g.level}`
	end
	if not Economy.spend(p, cost) then
		return false, "NO_COINS", `need {cost} have {Economy.coins(p)}`
	end
	p:SetAttribute("GatePaid", (p:GetAttribute("GatePaid") or 0) + cost)
	if broken then
		Gates.rebuildDone(g, p)
	else
		Gates.fortify(g, p)
	end
	return true
end

return GateRequests
