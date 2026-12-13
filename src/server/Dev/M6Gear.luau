-- M6 gear in a match (m6-spec 13.5 F14, F15). The unit is placed through the real PlaceUnit
-- handler, so the gear comes from the player's own profile. The ghost ring and the manage panel
-- are captures (F14): place with `forge demo` gear, pick the card, tap the unit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Core = Server.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Schema = require(Core.Profile.Schema)
local Collection = require(Core.Collection)
local Match = Server.Match
local Debug = require(Match.Debug)
local Towers = require(Match.Towers)
local Enemies = require(Match.Enemies)
local Progression = require(Match.Progression)
local LobbyRemotes = require(Server.Lobby.Remotes)
local ForgeServer = require(Server.Lobby.Forge)
local Units = require(ReplicatedStorage.Shared.Units)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}

function checks.m6gear()
	local out = {}
	local A = Checks.api
	local p = assert(Checks.player(), "no player")
	local prof = assert(Save.of(p), "no profile")
	local saved = Schema.copy(prof.data)

	local d = prof.data
	d.items = { stacks = {}, gear = {}, nextUid = 1 }
	for _, x in d.units.owned do
		x.gear = nil
	end
	local kaen = Collection.find(d, "kaen") or Collection.grant(d, "kaen").uid
	d.units.owned[kaen].level, d.units.owned[kaen].stars = 1, 0
	local blade = ForgeServer.give(d, "cinder_blade", 5)
	local charm = ForgeServer.give(d, "ember_charm", 5)
	d.units.owned[kaen].gear = { weapon = blade, charm = charm }
	d.loadout.slots = { kaen, "", "", "", "" }
	Save.main:touch(prof)

	A.scene("Match")
	A.newMatch()
	Progression.sendLoadout(p)
	local payload = Progression.lastLoadout[p.UserId]
	A.coins(5000)
	local spot = H.spots(H.LANE3)[1]
	local placed = A.place(spot.X, spot.Z, 0, "kaen")
	local t = placed.ok and H.towerFor(placed.id)
	if not t then
		table.insert(out, line(false, "m6gear/F14 place", `{placed.code} {placed.reason}`))
	else
		local range = Units.get("kaen").levels[1].range + t.gearRange
		-- A neutral dummy 17 studs away: inside 18, outside Kaen's own 16.
		local dummy = A.dummy("gaki", "Earth", 100000, t.pos.X + 17, t.pos.Z)
		local hits = H.watchHits(function(h)
			H.waitFor(function()
				return #h > 0
			end, H.realTime(6))
		end)
		local first = hits[1] and hits[1].amount
		local model = t.model
		table.insert(out, line(first == 23 and math.abs(range - 18) < 1e-9, "m6gear/F14 damage and range",
			`hit {first} (23), range {range} (18), 17 studs away`))
		local slot = payload and payload[1]
		table.insert(out, line(slot and slot.gear and math.abs(slot.gear.range - 2) < 1e-9 and math.abs(slot.gear.damage - 0.15) < 1e-9
			and model:GetAttribute("OwnerGear") == "cinder_blade:5,ember_charm:5" and model:FindFirstChild("GearCharm") ~= nil,
			"m6gear/F14 payload and looks", `payload range {slot and slot.gear and slot.gear.range}, tag {model:GetAttribute("OwnerGear")}, charm part {model:FindFirstChild("GearCharm") ~= nil}`))
		Enemies.remove(dummy)
		A.newMatch()
	end

	-- F15: no forge in a match. On a Match build the remotes do not exist; on Dev, BAD_STATE.
	Guard.refill(p)
	local ok, code = LobbyRemotes.handlers.ForgeCraft(p, "iron_kunai")
	Guard.refill(p)
	local okE, codeE = LobbyRemotes.handlers.GearEquip(p, kaen, "weapon", "")
	table.insert(out, line(not ok and code == "BAD_STATE" and not okE and codeE == "BAD_STATE", "m6gear/F15 lobby only", `craft {code}, equip {codeE}`))

	A.scene("Lobby")
	prof.data = saved
	Save.main:touch(prof)
	Progression.sendLoadout(p)
	A.scene("Match") -- won and lost run next and expect a match
	return out
end

return { api = api, checks = checks, order = { "m6gear" } }
