-- LoadoutSet (m5-spec 7.3, 11.1): the whole 5 slot squad in one request. Guard checks rate,
-- argument count and a loaded profile; this checks the scene, the shape, the party state and
-- Q1 to Q4. On success: write, sync, and refresh the party's Mission screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = script.Parent.Parent.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Quests = require(Core.Quests)
local Squad = require(ReplicatedStorage.Shared.Squad)
local Party = require(script.Parent.Party)

local Loadout = {}

local LOCKED = { Departing = true, Traveling = true }

function Loadout.set(e: Instance, slots: any)
	if e:GetAttribute("Scene") ~= nil and e:GetAttribute("Scene") ~= "Lobby" then
		return false, "BAD_STATE", `scene {e:GetAttribute("Scene")}`
	end
	if not Squad.shape(slots) then
		return false, "BAD_ARGS", "slots shape"
	end
	local party = Party.of(e)
	if party and LOCKED[party.state] then
		return false, "BAD_STATE", `party {party.state}`
	end
	local prof = Save.of(e)
	if not prof then
		return false, "NO_PROFILE"
	end
	if prof.releaseQueued or prof.lost or Save.main.closing then
		return false, "BAD_STATE", "profile releasing" -- would not be saved (review L2)
	end
	local ok, code = Squad.validate(slots, prof.data.units.owned)
	if not ok then
		return false, code, table.concat(slots, ",")
	end
	prof.data.loadout.slots = table.clone(slots)
	Save.main:touch(prof)
	for _, uid in slots do
		local u = uid ~= "" and prof.data.units.owned[uid]
		if u and not table.find(Squad.STARTERS, u.id) then
			Quests.bump(e, "squad_new", 1)
			break
		end
	end
	if party then
		Party.send(party)
	end
	-- Spec 11.1: the saved slots come back, so the panel draws the reply, not a stale sync.
	return true, nil, nil, nil, { slots = table.clone(prof.data.loadout.slots) }
end

Loadout.handler = Guard.wrap("LoadoutSet", { args = { "table" }, member = false, profile = true }, Loadout.set)

return Loadout
