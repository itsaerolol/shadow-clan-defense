--!strict
-- Travel between the lobby and a match (m4-spec 9). One interface, two adapters: the mock moves
-- players between scenes on this server (Dev build, 9.4); the real one teleports (S13). Core never
-- requires Lobby or Match, so they plug in through `Travel.hooks`.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Travel = {}

export type Ticket = {
	v: number,
	id: string,
	party: string,
	map: string,
	diff: string,
	leader: number,
	members: { number },
	from: string,
	t: number,
}

-- What a lobby asks for: the party's choices and the entries (players or lobby bots) that go.
export type Trip = {
	party: string,
	map: string,
	diff: string,
	leader: number,
	entries: { Instance },
	onDepart: (() -> ())?, -- runs once the teleport is accepted, before anyone moves
}

Travel.hooks = {
	-- Lobby side.
	arriveLobby = function(_entry: Instance, _hint: any) end,
	-- Match side: runs the arrival checks; false sends the entry back (9.3).
	arriveMatch = function(_entry: Instance, _joinData: any): boolean
		return true
	end,
	-- Dev only: whether the one match on this server is free (9.4).
	matchFree = function(): boolean
		return true
	end,
}

local function userIdOf(e: Instance): number
	if e:IsA("Player") then
		return e.UserId
	end
	return e:GetAttribute("UserId") or 0
end
Travel.userIdOf = userIdOf

-- The ticket (9.2): choices only. No koban, levels, squads or unlocks.
function Travel.ticket(trip: Trip): Ticket
	local members = {}
	for _, e in trip.entries do
		table.insert(members, userIdOf(e))
	end
	return {
		v = 1,
		id = HttpService:GenerateGUID(false),
		party = trip.party,
		map = trip.map,
		diff = trip.diff,
		leader = trip.leader,
		members = members,
		from = game.JobId,
		t = os.time(),
	}
end

-- The adapter, by the 6.5 selection table (Services.mock.travel).
local adapter: any = nil
function Travel.adapter(): any
	if adapter == nil then
		local Services = require(script.Parent.Services)
		adapter = require(if Services.mock.travel then script.Mock else script.Parent.Real.Travel)
		adapter.setup(Travel)
	end
	return adapter
end

-- Tests only: run with another adapter (S13 check of the real one with place ids at 0).
function Travel.setAdapter(a: any)
	adapter = a
	if a and a.setup then
		a.setup(Travel)
	end
end

function Travel.available(): (boolean, string?)
	return Travel.adapter().available()
end

-- Lobby to match (9.1). Returns ok, code. On failure the members stay where they are, the curtain
-- comes off and the caller re-forms the party.
function Travel.toMatch(trip: Trip): (boolean, string?)
	return Travel.adapter().toMatch(trip)
end

-- Match (or a refused arrival) to the lobby (9.5). One call for everyone so they land together.
-- hint: { v = 1, kind = "return" | "refused", party, members, map, diff }.
function Travel.toLobby(entries: { Instance }, hint: any?)
	return Travel.adapter().toLobby(entries, hint or { v = 1, kind = "return" })
end

Travel.config = Config.TRAVEL
return Travel
