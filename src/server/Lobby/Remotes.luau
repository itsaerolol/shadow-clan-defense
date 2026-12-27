-- Lobby remotes (m4-spec 5.5). Every one goes through Core/Guard: C1 rate, C2 argument types,
-- C3 a loaded profile (NO_PROFILE). The handlers return ok, code, detail, text.
local Players = game:GetService("Players")

local Core = script.Parent.Parent.Core
local Guard = require(Core.Guard)
local Remotes = require(Core.Remotes)
local Party = require(script.Parent.Party)

local LobbyRemotes = {}
local W = function(name: string, args: { string }, fn)
	return Guard.wrap(name, { args = args, member = false, profile = true }, fn)
end

local function need(e: Instance): (any, string?)
	local party = Party.of(e)
	if not party then
		return nil, "NOT_IN_PARTY"
	end
	return party, nil
end

local function leader(e: Instance): (any, string?)
	local party, code = need(e)
	if not party then
		return nil, code
	end
	if party.leader ~= Guard.roster.userId(e) then
		return nil, "NOT_LEADER"
	end
	return party, nil
end

-- The entry for a user id in this lobby: a player in the Lobby scene or a Studio bot.
local function target(uid: number): Instance?
	local p = Players:GetPlayerByUserId(uid)
	if p then
		return p
	end
	return LobbyRemotes.botById and LobbyRemotes.botById(uid) or nil
end

local h = {}
h.PartyCreate = W("PartyCreate", {}, function(e)
	if Party.of(e) then
		return false, "IN_PARTY"
	end
	Party.create(e, nil)
	return true
end)
h.PartyLeave = W("PartyLeave", {}, function(e)
	local party, code = need(e)
	if not party then
		return false, code
	end
	if party.state == "Traveling" then
		return false, "BAD_STATE", "traveling"
	end
	Party.leave(e, "leave")
	return true
end)
h.PartySetMap = W("PartySetMap", { "string" }, function(e, mapId)
	local party, code = leader(e)
	if not party then
		return false, code
	end
	if party.state ~= "Forming" then
		return false, "BAD_STATE", party.state
	end
	local ok, c = Party.setMap(party, mapId)
	return ok, c, `map {mapId}`
end)
h.PartySetIsland = W("PartySetIsland", { "string64" }, function(e, islandId)
	local party, code = leader(e)
	if not party then
		return false, code
	end
	if party.state ~= "Forming" then
		return false, "BAD_STATE", party.state
	end
	local ok, c = Party.setIsland(party, islandId)
	return ok, c, `island {islandId}`
end)
h.PartySetDifficulty = W("PartySetDifficulty", { "string" }, function(e, id)
	local party, code = leader(e)
	if not party then
		return false, code
	end
	if party.state ~= "Forming" then
		return false, "BAD_STATE", party.state
	end
	local ok, c = Party.setDifficulty(party, id)
	return ok, c, `difficulty {id}`
end)
h.PartySetPrivacy = W("PartySetPrivacy", { "string" }, function(e, mode)
	local party, code = leader(e)
	if not party then
		return false, code
	end
	local ok, c = Party.setPrivacy(party, mode)
	return ok, c, `privacy {mode}`
end)
h.PartyReady = W("PartyReady", { "boolean" }, function(e, on)
	local party, code = need(e)
	if not party then
		return false, code
	end
	if party.state ~= "Forming" and party.state ~= "Departing" then
		return false, "BAD_STATE", party.state
	end
	Party.setReady(party, e, on)
	return true
end)
h.PartyStart = W("PartyStart", {}, function(e)
	local party, code = leader(e)
	if not party then
		return false, code
	end
	local ok, c, d, text = Party.start(party)
	return ok, c, d or (c and `state {party.state}`), text
end)
h.PartyInvite = W("PartyInvite", { "number" }, function(e, uid)
	local party, code = need(e)
	if not party then
		return false, code
	end
	if party.state ~= "Forming" then
		return false, "BAD_STATE", `state {party.state}` -- review M9, L7
	end
	return Party.invite(party, e, target(uid))
end)
h.PartyAnswer = W("PartyAnswer", { "string64", "boolean" }, function(e, partyId, accept)
	local ok, c = Party.answer(e, partyId, accept)
	return ok, c, `party {string.sub(partyId, 1, 8)}`
end)
h.PartyKick = W("PartyKick", { "number" }, function(e, uid)
	local party, code = leader(e)
	if not party then
		return false, code
	end
	if party.state ~= "Forming" then
		return false, "BAD_STATE", `state {party.state}` -- review M9, L7
	end
	if uid == party.leader or not table.find(party.members, uid) then
		return false, "BAD_TARGET", `user {uid}`
	end
	local t = Party.entryOf(uid)
	if t then
		Party.leave(t, "kick")
	end
	return true
end)
h.LoadoutSet = require(script.Parent.Loadout).handler -- M5 (m5-spec 7.3)
local RecruitServer = require(script.Parent.Recruit) -- M5 (m5-spec 6, 11)
h.RecruitGet = RecruitServer.getHandler
h.RecruitCall = RecruitServer.callHandler
h.RecruitChoose = RecruitServer.chooseHandler
local GateCalls = require(script.Parent.GateCalls) -- gate-system-spec 7.2
h.GateCallGet = GateCalls.getHandler
h.GateCall = GateCalls.callHandler
h.GateChoose = GateCalls.chooseHandler
local GateRack = require(script.Parent.GateRack)
h.GateRackSet = GateRack.setHandler
h.GateReinforce = GateRack.reinforceHandler
h.GatePostBuy = GateRack.postHandler
local ForgeServer = require(script.Parent.Forge) -- M6 (m6-spec 10.1)
h.ForgeGet = ForgeServer.getHandler
h.ForgeCraft = ForgeServer.craftHandler
h.ForgeTemper = ForgeServer.temperHandler
h.GearEquip = ForgeServer.equipHandler
local ClanServer = require(script.Parent.Clan) -- M7 (m7-spec 13.1)
h.ClanGet = ClanServer.getHandler
h.ClanNameSet = ClanServer.nameHandler
h.TrainBuy = ClanServer.trainHandler
h.ArtBuy = ClanServer.artHandler
h.OathRenew = ClanServer.oathHandler
local OrdersServer = require(script.Parent.Orders) -- M7 (m7-spec 13.1)
for name, fn in OrdersServer.handlers do
	h[name] = fn
end
local RanksBoard = require(script.Parent.RanksBoard)
for name, fn in RanksBoard.handlers do
	h[name] = fn
end
local LooksShop = require(script.Parent.LooksShop) -- M7 (m7-spec 13.1)
h.LooksBuy = LooksShop.buyHandler
h.LooksEquip = LooksShop.equipHandler
-- M7 team feed: in the lobby a team is the party.
local Feed = require(Core.Feed)
require(Core.Wardrobe).start()
Feed.teams.Lobby = function(userId: number)
	local e = Party.entryOf(userId)
	local party = e and Party.of(e)
	if not party then
		return if e then { e } else {}, `solo:{userId}`
	end
	local members = {}
	for _, uid in party.members do
		table.insert(members, Party.entryOf(uid))
	end
	return members, `party:{party.id}`
end
Feed.start()
LobbyRemotes.handlers = h

-- M5 to M7 remotes answer ok, code, text, data (m5-spec 11.1); the M4 ones keep ok, text.
local FULL = {
	LoadoutSet = true, RecruitGet = true, RecruitCall = true, RecruitChoose = true, ForgeGet = true, ForgeCraft = true,
	ForgeTemper = true, GearEquip = true, ClanGet = true, ClanNameSet = true, TrainBuy = true, ArtBuy = true,
	OathRenew = true, OrdersGet = true, GiftClaim = true, OrderClaim = true, OrderClaimAll = true,
	OrderReroll = true, InboxClaim = true, RanksGet = true, LooksBuy = true, LooksEquip = true,
	GateCallGet = true, GateCall = true, GateChoose = true, GateRackSet = true, GateReinforce = true, GatePostBuy = true,
}

function LobbyRemotes.start()
	for name, fn in h do
		Remotes.func(name).OnServerInvoke = function(p, ...)
			local ok, code, text, data = fn(p, ...)
			if FULL[name] then
				return ok, code, text, data
			end
			return ok, text
		end
	end
end

return LobbyRemotes
