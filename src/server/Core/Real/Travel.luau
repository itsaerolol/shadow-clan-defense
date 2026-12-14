--!strict
-- Real travel (m4-spec 9.1, 9.5; R12, R13). Same interface as Travel/Mock. Lobby to match is a
-- server TeleportAsync into a reserved server named by a fresh GUID (TeleportOptions
-- .ReservedServerId; ReserveServerAsync is deprecated), with the ticket as teleport data. Up to
-- 5 tries 1 s apart. TeleportInitFailed per player: Flooded waits 15 s and retries once, anything
-- else retries once after 1 s, then the curtain comes off with a toast. Bots never travel.
-- With Config.PLACES at 0 every START is refused "Missions are not open yet" (11.2 step 3).
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Core = script.Parent.Parent
local Remotes = require(Core.Remotes)
local Rejoin = require(Core.Rejoin)

local C = Config.TRAVEL
local Real = {}
Real.trips = {} :: { any }

local Travel: any = nil
local Toast = Remotes.event("Toast")
local pending: { [Player]: { retried: boolean } } = {}
local warned = false

local function players(entries: { Instance }): { Player }
	local out = {}
	for _, e in entries do
		if e:IsA("Player") and e.Parent then
			table.insert(out, e :: Player)
		end
	end
	return out
end

local function curtain(list: { Player }, on: boolean, card: any?)
	Travel.curtain(list :: any, on, card)
end

local function failed(p: Player, why: string)
	pending[p] = nil
	warn(`[travel] teleport failed user={p.UserId} {why}`)
	if p.Parent then
		Travel.curtain({ p }, false)
		Toast:FireClient(p, "error", Strings["party.travelFailed"])
	end
end

-- TeleportAsync with the documented retry (R12 sample). Returns ok, error text.
local function teleport(placeId: number, list: { Player }, options: TeleportOptions): (boolean, string?)
	local err: string? = nil
	for try = 1, C.tries do
		local ok, e = pcall(function()
			return TeleportService:TeleportAsync(placeId, list, options)
		end)
		if ok then
			for _, p in list do
				pending[p] = { retried = false }
			end
			table.insert(Real.trips, { placeId = placeId, count = #list, tries = try })
			return true, nil
		end
		err = tostring(e)
		if try < C.tries then
			task.wait(C.retryGap)
		end
	end
	return false, err
end

local function onInitFailed(p: Player, result: Enum.TeleportResult, message: string, placeId: number, options: TeleportOptions)
	local state = pending[p]
	if not state then
		return
	end
	if state.retried then
		failed(p, `{result.Name} {message}`)
		return
	end
	state.retried = true
	task.wait(if result == Enum.TeleportResult.Flooded then C.floodedWait else C.initRetryWait)
	local ok, e = pcall(function()
		return TeleportService:TeleportAsync(placeId, { p }, options)
	end)
	if not ok then
		failed(p, tostring(e))
	end
end

function Real.setup(t: any)
	Travel = t
	TeleportService.TeleportInitFailed:Connect(onInitFailed)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		pending[p] = nil
	end)
end

function Real.available(): (boolean, string?)
	local P = Config.PLACES
	if P.lobby == 0 or P.match == 0 then
		if not warned then
			warned = true
			warn("[travel] Config.PLACES is not set: START is refused until the owner sends the two place ids (m4-spec 11.2 step 3)")
		end
		return false, Strings["party.notOpen"]
	end
	return true, nil
end

function Real.toMatch(trip: any): (boolean, string?)
	local free, why = Real.available()
	if not free then
		return false, why
	end
	local list = players(trip.entries)
	if #list == 0 then
		return false, "NO_PLAYERS"
	end
	curtain(list, true, if trip.island then { kind = "island", id = trip.island } else nil)
	task.wait(C.curtainLead)
	Travel.refresh(trip)
	list = players(trip.entries)
	if #list == 0 then
		return false, "NO_PLAYERS"
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	local ticket = Travel.ticket(trip)
	options:SetTeleportData(ticket)
	-- Before the teleport: the profile's last write in this server is the one that carries it.
	Rejoin.remember(list, options.ReservedServerId, ticket)
	local ok, err = teleport(Config.PLACES.match, list, options)
	if not ok then
		warn(`[travel] to match failed after {C.tries} tries: {err}`)
		for _, p in list do
			Rejoin.clear(p)
		end
		curtain(list, false)
		return false, "TRAVEL_FAILED"
	end
	if trip.onDepart then
		trip.onDepart()
	end
	return true, nil
end

-- QL-1: back into the reserved server the player dropped from.
function Real.rejoin(e: Instance, server: string, ticket: any): (boolean, string?)
	local free, why = Real.available()
	if not free then
		return false, why
	end
	local list = players({ e })
	if #list == 0 then
		return false, "NO_PLAYERS"
	end
	curtain(list, true, if ticket.island then { kind = "island", id = ticket.island } else nil)
	task.wait(C.curtainLead)
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = server
	options:SetTeleportData(ticket)
	Rejoin.spend(e)
	local ok, err = teleport(Config.PLACES.match, list, options)
	if not ok then
		warn(`[travel] rejoin failed: {err}`)
		curtain(list, false)
		return false, "TRAVEL_FAILED"
	end
	return true, nil
end

-- A plain teleport to the lobby place (no reserved server), so a group lands together (9.5).
function Real.toLobby(entries: { Instance }, hint: any): number
	local list = players(entries)
	if #list == 0 or Config.PLACES.lobby == 0 then
		return 0
	end
	-- An Endless run goes back to the courtyard, not to the Clan Map.
	curtain(list, true, if hint and hint.mode == "endless" then nil else { kind = "map" })
	for _, p in list do
		Rejoin.clear(p) -- a deliberate way out (QL-1)
	end
	task.wait(C.curtainLead)
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData(hint)
	local ok, err = teleport(Config.PLACES.lobby, list, options)
	if not ok then
		for _, p in list do
			failed(p, `to lobby: {err}`)
		end
		return 0
	end
	return #list
end

return Real
