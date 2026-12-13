-- Which badges a profile has earned (m7-spec 9.5), asked for once per server. Ids live in
-- Shared/Products and are 0 until the owner makes the badges.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Units = require(ReplicatedStorage.Shared.Units)
local Core = script.Parent
local Services = require(Core.Services)
local Save = require(Core.Save)

local Badges = {}

local function fullRoster(data: any): boolean
	local have = {}
	for _, x in data.units.owned do
		have[x.id] = true
	end
	for _, u in Units.list do
		if not have[u.id] then
			return false
		end
	end
	return true
end

-- The keys this profile has earned. first_win: any win. map2, map3: a win on that map. hard,
-- nightfall: a win on that difficulty. summit: Nightfall on the last map. oath: one Oath renewed.
function Badges.due(data: any): { string }
	local won: { [string]: boolean } = {}
	for mapId, rows in data.progress.maps do
		for diff, row in rows do
			if type(row) == "table" and (row.wins or 0) > 0 then
				won.any, won[mapId], won[diff], won[`{mapId}/{diff}`] = true, true, true, true
			end
		end
	end
	local out = {}
	local function add(key: string, yes: boolean?)
		if yes then
			table.insert(out, key)
		end
	end
	add("first_win", won.any)
	add("map2", won.bamboo_marsh)
	add("map3", won.ember_pass)
	add("hard", won.hard)
	add("nightfall", won.nightfall)
	add("summit", won["ember_pass/nightfall"])
	add("oath", (data.clan.prestige or 0) >= 1)
	add("full_roster", fullRoster(data))
	return out
end

local asked: { [Instance]: { [string]: boolean } } = setmetatable({}, { __mode = "k" }) :: any

function Badges.check(e: Instance)
	local prof = Save.of(e)
	if not prof then
		return
	end
	asked[e] = asked[e] or {}
	for _, key in Badges.due(prof.data) do
		if not asked[e][key] then
			asked[e][key] = true
			Services.Badges.award(e, key)
		end
	end
end

local started = false
function Badges.start()
	if started then
		return
	end
	started = true
	local function follow(p: Player)
		local function look()
			Badges.check(p)
		end
		-- Save:touch moves these: a load, a recruit call (koban) and an Oath (level back to 1).
		for _, name in { "ProfileReady", "ClanLevel", "Koban" } do
			p:GetAttributeChangedSignal(name):Connect(look)
		end
		look()
	end
	Players.PlayerAdded:Connect(follow)
	for _, p in Players:GetPlayers() do
		follow(p)
	end
end

return Badges
