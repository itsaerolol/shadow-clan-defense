-- Pre-battle (clan-map-spec 7.4): the screen between arrival and the field. Whoever arrives before
-- wave 1 is `Mustering`. The wave 1 timer is held from the end of the gather until the first
-- MusterDeploy, holdSeconds, or nobody is left mustering. MusterSwap changes the squad while
-- nothing can be placed yet; ExitToMap goes back to the Clan Map with nothing granted.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Squad = require(ReplicatedStorage.Shared.Squad)
local Core = script.Parent.Parent.Core
local Services = require(Core.Services)
local Guard = require(Core.Guard)
local Remotes = require(Core.Remotes)
local Save = require(Core.Save)
local Scene = require(Core.Scene)
local Quests = require(Core.Quests)
local Arrival = require(script.Parent.Arrival)
local Roster = require(script.Parent.Roster)
local Waves = require(script.Parent.Waves)
local Progression = require(script.Parent.Progression)

local M = Config.MUSTER
local Muster = {}
Muster.match = nil :: any -- the MatchId whose gather started the muster
Muster.deployed = setmetatable({}, { __mode = "k" }) :: any -- [entry] = true
Muster.handlers = {} :: { [string]: any } -- checks call them as the remotes would

local token = 0

local function present(): { Instance }
	local out = {}
	for _, e in Roster.list do
		if e:GetAttribute("Scene") == "Match" then
			table.insert(out, e)
		end
	end
	return out
end

local function anyMustering(): boolean
	for _, e in present() do
		if e:GetAttribute("Mustering") then
			return true
		end
	end
	return false
end

-- The wave 1 timer runs again. Players still on the screen keep it until wave 1.
local function release()
	token += 1
	Waves.muster = false
	workspace:SetAttribute("Muster", false)
	workspace:SetAttribute("MusterEnds", nil)
end

function Muster.clear()
	release()
	Muster.match = nil
	table.clear(Muster.deployed)
	for _, e in Roster.list do
		e:SetAttribute("Mustering", nil)
	end
end

-- Arrival.check: everyone who lands before wave 1 starts on the pre-battle screen. A late arrival
-- does not restart the hold.
function Muster.join(entry: Instance)
	if Waves.state() ~= "Vote" or Muster.deployed[entry] then
		return
	end
	if Arrival.gathering or Muster.match == workspace:GetAttribute("MatchId") then
		entry:SetAttribute("Mustering", true)
	end
end

-- The gather ended: hold wave 1.
function Muster.begin()
	if Waves.state() ~= "Vote" then
		return
	end
	Muster.match = workspace:GetAttribute("MatchId")
	for _, e in present() do
		if not Muster.deployed[e] then
			e:SetAttribute("Mustering", true)
		end
	end
	if next(Muster.deployed) then
		return -- someone deployed while the team gathered: no hold
	end
	token += 1
	local mine = token
	local ends = Services.Clock.now() + M.holdSeconds
	Waves.muster = true
	workspace:SetAttribute("MusterEnds", workspace:GetServerTimeNow() + M.holdSeconds)
	workspace:SetAttribute("Muster", true)
	task.spawn(function()
		while mine == token and Services.Clock.now() < ends and Waves.state() == "Vote" and anyMustering() do
			task.wait(0.1)
		end
		if mine == token then
			release()
		end
	end)
end

local function deploy(p: Instance)
	if not p:GetAttribute("Mustering") then
		return false, "BAD_STATE", "not mustering"
	end
	p:SetAttribute("Mustering", false)
	Muster.deployed[p] = true
	release()
	return true
end

local function swap(p: Instance, slot: number, uid: string)
	if not M.swap then
		return false, "BAD_STATE", "swap off"
	end
	if not p:GetAttribute("Mustering") then
		return false, "BAD_STATE", "not mustering"
	end
	if slot % 1 ~= 0 or slot < 1 or slot > Squad.SIZE then
		return false, "BAD_ARGS", `slot {slot}`
	end
	local prof = Save.of(p)
	if not prof then
		return false, "NO_PROFILE"
	end
	if prof.releaseQueued or prof.lost or Save.main.closing then
		return false, "BAD_STATE", "profile releasing"
	end
	local slots = {}
	for i = 1, Squad.SIZE do
		slots[i] = prof.data.loadout.slots[i] or ""
	end
	slots[slot] = uid
	local ok, code = Squad.validate(slots, prof.data.units.owned)
	if not ok then
		return false, code, `slot {slot} {uid}`
	end
	prof.data.loadout.slots = slots
	Save.main:touch(prof)
	local u = uid ~= "" and prof.data.units.owned[uid]
	if u and not table.find(Squad.STARTERS, u.id) then
		Quests.bump(p, "squad_new", 1) -- as LoadoutSet does
	end
	if p:IsA("Player") then
		Progression.sendLoadout(p :: Player)
	end
	return true, nil, nil, nil, { slots = table.clone(slots) }
end

local function exit(p: Instance)
	if not p:GetAttribute("Mustering") then
		return false, "BAD_STATE", "not mustering"
	end
	if Arrival.returning[p] then
		return false, "BAD_STATE", "already returning"
	end
	Arrival.returning[p] = true
	p:SetAttribute("Mustering", false)
	task.spawn(function()
		if Arrival.toLobby({ p }) == 0 then -- failed: they stay on the screen
			Arrival.returning[p] = nil
			p:SetAttribute("Mustering", true)
		end
	end)
	return true
end

function Muster.start()
	local vote = { Vote = true }
	Muster.handlers = {
		MusterDeploy = Guard.wrap("MusterDeploy", { args = {}, states = vote }, deploy),
		MusterSwap = Guard.wrap("MusterSwap", { args = { "number", "string64" }, states = vote, profile = true }, swap),
		ExitToMap = Guard.wrap("ExitToMap", { args = {}, states = vote }, exit),
	}
	for name, handler in Muster.handlers do
		Remotes.func(name).OnServerInvoke = function(p: Player, ...)
			local ok, code, text, data = handler(p, ...)
			if name == "MusterSwap" then
				return ok, code, text, data
			end
			return ok, text
		end
	end
	Arrival.onArrived = Muster.join
	Arrival.onGathered = Muster.begin
	-- A match reset outside an arrival (AGAIN, a Dev scene) has no pre-battle.
	local reset = Waves.onReset
	Waves.onReset = function()
		reset()
		if not Arrival.gathering then
			Muster.clear()
		end
	end
	-- Wave 1 drops anyone still on the screen into the field.
	workspace:GetAttributeChangedSignal("MatchState"):Connect(function()
		if workspace:GetAttribute("MatchState") ~= "Vote" then
			release()
			for _, e in Roster.list do
				if e:GetAttribute("Mustering") then
					e:SetAttribute("Mustering", false)
				end
			end
		end
	end)
	local function gone(e: Instance)
		Muster.deployed[e] = nil
		e:SetAttribute("Mustering", nil)
	end
	Scene.changed:Connect(function(e, scene)
		if scene ~= "Match" then
			gone(e)
		end
	end)
	Players.PlayerRemoving:Connect(gone)
end

return Muster
