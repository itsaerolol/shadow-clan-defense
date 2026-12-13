-- The lobby moments of m7-spec 15 that have no remote: the Mission screen (a party is made or
-- joined) and the departure, under the ticket's id so the match can carry the same funnel on.
local Core = script.Parent.Parent.Core
local Telemetry = require(Core.Telemetry)
local Travel = require(Core.Travel)
local Party = require(script.Parent.Party)

local Analytics = {}

local started = false
function Analytics.start()
	if started then
		return
	end
	started = true
	local create = Party.create
	Party.create = function(e: Instance, gateId: string?, preset: any): any
		local party = create(e, gateId, preset)
		if party then
			Telemetry.step(e, "mission_open")
		end
		return party
	end
	local join = Party.join
	Party.join = function(party: any, e: Instance, viaInvite: boolean?): (boolean, string?)
		local ok, code = join(party, e, viaInvite)
		if ok then
			Telemetry.step(e, "mission_open")
		end
		return ok, code
	end
	local build = Travel.ticket
	Travel.ticket = function(trip: any): any
		local ticket = build(trip)
		for _, e in trip.entries do
			Telemetry.funnel(e, "match", ticket.id, "depart")
		end
		return ticket
	end
end

return Analytics
