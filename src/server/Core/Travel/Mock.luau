--!strict
-- Mock travel (m4-spec 9.4): the real steps with no network, on the same code paths. The ticket
-- rides JoinData, the profile is released and loaded again with a new lock id, the scene flips,
-- and the arrival checks run for real. One match at a time on this server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Core = script.Parent.Parent
local Services = require(Core.Services)
local Remotes = require(Core.Remotes)
local Scene = require(Core.Scene)
local Save = require(Core.Save)
local Rejoin = require(Core.Rejoin)

local C = Config.TRAVEL
local Mock = {}

-- Test controls (12.1 `travel fail|delay|dropTicket`).
Mock.failNext = 0 -- the next n teleport attempts fail
Mock.delay = 0 -- seconds each teleport takes
Mock.dropTicket = false -- the next arrival has no ticket
Mock.trips = {} :: { any } -- last 10: { kind, count, ok, tries }

local Travel: any = nil
local Toast = Remotes.event("Toast")

function Mock.setup(t: any)
	Travel = t
end

function Mock.reset()
	Mock.failNext = 0
	Mock.delay = 0
	Mock.dropTicket = false
	table.clear(Mock.trips)
end

local function note(kind: string, count: number, ok: boolean, tries: number)
	table.insert(Mock.trips, { kind = kind, count = count, ok = ok, tries = tries, t = os.clock() })
	if #Mock.trips > 10 then
		table.remove(Mock.trips, 1)
	end
end

local function curtain(entries: { Instance }, on: boolean, card: any?)
	Travel.curtain(entries, on, card)
end

-- One teleport attempt, retried (9.1 step 3). true once one gets through.
local function teleport(): (boolean, number)
	for try = 1, C.tries do
		if Mock.delay > 0 then
			Services.Clock.sleep(Mock.delay)
		end
		if Mock.failNext > 0 then
			Mock.failNext -= 1
		else
			return true, try
		end
		if try < C.tries then
			task.wait(C.retryGap)
		end
	end
	return false, C.tries
end

function Mock.available(): (boolean, string?)
	if not Travel.hooks.matchFree() then
		return false, Strings["party.passInUse"]
	end
	return true, nil
end

-- Leaves this "server": the leave handlers save and release the profile (6.3).
local function leave(e: Instance)
	if Save.main then
		Save.main:leave(e)
	end
end

local function arrive(e: Instance)
	if Save.main and e.Parent then
		Save.main:join(e) -- loads with a new lock id, like a different server
	end
end

function Mock.toMatch(trip: any): (boolean, string?)
	local free, why = Mock.available()
	if not free then
		return false, why
	end
	curtain(trip.entries, true, if trip.island then { kind = "island", id = trip.island } else nil)
	task.wait(C.curtainLead)
	local ok, tries = teleport()
	note("toMatch", #trip.entries, ok, tries)
	if not ok then
		curtain(trip.entries, false)
		return false, "TRAVEL_FAILED"
	end
	-- The teleport went through: the ticket names who is still going (review M9).
	Travel.refresh(trip)
	if #trip.entries == 0 then
		return false, "NO_PLAYERS"
	end
	local ticket = Travel.ticket(trip)
	if trip.onDepart then
		trip.onDepart()
	end
	local JoinData = Services.JoinData
	for _, e in trip.entries do
		JoinData.set(Travel.userIdOf(e), if Mock.dropTicket then nil else ticket)
	end
	Mock.dropTicket = false
	Rejoin.remember(trip.entries, `mock-{ticket.id}`, ticket)
	for _, e in trip.entries do
		leave(e)
	end
	for _, e in trip.entries do
		if e.Parent then
			Scene.set(e, "Match")
			local data = JoinData.get(e :: any)
			if Travel.hooks.arriveMatch(e, data) then
				task.spawn(arrive, e)
			end
		end
	end
	return true, nil
end

-- QL-1. The match here may still be running with others, so there is no matchFree test.
function Mock.rejoin(e: Instance, _server: string, ticket: any): (boolean, string?)
	curtain({ e }, true, if ticket.island then { kind = "island", id = ticket.island } else nil)
	task.wait(C.curtainLead)
	local ok, tries = teleport()
	note("rejoin", 1, ok, tries)
	if not ok or not e.Parent then
		curtain({ e }, false)
		return false, "TRAVEL_FAILED"
	end
	Services.JoinData.set(Travel.userIdOf(e), ticket)
	Rejoin.spend(e)
	leave(e)
	Scene.set(e, "Match")
	if Travel.hooks.arriveMatch(e, Services.JoinData.get(e :: any)) then
		task.spawn(arrive, e)
	end
	return true, nil
end

function Mock.toLobby(entries: { Instance }, hint: any): number
	local list = {}
	for _, e in entries do
		if e.Parent and Scene.get(e) ~= "Lobby" then
			table.insert(list, e)
		end
	end
	if #list == 0 then
		return 0
	end
	-- An Endless run goes back to the courtyard, not to the Clan Map.
	curtain(list, true, if hint and hint.mode == "endless" then nil else { kind = "map" })
	task.wait(C.curtainLead)
	note("toLobby", #list, true, 1)
	for _, e in list do
		Rejoin.clear(e) -- a deliberate way out (QL-1)
		leave(e)
		Services.JoinData.set(Travel.userIdOf(e), nil)
	end
	for _, e in list do
		Scene.set(e, "Lobby")
		task.spawn(function()
			arrive(e)
			Travel.hooks.arriveLobby(e, hint)
		end)
	end
	if hint and hint.kind == "refused" then
		for _, e in list do
			if e:IsA("Player") then
				Toast:FireClient(e, "error", Strings["travel.refused"] or "That match is closed")
			end
		end
	end
	return #list
end

return Mock
