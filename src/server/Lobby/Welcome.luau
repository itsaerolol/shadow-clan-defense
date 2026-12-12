-- Back in the lobby (m4-spec 9.5): the welcome toast from the profile's `ledger.last` (never the
-- teleport data), and the party re-form when two or more of an old party land here within
-- reformWindow seconds. A re-formed party does not open the Mission screen; DEPLOY does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Core = script.Parent.Parent.Core
local Services = require(Core.Services)
local Remotes = require(Core.Remotes)
local Save = require(Core.Save)
local Scene = require(Core.Scene)
local Party = require(script.Parent.Party)

local Welcome = {}
Welcome.shown = {} :: { [number]: string } -- [userId] = last toast text (checks read it)
Welcome.reformed = {} :: { [string]: string } -- [old party id] = new party id

local Toast = Remotes.event("Toast")
local recent: { [string]: { { entry: Instance, at: number } } } = {}

local function uidOf(e: Instance): number
	return Save.userIdOf(e)
end

local function toast(e: Instance, kind: string, text: string)
	if e:IsA("Player") then
		Toast:FireClient(e, kind, text)
	end
end

-- The toast after a match, once per match (`ledger.last.shown`).
local function greet(e: Instance)
	local prof = Save.of(e)
	local last = prof and prof.data.ledger.last
	if not last or last.shown then
		return
	end
	local map = Maps.get(last.mapId)
	local name = map and map.name or "Mission"
	local text = if last.won then string.format(Strings["welcome.cleared"], name, last.koban) else string.format(Strings["welcome.lost"], name, last.koban)
	last.shown = true
	Save.main:touch(prof)
	Welcome.shown[uidOf(e)] = text
	toast(e, "reward", text)
end

local function free(e: Instance): boolean
	return e.Parent ~= nil and Scene.get(e) == "Lobby" and Party.of(e) == nil and Save.of(e) ~= nil
end

local function reform(e: Instance, hint: any)
	local old = hint.party
	if type(old) ~= "string" or old == "" then
		return
	end
	local now = Services.Clock.now()
	local list = recent[old] or {}
	recent[old] = list
	for i = #list, 1, -1 do
		if now - list[i].at > Config.TRAVEL.reformWindow or not free(list[i].entry) then
			table.remove(list, i)
		end
	end
	-- Already re-formed from an earlier arrival: join it.
	local id = Welcome.reformed[old]
	local party = id and Party.list[id]
	if party and party.state == "Forming" and free(e) then
		if Party.join(party, e) then
			toast(e, "info", Strings["party.together"])
		end
		return
	end
	if #list == 0 then
		table.insert(list, { entry = e, at = now })
		return
	end
	if not free(e) then
		return
	end
	local first = table.remove(list, 1) :: any
	party = Party.create(first.entry, nil)
	party.reformed = true
	party.privacy = "Open" -- no gate, so only the old members (and invites) can reach it
	if Maps.get(hint.map) then
		Party.setMap(party, hint.map)
	end
	Party.setDifficulty(party, hint.diff)
	Party.join(party, e)
	Welcome.reformed[old] = party.id
	Party.send(party)
	for _, m in { first.entry, e } do
		toast(m, "info", Strings["party.together"])
	end
end

-- A client can teleport itself to the lobby with its own teleport data, so the hint is checked
-- like a ticket (A2) and must name the arriving user (review L6).
local function short(v: any): boolean
	return type(v) == "string" and #v < 64
end
function Welcome.validHint(hint: any, uid: number): boolean
	if type(hint) ~= "table" or hint.v ~= 1 or hint.kind ~= "return" then
		return false
	end
	if not (short(hint.party) and short(hint.map) and short(hint.diff)) then
		return false
	end
	local m = hint.members
	if type(m) ~= "table" or #m < 1 or #m > 4 then
		return false
	end
	return table.find(m, uid) ~= nil
end

local function waitProfile(e: Instance): boolean
	local t0 = os.clock()
	while e.Parent and not Save.of(e) and os.clock() - t0 < Config.TRAVEL.welcomeWait do
		task.wait(0.1)
	end
	return Save.of(e) ~= nil
end

-- Travel.hooks.arriveLobby: runs after the profile load started for this arrival.
function Welcome.arrive(e: Instance, hint: any)
	if not waitProfile(e) or type(hint) ~= "table" or hint.kind ~= "return" then
		return
	end
	greet(e)
	if Welcome.validHint(hint, uidOf(e)) then
		reform(e, hint)
	end
end

-- INVITE FRIENDS (5.2, review M10): the Roblox prompt carries "party:<id>" as LaunchData. On
-- arrival the player joins that party if it is still Forming, has room, and lets them in by its
-- own rule (Friends: a friend of the leader). A guessed or replayed id joins nothing it could
-- not walk into. Returns ok, code.
local GUID = "^party:(%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x)$"
function Welcome.launch(e: Instance, launchData: any): (boolean, string?)
	if type(launchData) ~= "string" or #launchData > 64 then
		return false, "BAD_ARGS"
	end
	local id = string.match(string.lower(launchData), GUID)
	if not id then
		return false, "BAD_ARGS"
	end
	if not waitProfile(e) then
		return false, "NO_PROFILE"
	end
	local party = Party.list[string.upper(id)] or Party.list[id]
	if not party then
		return false, "NO_INVITE"
	end
	local ok, code = Party.join(party, e) -- canJoin: state, room, privacy, after the friend lookup
	if ok then
		toast(e, "info", Strings["party.together"])
	end
	return ok, code
end

function Welcome.reset()
	table.clear(recent)
	table.clear(Welcome.reformed)
	table.clear(Welcome.shown)
end

return Welcome
