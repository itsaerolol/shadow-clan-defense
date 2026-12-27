-- Parties (m4-spec 5.1 to 5.4). A party lives on one lobby server and the server owns it.
-- Entries are players or Studio bots (Folders with a UserId attribute and a mock profile).
-- Timings use Services.Clock, so checks can run them fast.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local L = require(ReplicatedStorage.Shared.LobbyData)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Islands = require(ReplicatedStorage.Shared.Islands)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Training = require(ReplicatedStorage.Shared.Training)
local BoostData = require(ReplicatedStorage.Shared.Boosts)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Core = script.Parent.Parent.Core
local Services = require(Core.Services)
local Save = require(Core.Save)
local Boosts = require(Core.Boosts)
local Remotes = require(Core.Remotes)
local World = require(script.Parent.World)

local P = Config.PARTY
local Clock = Services.Clock

local Party = {}
Party.list = {} :: { [string]: any } -- [id] = party
Party.byUser = {} :: { [number]: string } -- [userId] = party id
Party.entries = {} :: { [number]: Instance } -- [userId] = player or bot, for everyone in a party
Party.cooldown = {} :: { [number]: number } -- [userId] = clock time a gate may trigger again
Party.inviteSent = {} :: { [string]: number } -- [sender .. ":" .. target] = clock time, pruned on leave
-- clan-map-spec 7.2: what a return still owes a player, sent with their next PartyState only.
Party.arrivals = {} :: { [number]: any } -- [userId] = arrival
Party.lastArrival = {} :: { [number]: any } -- [userId] = the arrival last sent (checks read it)
-- Travel to the match (S12). nil: START is refused NO_TRAVEL.
Party.travel = nil :: ((party: any) -> (boolean, string?))?
-- Whether a START can travel now, and the text when not ("The pass is in use" in Dev, 9.4).
Party.available = function(): (boolean, string?)
	return Party.travel ~= nil, nil
end

local PartyState = Remotes.event("PartyState")
local PartyInvited = Remotes.event("PartyInvited")
local Toast = Remotes.event("Toast")

local function uidOf(e: Instance): number
	return Save.userIdOf(e)
end

local function nameOf(e: Instance): string
	return if e:IsA("Player") then e.DisplayName else e.Name
end

local function entryOf(uid: number): Instance?
	return Party.entries[uid] or Players:GetPlayerByUserId(uid)
end
Party.entryOf = entryOf

function Party.of(e: Instance): any
	local id = Party.byUser[uidOf(e)]
	return id and Party.list[id]
end

local function toast(party: any, kind: string, text: string)
	for _, uid in party.members do
		local e = entryOf(uid)
		if e and e:IsA("Player") then
			Toast:FireClient(e, kind, text)
		end
	end
end
Party.toast = toast

-- Movement lock while in a party (4.4 step 3).
local function lock(e: Instance, on: boolean)
	if not e:IsA("Player") then
		return
	end
	local hum = e.Character and e.Character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	if on then
		if hum:GetAttribute("FreeSpeed") == nil then
			hum:SetAttribute("FreeSpeed", hum.WalkSpeed)
			hum:SetAttribute("FreeJump", hum.JumpHeight)
		end
		hum.WalkSpeed = 0
		hum.JumpHeight = 0
	else
		hum.WalkSpeed = hum:GetAttribute("FreeSpeed") or 16
		hum.JumpHeight = hum:GetAttribute("FreeJump") or 7.2
		hum:SetAttribute("FreeSpeed", nil)
		hum:SetAttribute("FreeJump", nil)
	end
end

local function pivot(e: Instance, cf: CFrame)
	if e:IsA("Player") and e.Character then
		e.Character:PivotTo(cf)
	elseif not e:IsA("Player") then
		e:SetAttribute("Position", cf.Position)
	end
end

-- Puts every member of a gate party on a free standing mark, in join order.
local function placeOnMarks(party: any)
	if not party.gate then
		return
	end
	local g = L.gate(party.gate)
	local centre = L.world(g.pos)
	for i, uid in party.members do
		local e = entryOf(uid)
		local rel = L.marks(g)[i]
		if e and rel then
			local p = L.world(rel) + Vector3.new(0, 3, 0)
			pivot(e, CFrame.lookAt(p, Vector3.new(centre.X, p.Y, centre.Z) + L.gapDir(g) * 20))
		end
	end
end

-- Leaving a gate: 3 studs outside the ring at the gap, facing away (4.4 step 5).
local function placeOutside(e: Instance, gateId: string)
	local g = L.gate(gateId)
	local dir = L.gapDir(g)
	local p = L.world(g.pos) + dir * (L.RING_RADIUS + L.LEAVE_OUTSIDE) + Vector3.new(0, 3, 0)
	pivot(e, CFrame.lookAt(p, p + dir))
end

local function profileOf(uid: number): any
	local e = entryOf(uid)
	local prof = e and Save.of(e)
	return prof and prof.data
end

local function unlockedFor(party: any): { [string]: boolean }
	local data = profileOf(party.leader)
	local out = {}
	for _, d in Difficulties.list do
		out[d.id] = data ~= nil and Progress.unlocked(data.progress.maps, party.island, d)
	end
	return out
end

Party.furthest = Progress.furthest

-- A new party's pick (clan-map-spec 2 F2): the leader's last played island if it is open.
local function defaultPick(data: any): string
	if not data then
		return Islands.first
	end
	local last = data.ledger.last
	if last and Progress.mapOpen(data.progress.maps, last.islandId) then
		return last.islandId
	end
	return Party.furthest(data.progress.maps)
end

local function islandName(party: any): string
	return ((Islands.get(party.island) or Islands.get(Islands.first)) :: any).name
end

-- Puts the party on `islandId` if the leader has it open, else on their furthest main island,
-- and keeps the difficulty only if it is unlocked there.
local function choose(party: any, islandId: string, diffId: string)
	local data = profileOf(party.leader)
	if not data then
		return
	end
	local maps = data.progress.maps
	local id = if Progress.mapOpen(maps, islandId) then islandId else Party.furthest(maps)
	party.island, party.map = id, (Islands.get(id) :: any).map
	local d = Difficulties.get(diffId)
	party.difficulty = if d and Progress.unlocked(maps, id, d) then diffId else ((Islands.get(id) :: any).diff or "normal")
	if party.mode == "endless" then -- Endless runs a map, never a side island, with no difficulty
		party.island, party.difficulty = party.map, "normal"
	end
end

-- Every node as the leader's profile sees it (clan-map-spec 7.1). `near`: not open, and the
-- island that opens it is.
local function nodesFor(data: any): { [string]: any }
	local maps = data and data.progress.maps or {}
	local out = {}
	for _, x in Islands.list do
		local open = data ~= nil and Progress.mapOpen(maps, x.id)
		local won = {}
		local rows = maps[x.id]
		for _, d in Difficulties.list do
			local row = rows and rows[d.id]
			won[d.id] = row ~= nil and (row.wins or 0) > 0
		end
		out[x.id] = { open = open, near = not open and x.unlock ~= nil and Progress.mapOpen(maps, x.unlock), won = won }
	end
	return out
end

-- Gate model attributes, read by every client (4.3).
local function syncGate(party: any?, gateId: string?)
	local id = gateId or (party and party.gate)
	local m = id and World.gates[id]
	if not m then
		return
	end
	if not party or #party.members == 0 then
		m:SetAttribute("State", "Empty")
		m:SetAttribute("Count", 0)
		m:SetAttribute("LeaderName", "")
		m:SetAttribute("Privacy", "Open")
		m:SetAttribute("Difficulty", if m:GetAttribute("Endless") then Strings["endless.name"] else "Normal")
		m:SetAttribute("PartyId", "")
		return
	end
	local n = #party.members
	local state = if party.state == "Forming" then (if n >= P.size then "Full" else "Forming") else "Departing"
	local leader = entryOf(party.leader)
	m:SetAttribute("State", state)
	m:SetAttribute("Count", n)
	m:SetAttribute("Max", P.size)
	m:SetAttribute("LeaderName", if leader then nameOf(leader) else "")
	m:SetAttribute("Privacy", party.privacy)
	m:SetAttribute("Difficulty", if party.mode == "endless" then Strings["endless.name"] else (Difficulties.get(party.difficulty) or Difficulties.byId.normal).name)
	m:SetAttribute("MapName", islandName(party))
	m:SetAttribute("PartyId", party.id)
end

-- The plain table the Mission screen renders from (5.5 PartyState).
function Party.view(party: any): any
	local members = {}
	local team = {} -- for the War Banner row (m7-spec 5.4)
	for _, uid in party.members do
		local e = entryOf(uid)
		local data = profileOf(uid)
		if data then
			table.insert(team, { name = if e then nameOf(e) else "?", upgrades = data.upgrades })
		end
		local squad = {}
		-- The gates each member brings (gate-system-spec 10.7).
		local rack = {}
		if data then
			for i, slot in data.gates.rack do
				local g = slot ~= "" and data.gates.owned[slot]
				rack[i] = if g then { gateId = g.id, grade = g.grade, stars = g.stars } else { gateId = "", grade = 0, stars = 0 }
			end
			for i, slot in data.loadout.slots do
				local u = slot ~= "" and data.units.owned[slot]
				squad[i] = if u then { unitId = u.id, level = u.level, stars = u.stars or 0 } else { unitId = "", level = 0, stars = 0 }
			end
		end
		table.insert(members, {
			userId = uid,
			name = if e then nameOf(e) else "?",
			ready = uid == party.leader or party.ready[uid] == true,
			leader = uid == party.leader,
			squad = squad,
			rack = rack,
			posts = if data then data.gates.posts else 0,
			bot = e ~= nil and not e:IsA("Player"),
		})
	end
	local diff = Difficulties.get(party.difficulty) or Difficulties.byId.normal
	-- Which maps the leader has open (m6-spec 7.1): the Mission screen's lock states.
	local leaderData = profileOf(party.leader)
	local mapsOpen = {}
	for _, row in Maps.list do
		mapsOpen[row.id] = leaderData ~= nil and Progress.mapOpen(leaderData.progress.maps, row.id)
	end
	-- Team boosts lit now (m7-spec 10.6): the longest on anyone, for the Mission screen's seals.
	local boosts = {}
	for _, b in BoostData.list do
		local left = 0
		for _, uid in party.members do
			left = math.max(left, Boosts.left(profileOf(uid), b.id))
		end
		if left > 0 then
			table.insert(boosts, { id = b.id, minutes = math.ceil(left / 60) })
		end
	end
	return {
		id = party.id, gate = party.gate, mode = party.mode, leader = party.leader, members = members, boosts = boosts,
		banner = Training.banner(team, diff.id), -- { steel, gates, chest, from, ceiling? }
		map = party.map, mapName = (Maps.get(party.map) or Maps.list[1]).name,
		island = party.island, islandName = islandName(party), nodes = nodesFor(leaderData),
		difficulty = diff.id, difficultyName = diff.name, privacy = party.privacy, state = party.state,
		reformed = party.reformed == true,
		departIn = if party.departEnds then math.max(0, party.departEnds - Clock.now()) else nil, max = P.size, unlocked = unlockedFor(party), mapsOpen = mapsOpen, canStart = Party.canStart(party),
	}
end

function Party.send(party: any?, only: Instance?)
	local targets = {}
	if only then
		targets = { only }
	elseif party then
		for _, uid in party.members do
			local e = entryOf(uid)
			if e then
				table.insert(targets, e)
			end
		end
	end
	local payload = party and Party.view(party)
	for _, e in targets do
		local uid = uidOf(e)
		local mine = payload
		local arrival = payload and Party.arrivals[uid]
		if arrival then
			mine = table.clone(payload)
			mine.arrival = arrival
			Party.arrivals[uid] = nil
			Party.lastArrival[uid] = arrival
			e:SetAttribute("MapPending", nil)
		end
		if e:IsA("Player") then
			PartyState:FireClient(e, mine)
		end
	end
end

local function changed(party: any)
	syncGate(party)
	Party.send(party)
end

-- Whether START is live and, if not, why (ui-system 4.13 reasons).
function Party.canStart(party: any): (boolean, string?)
	if party.state ~= "Forming" then
		return false, "BAD_STATE"
	end
	for _, uid in party.members do
		if uid ~= party.leader and not party.ready[uid] then
			return false, "NOT_READY"
		end
		if not profileOf(uid) then
			return false, "NOT_READY"
		end
	end
	return true, nil
end

function Party.create(e: Instance, gateId: string?, preset: { island: string, difficulty: string }?): any
	local uid = uidOf(e)
	local prof = Save.of(e)
	local island = if preset then preset.island else defaultPick(prof and prof.data)
	local mode = if gateId and L.gate(gateId).endless then "endless" else nil
	if mode then -- the map of that pick: its main island is open whenever a side island is
		island = (Islands.get(island) :: any).map
	end
	local party = {
		mode = mode,
		id = HttpService:GenerateGUID(false),
		gate = gateId,
		leader = uid,
		members = { uid },
		ready = {},
		island = island,
		map = (Islands.get(island) :: any).map,
		difficulty = if preset then preset.difficulty else ((Islands.get(island) :: any).diff or "normal"),
		privacy = if gateId then "Open" else "Friends",
		state = "Forming",
		invites = {},
		leaderActed = Clock.now(),
		departEnds = nil,
	}
	Party.list[party.id] = party
	Party.byUser[uid] = party.id
	Party.entries[uid] = e
	e:SetAttribute("PartyId", party.id) -- the invite sheet lists players without one
	lock(e, true)
	placeOnMarks(party)
	changed(party)
	return party
end

-- Join checks shared by the gate zone and invites. Returns ok, code.
-- Review M4: the friend lookup yields, so it runs first and every other check runs after it, with
-- no yield between them and the insert in Party.join.
function Party.canJoin(party: any, e: Instance, viaInvite: boolean?): (boolean, string?)
	if party.privacy == "Friends" and not viaInvite then
		local ok, yes = pcall(Services.Social.isFriend, uidOf(e), party.leader)
		if not (ok and yes) then
			return false, "FRIENDS_ONLY"
		end
	end
	if Party.list[party.id] ~= party then
		return false, "LEAVING"
	end
	if e.Parent == nil or e:GetAttribute("Scene") == "Match" then
		return false, "BAD_STATE"
	end
	if Party.of(e) then
		return false, "IN_PARTY"
	end
	if party.state ~= "Forming" then
		return false, "LEAVING"
	end
	if #party.members >= P.size then
		return false, "PARTY_FULL"
	end
	return true, nil
end

function Party.join(party: any, e: Instance, viaInvite: boolean?): (boolean, string?)
	local ok, code = Party.canJoin(party, e, viaInvite)
	if not ok then
		return false, code
	end
	local uid = uidOf(e)
	table.insert(party.members, uid)
	Party.byUser[uid] = party.id
	Party.entries[uid] = e
	e:SetAttribute("PartyId", party.id)
	party.invites[uid] = nil
	lock(e, true)
	placeOnMarks(party)
	changed(party)
	return true, nil
end

local function cancelDepart(party: any)
	if party.state == "Departing" then
		party.state = "Forming"
		party.departEnds = nil
		party.departToken = (party.departToken or 0) + 1
	end
end

function Party.leave(e: Instance, why: string?): boolean
	local party = Party.of(e)
	if not party then
		return false
	end
	local uid = uidOf(e)
	table.remove(party.members, table.find(party.members, uid))
	party.ready[uid] = nil
	Party.byUser[uid] = nil
	Party.entries[uid] = nil
	e:SetAttribute("PartyId", nil)
	cancelDepart(party)
	if e.Parent then
		lock(e, false)
		if party.gate then
			placeOutside(e, party.gate)
		end
		Party.cooldown[uid] = Clock.now() + L.LEAVE_COOLDOWN
		Party.send(nil, e)
		if e:IsA("Player") then
			PartyState:FireClient(e, nil)
		end
	end
	if #party.members == 0 then
		Party.list[party.id] = nil
		syncGate(nil, party.gate)
		return true
	end
	if party.leader == uid then
		-- The longest waiting member leads (join order).
		party.leader = party.members[1]
		party.ready[party.leader] = nil
		party.leaderActed = Clock.now()
		-- clan-map-spec 8: the map is the new leader's. A pick they have not opened moves.
		local was = party.island
		choose(party, party.island, party.difficulty)
		if party.island ~= was then
			table.clear(party.ready)
		end
		local lead = entryOf(party.leader)
		toast(party, "team", string.format(Strings["party.leaderPassed"], if lead then nameOf(lead) else "Someone"))
	end
	if why == "kick" and e:IsA("Player") then
		Toast:FireClient(e, "info", Strings["party.kicked"])
	end
	changed(party)
	return true
end

-- Leader actions ----------------------------------------------------------

local function clearReady(party: any)
	table.clear(party.ready)
end

function Party.setIsland(party: any, islandId: string): (boolean, string?)
	local island = Islands.get(islandId)
	if not island then
		return false, "BAD_MAP"
	end
	local data = profileOf(party.leader)
	if not (data and Progress.mapOpen(data.progress.maps, islandId)) then
		return false, "LOCKED" -- m6-spec 7.1, U1
	end
	local new = party.island ~= islandId
	choose(party, islandId, party.difficulty)
	clearReady(party)
	party.leaderActed = Clock.now()
	changed(party)
	if new then
		local lead = entryOf(party.leader)
		local text = string.format(Strings["clanmap.picked"], if lead then nameOf(lead) else "Someone", island.name)
		for _, uid in party.members do
			local m = entryOf(uid)
			if uid ~= party.leader and m and m:IsA("Player") then
				Toast:FireClient(m, "team", text)
			end
		end
	end
	return true, nil
end

-- PartySetMap: an arena id picks its main island.
function Party.setMap(party: any, mapId: string): (boolean, string?)
	local island = Islands.of(mapId)
	if not island then
		return false, "BAD_MAP"
	end
	return Party.setIsland(party, island.id)
end

-- The old leader landed after the party re-formed (clan-map-spec 7.2): they lead again.
function Party.lead(party: any, uid: number, islandId: string, diffId: string)
	party.leader = uid
	party.ready[uid] = nil
	party.leaderActed = Clock.now()
	choose(party, islandId, diffId)
	clearReady(party)
	changed(party)
end

function Party.setDifficulty(party: any, id: string): (boolean, string?)
	local d = Difficulties.get(id)
	if not d or party.mode == "endless" then
		return false, "BAD_DIFF"
	end
	if not unlockedFor(party)[id] then
		return false, "LOCKED"
	end
	if party.difficulty ~= id then
		party.difficulty = id
		clearReady(party)
	end
	party.leaderActed = Clock.now()
	changed(party)
	return true, nil
end

function Party.setPrivacy(party: any, mode: string): (boolean, string?)
	if mode ~= "Open" and mode ~= "Friends" then
		return false, "BAD_ARGS"
	end
	party.privacy = mode
	party.leaderActed = Clock.now()
	changed(party)
	return true, nil
end

function Party.setReady(party: any, e: Instance, on: boolean)
	local uid = uidOf(e)
	if uid == party.leader then
		party.leaderActed = Clock.now()
		if not on then
			cancelDepart(party)
		end
	else
		party.ready[uid] = on or nil
		if not on then
			cancelDepart(party)
		end
	end
	if on and party.allReadySince == nil then
		party.allReadySince = Clock.now()
	end
	changed(party)
end

-- START (5.4): Departing for 3 s, then travel. Any unready or leave in between cancels.
function Party.start(party: any): (boolean, string?, string?, string?)
	local ok, why = Party.canStart(party)
	if not ok then
		return false, why
	end
	if not Maps.get(party.map) then
		return false, "BAD_MAP"
	end
	if not unlockedFor(party)[party.difficulty] then
		return false, "LOCKED"
	end
	local avail, text = Party.available()
	if not avail then
		return false, "NO_TRAVEL", nil, text
	end
	party.state = "Departing"
	party.departEnds = Clock.now() + P.departSeconds
	party.departToken = (party.departToken or 0) + 1
	local token = party.departToken
	changed(party)
	task.spawn(function()
		Clock.sleep(P.departSeconds)
		if party.departToken ~= token or party.state ~= "Departing" or Party.list[party.id] ~= party then
			return
		end
		party.state = "Traveling"
		changed(party)
		local travel = Party.travel
		local okT = travel ~= nil and select(1, travel(party))
		if okT then
			return -- the travel code removes the party once members have gone
		end
		party.state = "Forming"
		party.departEnds = nil
		clearReady(party)
		changed(party)
		toast(party, "error", Strings["party.travelFailed"] or "Couldn't reach the mission. Try again.")
	end)
	return true
end

-- Ends a party whose members have travelled (S12).
function Party.dissolve(party: any)
	for _, uid in table.clone(party.members) do
		local e = Party.entries[uid]
		if e then
			e:SetAttribute("PartyId", nil)
			lock(e, false)
			if e:IsA("Player") then
				PartyState:FireClient(e, nil)
			end
		end
		Party.byUser[uid] = nil
		Party.entries[uid] = nil
	end
	table.clear(party.members)
	Party.list[party.id] = nil
	syncGate(nil, party.gate)
end

-- Invites (5.2) -----------------------------------------------------------

-- Whether `target` takes invites from `from` (Settings "Party invites").
local function acceptsFrom(target: Instance, from: Instance): boolean
	local prof = Save.of(target)
	local mode = prof and prof.data.social.partyInvites or "Friends"
	if mode == "Everyone" then
		return true
	elseif mode == "Nobody" then
		return false
	end
	local ok, yes = pcall(Services.Social.isFriend, uidOf(target), uidOf(from))
	return ok and yes == true
end

function Party.invite(party: any, from: Instance, target: Instance?): (boolean, string?, string?)
	if not target or target == from or target.Parent == nil then
		return false, "BAD_TARGET", "no such player"
	end
	if target:IsA("Player") and target:GetAttribute("Scene") ~= "Lobby" then
		return false, "BAD_TARGET", "not in the lobby"
	end
	if Party.of(target) then
		return false, "BAD_TARGET", "already in a party"
	end
	if not acceptsFrom(target, from) then
		return false, "BAD_TARGET", "invites off"
	end
	if #party.members >= P.size then
		return false, "PARTY_FULL"
	end
	local now = Clock.now()
	local tid = uidOf(target)
	local key = uidOf(from) .. ":" .. tid -- per sender, so a new party does not reset it (review M7)
	if Party.inviteSent[key] and now - Party.inviteSent[key] < P.inviteEvery then
		return false, "RATE", "invite repeat"
	end
	local open = 0
	for _, exp in party.invites do
		if exp > now then
			open += 1
		end
	end
	if open >= P.openInvites then
		return false, "RATE", "too many open invites"
	end
	Party.inviteSent[key] = now
	party.invites[tid] = now + P.inviteSeconds
	local diff = Difficulties.get(party.difficulty) or Difficulties.byId.normal
	if target:IsA("Player") then
		PartyInvited:FireClient(target, party.id, nameOf(from), islandName(party), if party.mode == "endless" then Strings["endless.name"] else diff.name, party.invites[tid])
	else
		target:SetAttribute("Invited", party.id)
	end
	return true
end

function Party.answer(e: Instance, partyId: string, accept: boolean): (boolean, string?)
	local party = Party.list[partyId]
	local uid = uidOf(e)
	local exp = party and party.invites[uid]
	if not exp or exp < Clock.now() then
		return false, "NO_INVITE"
	end
	party.invites[uid] = nil
	if not e:IsA("Player") then
		e:SetAttribute("Invited", nil)
	end
	if not accept then
		return true
	end
	if party.state ~= "Forming" then
		return false, "BAD_STATE"
	end
	if #party.members >= P.size then
		return false, "PARTY_FULL"
	end
	return Party.join(party, e, true)
end

-- Idle leader (5.1): everyone ready and the leader does nothing for 60 s. Called by Zones' tick.
function Party.tick()
	local now = Clock.now()
	for _, party in Party.list do
		if party.state == "Forming" and #party.members >= 2 then
			local allReady = true
			local firstReady = nil
			for _, uid in party.members do
				if uid ~= party.leader then
					if party.ready[uid] then
						firstReady = firstReady or uid
					else
						allReady = false
					end
				end
			end
			if not allReady then
				party.allReadySince = nil
			elseif party.allReadySince == nil then
				party.allReadySince = now
			end
			local since = math.max(party.leaderActed or 0, party.allReadySince or now)
			if allReady and firstReady and now - since >= P.idleLeaderSeconds then
				local old = party.leader
				party.leader = firstReady
				party.ready[firstReady] = nil
				party.ready[old] = true
				party.leaderActed = now
				party.allReadySince = nil
				local lead = entryOf(firstReady)
				toast(party, "team", string.format(Strings["party.leaderPassed"], if lead then nameOf(lead) else "Someone"))
				changed(party)
			end
		end
	end
end

function Party.forget(e: Instance)
	Party.leave(e, "gone")
	local uid = uidOf(e)
	Party.cooldown[uid] = nil
	Party.arrivals[uid], Party.lastArrival[uid] = nil, nil
	for _, party in Party.list do
		party.invites[uid] = nil
	end
	if Party.entries[uid] == e then
		Party.entries[uid] = nil
	end
	-- Review M7: drop the invite rate keys this user sent or received.
	local tag = tostring(uid)
	for key in table.clone(Party.inviteSent) do
		local a, b = string.match(key, "^(-?%d+):(-?%d+)$")
		if a == tag or b == tag then
			Party.inviteSent[key] = nil
		end
	end
end

-- A member lights a boost: the party's Mission screens show it at once.
table.insert(Boosts.onLit, function(_profile: any, _id: string, entry: Instance)
	local party = Party.of(entry)
	if party then
		Party.send(party)
	end
end)

return Party
