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
	island: string?, -- the Clan Map node (clan-map-spec 7.3); v stays 1
	diff: string,
	leader: number,
	members: { number },
	from: string,
	t: number,
	rejoin: boolean?, -- QL-1: a player on their way back into the mission they dropped from
	mode: string?, -- "endless" (EN-1); nil is a mission
}

-- What a lobby asks for: the party's choices and the entries (players or lobby bots) that go.
export type Trip = {
	party: string,
	map: string,
	island: string?,
	diff: string,
	mode: string?,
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
		island = trip.island,
		diff = trip.diff,
		mode = trip.mode,
		leader = trip.leader,
		members = members,
		from = game.JobId,
		t = os.time(),
	}
end

-- The curtain (m4-spec 8), through one place so the server knows whose curtain is up (review M6).
Travel.curtainUp = {} :: { [Player]: number } -- [player] = os.clock() when it went up
-- card (clan-map-spec 7.3): { kind = "island", id } or { kind = "map" }, what the curtain shows.
Travel.lastCard = nil :: any -- checks read it
function Travel.curtain(entries: { Instance }, on: boolean, card: any?)
	local Remotes = require(script.Parent.Remotes)
	if on then
		Travel.lastCard = card
	end
	for _, e in entries do
		if e:IsA("Player") and e.Parent then
			Travel.curtainUp[e :: Player] = if on then os.clock() else nil
			Remotes.event("Curtain"):FireClient(e, on, nil, card)
		end
	end
end

-- CurtainEscape (8, review M6): after curtainEscape seconds the client offers RETURN TO HOLD. The
-- server honours it only while it put the curtain up that long ago, then cancels (lobby) or goes
-- back (match) through the scene's hook.
Travel.hooks.escape = function(p: Player)
	Travel.curtain({ p }, false)
end
function Travel.escape(p: Player): (boolean, string?, string?)
	local since = Travel.curtainUp[p]
	if not since then
		return false, "BAD_STATE", "no curtain"
	end
	if os.clock() - since < Config.TRAVEL.curtainEscape - 5 then
		return false, "BAD_STATE", `curtain up {math.floor(os.clock() - since)} s`
	end
	Travel.curtainUp[p] = nil
	Travel.hooks.escape(p)
	return true, nil, nil
end

function Travel.start()
	local Guard = require(script.Parent.Guard)
	local Remotes = require(script.Parent.Remotes)
	local Players = game:GetService("Players")
	local handler = Guard.wrap("CurtainEscape", { args = {}, member = false }, function(p: Instance)
		if not p:IsA("Player") then
			return false, "BAD_TARGET"
		end
		return Travel.escape(p :: Player)
	end)
	Travel.escapeHandler = handler
	Remotes.event("CurtainEscape").OnServerEvent:Connect(function(p, ...)
		handler(p, ...)
	end)
	Players.PlayerRemoving:Connect(function(p)
		Travel.curtainUp[p] = nil
	end)
	-- The curtain is down on the server's side once the player is in the next scene.
	require(script.Parent.Scene).changed:Connect(function(e)
		if e:IsA("Player") then
			task.delay(Config.TRAVEL.curtainEscape, function()
				Travel.curtainUp[e :: Player] = nil
			end)
		end
	end)
end

-- Review M9: just before the teleport, the trip is narrowed to who is still going. Anyone dropped
-- gets the curtain off.
function Travel.refresh(trip: any)
	if not trip.refresh then
		return
	end
	local now, leader = trip.refresh()
	local dropped = {}
	for _, e in trip.entries do
		if not table.find(now, e) then
			table.insert(dropped, e)
		end
	end
	Travel.curtain(dropped, false)
	trip.entries = now
	trip.leader = leader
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

-- QL-1: one player back into the reserved server they dropped from, with its ticket.
function Travel.rejoin(entry: Instance, server: string, ticket: any): (boolean, string?)
	local back = table.clone(ticket)
	back.rejoin = true
	return Travel.adapter().rejoin(entry, server, back)
end

-- Match (or a refused arrival) to the lobby (9.5). One call for everyone so they land together.
-- hint: { v = 1, kind = "return" | "refused", party, members, map, diff }.
function Travel.toLobby(entries: { Instance }, hint: any?)
	return Travel.adapter().toLobby(entries, hint or { v = 1, kind = "return" })
end

Travel.config = Config.TRAVEL
return Travel
