-- The match's lines on the team feed (m7-spec 11): the War Banner, friends, boosts already lit and
-- a Patron at wave 1; first clears and level ups at the results. Also the `Boosts` attribute the
-- HUD chip reads ("drum:29,wind:3", minutes left).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Core = script.Parent.Parent.Core
local Feed = require(Core.Feed)
local Save = require(Core.Save)
local Services = require(Core.Services)
local Roster = require(script.Parent.Roster)

local MatchFeed = {}

local FRIEND_PERCENT = 10 -- m4-spec 7.1
local CHIP_EVERY = 15 -- seconds between minute updates

local function members(): { Instance }
	return table.clone(Roster.list)
end

local function profiles(): { [number]: any }
	local out = {}
	for _, e in Roster.list do
		local p = Save.of(e)
		if p then
			out[Roster.userId(e)] = p
		end
	end
	return out
end

-- [boostId] = { userId, seconds left }: the teammate whose boost of this kind runs longest.
local function active(): { [string]: { userId: number, left: number } }
	local now = Services.Clock.now()
	local out = {}
	for uid, p in profiles() do
		for id, row in (p.data.shop and p.data.shop.boosts) or {} do
			local left = (row["until"] or 0) - now
			if Boosts.byId[id] and left > 0 and (not out[id] or left > out[id].left) then
				out[id] = { userId = uid, left = left }
			end
		end
	end
	return out
end

function MatchFeed.chip()
	local parts = {}
	local found = active()
	for _, b in Boosts.list do
		if found[b.id] then
			table.insert(parts, `{b.id}:{math.ceil(found[b.id].left / 60)}`)
		end
	end
	workspace:SetAttribute("Boosts", table.concat(parts, ","))
end

local function banner(first: number)
	local steel = workspace:GetAttribute("BannerSteel") or 0
	local gates = workspace:GetAttribute("BannerGates") or 0
	local chest = workspace:GetAttribute("BannerChest") or 0
	if steel + gates + chest > 0 then
		Feed.post("banner", first, { steel = steel, gates = gates, chest = chest, ceiling = workspace:GetAttribute("BannerCeiling") or 0 })
	end
end

-- Friend pairs, at most 3 lines. The lookups yield.
local function friends(ids: { number })
	local posted = 0
	for i = 1, #ids do
		for j = i + 1, #ids do
			local a, b = ids[i], ids[j]
			if posted >= 3 then
				return
			end
			if a > 0 and b > 0 then
				local ok, yes = pcall(Services.Social.isFriend, a, b)
				if ok and yes then
					posted += 1
					Feed.post("friends", a, { other = b, percent = FRIEND_PERCENT })
				end
			end
		end
	end
end

local function waveOne()
	local ids = {}
	for _, e in Roster.list do
		table.insert(ids, Roster.userId(e))
	end
	if #ids == 0 then
		return
	end
	banner(ids[1])
	for uid, p in profiles() do
		if p.data.shop and p.data.shop.passes and p.data.shop.passes.patron then
			Feed.post("patron", uid)
			break -- one Patron counts (10.7)
		end
	end
	for id, hit in active() do
		Feed.post("boost", hit.userId, { boost = id, minutes = math.ceil(hit.left / 60) })
	end
	MatchFeed.chip()
	task.spawn(friends, ids)
end

local clearSaid = false

-- Called by Progression after a player's grant.
function MatchFeed.granted(entry: Instance, result: any)
	local uid = Save.userIdOf(entry)
	if result.won and (result.firstClear or 0) > 0 and not clearSaid then
		clearSaid = true
		Feed.post("first_clear", uid, { map = result.island and result.island.id or result.mapId, difficulty = result.difficultyId })
	end
	if result.clan.levelAfter > result.clan.levelBefore then
		Feed.post("level", uid, { level = result.clan.levelAfter })
	end
end

function MatchFeed.start()
	Feed.start()
	require(Core.Wardrobe).start()
	Feed.teams.Match = function(_userId: number)
		return members(), "match"
	end
	Feed.inMatch = function(userId: number): boolean
		for _, e in Roster.list do
			if Roster.userId(e) == userId then
				return true
			end
		end
		return false
	end
	Feed.onBoost = MatchFeed.chip
	local Waves = require(script.Parent.Waves)
	local Progression = require(script.Parent.Progression)
	local prevReset = Waves.onReset
	Waves.onReset = function()
		prevReset()
		clearSaid = false
		Feed.clear()
		MatchFeed.chip()
	end
	local prevWave = Waves.onWaveStart
	Waves.onWaveStart = function(w)
		prevWave(w)
		if w == 1 then
			task.spawn(waveOne)
		end
	end
	Progression.onGranted = MatchFeed.granted
	task.spawn(function()
		while true do
			task.wait(CHIP_EVERY)
			MatchFeed.chip()
		end
	end)
end

return MatchFeed
