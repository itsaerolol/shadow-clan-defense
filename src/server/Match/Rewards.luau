-- The team-wide part of the match reward (m7-spec 10.6, 10.7): boosts and the Patron's Blessing.
-- This is the only file under Match/ that reads the market modules (fair play FP2). Nothing here
-- touches a value inside the match: it only says which reward bonuses the team earned.
--   A boost counts if it was lit for any teammate when wave 1 started or when the match ended.
--   The Blessing counts if a Patron was on the team at wave 1 or at the end. One Patron counts.
-- The Patron answer is asked again at every wave start, so the end check is at most one wave old
-- and never yields inside the grant.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoostData = require(ReplicatedStorage.Shared.Boosts)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Core = script.Parent.Parent.Core
local Boosts = require(Core.Boosts)
local Passes = require(Core.Market.Passes)
local Save = require(Core.Save)
local Roster = require(script.Parent.Roster)

local MatchRewards = {}

-- The Blessing's share, from the catalog row (one value for clan XP and unit XP).
local PATRON = 0
for _, e in Shop.byKey.patron.effects do
	if e.kind == "reward_bonus" and e.field == "clanXp" then
		PATRON = e.value
	end
end
MatchRewards.PATRON = PATRON

local start = { boosts = {} :: { [string]: boolean }, patron = false, taken = false }
MatchRewards.start = start

local function anyPatron(entries: { Instance }): boolean
	for _, e in entries do
		local prof = Save.of(e)
		if prof and Passes.has(prof.data, "patron") then
			return true
		end
	end
	return false
end

function MatchRewards.reset()
	table.clear(start.boosts)
	start.patron = false
	start.taken = false
end

-- Wave 1 started: what the team had lit, and whether a Patron is here.
function MatchRewards.waveOne()
	start.boosts = Boosts.litOn(Roster.list)
	start.patron = anyPatron(Roster.list)
	start.taken = true
end

-- Every wave start: the pass answers again, off the grant's frame.
function MatchRewards.refreshPasses()
	for _, e in Roster.list do
		if e:IsA("Player") then
			for _, key in { "patron", "koban_2x", "speed_2x" } do
				task.spawn(Passes.check, e, key)
			end
		end
	end
end

-- Does this profile's match reward pay double koban (the 2x Koban pass)? The last known answer.
function MatchRewards.kobanDouble(data: any): boolean
	return Passes.has(data, "koban_2x")
end

-- { bell, drum, wind, patron } for this match's reward: the start set joined with now.
function MatchRewards.teamBonus(): any
	local nowLit = Boosts.litOn(Roster.list)
	local out = { bell = 0, drum = 0, wind = 0, patron = 0 }
	for _, b in BoostData.list do
		if start.boosts[b.id] or nowLit[b.id] then
			for k, v in b.bonus do
				out[k] = v
			end
		end
	end
	if start.patron or anyPatron(Roster.list) then
		out.patron = PATRON
	end
	return out
end

-- In a match the team is the roster.
table.insert(Boosts.teamOf, function(entry: Instance): { Instance }
	return if Roster.has(entry) then Roster.list else {}
end)

return MatchRewards
