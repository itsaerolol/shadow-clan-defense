-- Lobby scene start (m4-spec 3.4, 4): builds Crow Pine Hold and puts every player whose Scene is
-- Lobby on a spawn point. The party (S8) and travel (S12) plug in here.
local Players = game:GetService("Players")

local Core = script.Parent.Parent.Core
local Scene = require(Core.Scene)
local World = require(script.Parent.World)
local Party = require(script.Parent.Party)
local Zones = require(script.Parent.Zones)
local LobbyRemotes = require(script.Parent.Remotes)

local Lobby = {}
World.build()

local slot = 0
function Lobby.toSpawn(p: Player)
	local char = p.Character
	if not char then
		return
	end
	slot = slot % 4 + 1
	char:PivotTo(World.spawnCFrame(slot))
end

local function watch(p: Player)
	p.CharacterAdded:Connect(function(char)
		if Scene.get(p) == "Lobby" then
			-- After the default spawn has placed the character.
			char:WaitForChild("HumanoidRootPart", 5)
			task.defer(Lobby.toSpawn, p)
		end
	end)
	if p.Character and Scene.get(p) == "Lobby" then
		Lobby.toSpawn(p)
	end
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do
	watch(p)
end
Scene.changed:Connect(function(p: Instance, scene: string)
	if scene == "Lobby" and p:IsA("Player") then
		Lobby.toSpawn(p)
	elseif scene ~= "Lobby" then
		Party.forget(p)
	end
end)

-- Parties (S8): the gate zones, the remotes, cleanup on leave.
Lobby.Party = Party
Lobby.Zones = Zones
Lobby.Remotes = LobbyRemotes
LobbyRemotes.start()
require(script.Parent.Orders).start() -- M7: today's Orders on load
require(script.Parent.RanksBoard).start() -- M7: the WORLD reads and the board write on load
require(Core.Policy).start() -- M5 (m5-spec 6.8): cached, not acted on
require(Core.Market.Catalog).start() -- M7 Market: MarketGet, ShopIntent, DevPurchase (Studio mock)
-- M7 boosts (m7-spec 10.6): in the lobby the team is the party.
table.insert(require(Core.Boosts).teamOf, function(e: Instance): { Instance }
	local party = Party.of(e)
	local out = {}
	if party then
		for _, uid in party.members do
			local m = Party.entryOf(uid)
			if m then
				table.insert(out, m)
			end
		end
	end
	return out
end)
Zones.start()

-- Travel (S12, m4-spec 9): START takes the party to the match; arrivals back are welcomed.
local Travel = require(Core.Travel)
local Welcome = require(script.Parent.Welcome)
Party.travel = function(party: any): (boolean, string?)
	local entries = {}
	for _, uid in party.members do
		local e = Party.entries[uid]
		if e and e.Parent then
			table.insert(entries, e)
		end
	end
	return Travel.toMatch({
		party = party.id,
		map = party.map,
		island = party.island,
		diff = party.difficulty,
		mode = party.mode,
		leader = party.leader,
		entries = entries,
		-- Review M9: members who left or dropped while Traveling are not in the ticket or the trip,
		-- and the ticket names the leader as of now.
		refresh = function(): ({ Instance }, number)
			local now = {}
			for _, uid in party.members do
				local e = Party.entries[uid]
				if e and e.Parent then
					table.insert(now, e)
				end
			end
			return now, party.leader
		end,
		onDepart = function()
			Party.dissolve(party)
		end,
	})
end
Party.available = function(): (boolean, string?)
	if not Party.travel then
		return false, nil
	end
	return Travel.available()
end
Travel.hooks.arriveLobby = Welcome.arrive
-- Escape in the lobby (review M6): the curtain comes off; a party stuck Traveling lets them go.
local escapeBase = Travel.hooks.escape
Travel.hooks.escape = function(p: Player)
	if p:GetAttribute("Scene") ~= "Lobby" then
		return escapeBase(p)
	end
	Travel.curtain({ p }, false)
	local party = Party.of(p)
	if party and party.state == "Traveling" then
		Party.leave(p, "escape")
	end
end
Lobby.Welcome = Welcome
require(script.Parent.Rejoin).start() -- QL-1: Return to mission
require(script.Parent.Analytics).start() -- m7-spec 15
local Place = require(Core.Place)
if Place.role() == "Lobby" then
	task.spawn(require(Core.UnitTemplates).build) -- portraits for NINJAS and RECRUIT (M5)
	local Services = require(Core.Services)
	local function arrived(p: Player)
		local data = Services.JoinData.get(p)
		local hint = type(data) == "table" and (if data.TeleportData ~= nil then data.TeleportData else data) or nil
		if type(data) == "table" and type(data.LaunchData) == "string" and data.LaunchData ~= "" then
			Welcome.launch(p, data.LaunchData) -- INVITE FRIENDS (5.2)
		else
			Welcome.arrive(p, hint)
		end
	end
	Players.PlayerAdded:Connect(function(p)
		task.spawn(arrived, p)
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(arrived, p)
	end
end
Players.PlayerRemoving:Connect(function(p)
	Party.forget(p)
end)

return Lobby
