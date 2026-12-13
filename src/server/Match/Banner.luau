-- The War Banner (m7-spec 5): every player fights with the team's best Field Training, up to the
-- difficulty's ceiling. It gathers from each loaded profile until wave 1 starts, then it is fixed.
-- It never drops when a player leaves. A new match starts it again. The client only reads the
-- attributes: BannerSteel, BannerGates, BannerChest, BannerCeiling (absent: no ceiling) and
-- BannerFrom (JSON, [trackId] = the name that supplied it).
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Training = require(ReplicatedStorage.Shared.Training)
local Save = require(script.Parent.Parent.Core.Save)
local Economy = require(script.Parent.Economy)
local Gates = require(script.Parent.Gates)
local Roster = require(script.Parent.Roster)
local Towers = require(script.Parent.Towers)
local Waves = require(script.Parent.Waves)

local Banner = {}

local best = {} :: { [string]: number } -- uncapped team best per Field track
local from = {} :: { [string]: string }
local locked = false

-- Writes the capped ranks to the attributes and to the three places that use them (5.4).
function Banner.publish()
	local diff = workspace:GetAttribute("Difficulty") or "normal"
	local rank = {}
	for _, id in Training.FIELD do
		rank[id] = Training.ceil(best[id] or 0, diff)
		workspace:SetAttribute("Banner" .. string.upper(string.sub(id, 1, 1)) .. string.sub(id, 2), rank[id])
	end
	workspace:SetAttribute("BannerCeiling", Training.CEILING[diff])
	workspace:SetAttribute("BannerFrom", HttpService:JSONEncode(from))
	Towers.steel = Training.PER_RANK * rank.steel
	Gates.applyBanner(1 + Training.PER_RANK * rank.gates)
	Economy.setChest(rank.chest)
end

-- Takes in the ranks of everyone on the roster. Nothing after wave 1.
function Banner.refresh()
	if locked then
		return
	end
	for _, e in Roster.list do
		local prof = Save.of(e)
		if prof then
			for _, id in Training.FIELD do
				local r = prof.data.upgrades[id] or 0
				if r > (best[id] or 0) then
					best[id], from[id] = r, Roster.name(e)
				end
			end
		end
	end
	Banner.publish()
end

function Banner.reset()
	table.clear(best)
	table.clear(from)
	locked = false
	Banner.refresh()
end

function Banner.lock()
	Banner.refresh()
	locked = true
end

-- A profile lands a moment after its player or bot does.
local function watch(e: Instance)
	e:GetAttributeChangedSignal("ProfileReady"):Connect(function()
		if e:GetAttribute("ProfileReady") and Roster.has(e) then
			Banner.refresh()
		end
	end)
end

function Banner.start()
	local prevAdded = Roster.onAdded
	Roster.onAdded = function(e)
		prevAdded(e)
		watch(e)
		Banner.refresh()
	end
	local prevReset = Waves.onReset
	Waves.onReset = function()
		prevReset()
		Banner.reset()
	end
	local prevWave = Waves.onWaveStart
	Waves.onWaveStart = function(w)
		if w == 1 then
			Banner.lock()
		end
		prevWave(w)
	end
	-- The ticket settles the difficulty while the team gathers: the ceiling follows it.
	workspace:GetAttributeChangedSignal("Difficulty"):Connect(Banner.publish)
	for _, e in Roster.list do
		watch(e)
	end
	Banner.refresh()
end

return Banner
