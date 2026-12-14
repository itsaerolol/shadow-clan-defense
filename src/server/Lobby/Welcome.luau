-- Back in the lobby (m4-spec 9.5, clan-map-spec 7.2). A valid return hint puts the player in a
-- party with no gate and opens the Clan Map with the payoff, read from the profile's
-- `ledger.last` (never the teleport data). Old party members land in one party again. Without a
-- valid hint the player stands in the courtyard and gets the welcome toast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Islands = require(ReplicatedStorage.Shared.Islands)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Core = script.Parent.Parent.Core
local Remotes = require(Core.Remotes)
local Save = require(Core.Save)
local Scene = require(Core.Scene)
local Party = require(script.Parent.Party)

local Welcome = {}
Welcome.shown = {} :: { [number]: string } -- [userId] = last toast text (checks read it)
Welcome.reformed = {} :: { [string]: string } -- [old party id] = new party id

local Toast = Remotes.event("Toast")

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
	local island = Islands.get(last.islandId) or Islands.of(last.mapId)
	local name = island and island.name or "Mission"
	local text = if last.mode == "endless"
		then string.format(Strings["welcome.endless"], last.waves, last.koban)
		elseif last.won then string.format(Strings["welcome.cleared"], name, last.koban)
		else string.format(Strings["welcome.lost"], name, last.koban)
	last.shown = true
	Save.main:touch(prof)
	Welcome.shown[uidOf(e)] = text
	toast(e, "reward", text)
end

-- The island and difficulty the map opens on (7.2 step 3). `unseen`: the match not yet shown.
local function pickFor(data: any, unseen: any, hint: any): (string, string)
	local maps = data.progress.maps
	local pick: string? = nil
	if unseen then
		for _, id in unseen.opened or {} do
			local x = Islands.get(id)
			if x and x.kind == "main" then
				pick = id
				break
			end
		end
		if not pick and Progress.mapOpen(maps, unseen.islandId) then
			pick = unseen.islandId
		end
	end
	if not pick and Progress.mapOpen(maps, hint.island) then
		pick = hint.island
	end
	local id = pick or Party.furthest(maps)
	local played = unseen and unseen.difficultyId or hint.diff
	local row = Difficulties.byId[played]
	return id, if row and Progress.unlocked(maps, id, row) then played else ((Islands.get(id) :: any).diff or "normal")
end

local function back(e: Instance, hint: any)
	local prof = Save.of(e)
	if not prof or e.Parent == nil or Scene.get(e) ~= "Lobby" then
		return
	end
	local uid = uidOf(e)
	local last = prof.data.ledger.last
	local unseen = if last and not last.shown then last else nil
	local islandId, diffId = pickFor(prof.data, unseen, hint)
	if unseen then
		local played = Islands.get(unseen.islandId) or Islands.of(unseen.mapId)
		Party.arrivals[uid] = {
			island = played and played.id or islandId, difficulty = unseen.difficultyId, won = unseen.won,
			waves = unseen.waves or 0, koban = unseen.koban, firstClear = unseen.firstClear or 0,
			bundle = unseen.bundle, opened = unseen.opened or {},
		}
		unseen.shown = true
		Save.main:touch(prof)
	end
	local party = Party.of(e)
	if party then
		Party.send(party, e)
		return
	end
	local old = hint.party
	local id = old ~= "" and Welcome.reformed[old]
	local found = id and Party.list[id]
	-- viaInvite: old members need not be friends of whoever landed first.
	if found and found.state == "Forming" and Party.join(found, e, true) then
		if hint.leader == uid and found.leader ~= uid then
			Party.lead(found, uid, islandId, diffId)
		end
		return
	end
	party = Party.create(e, nil, { island = islandId, difficulty = diffId })
	if old ~= "" then
		Welcome.reformed[old] = party.id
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
	if hint.island ~= nil and not short(hint.island) then
		return false
	end
	if hint.leader ~= nil and not (type(hint.leader) == "number" and table.find(m, hint.leader)) then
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
	if type(hint) ~= "table" or hint.kind ~= "return" then
		return
	end
	-- An Endless run has no map payoff: the player lands in the courtyard with the toast.
	local mine = hint.mode ~= "endless" and Welcome.validHint(hint, uidOf(e))
	if mine then
		-- The client holds the map open under the curtain while this is set (7.2 step 1).
		e:SetAttribute("MapPending", true)
		task.delay(5, function()
			e:SetAttribute("MapPending", nil)
		end)
	end
	if waitProfile(e) then
		if mine then
			back(e, hint)
		else
			greet(e)
		end
	end
	e:SetAttribute("MapPending", nil)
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
	table.clear(Party.arrivals)
	table.clear(Party.lastArrival)
	table.clear(Welcome.reformed)
	table.clear(Welcome.shown)
end

return Welcome
