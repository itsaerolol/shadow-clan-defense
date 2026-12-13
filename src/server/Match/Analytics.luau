-- The match moments of m7-spec 15: the `match` funnel, the waves, progression, the banner and
-- the reward's economy. It wraps the match's hooks, so it starts after Progression and Arrival.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Training = require(ReplicatedStorage.Shared.Training)
local Server = script.Parent.Parent
local Core = Server.Core
local Telemetry = require(Core.Telemetry)
local Save = require(Core.Save)
local Roster = require(script.Parent.Roster)
local Waves = require(script.Parent.Waves)
local Enemies = require(script.Parent.Enemies)
local Progression = require(script.Parent.Progression)
local Arrival = require(script.Parent.Arrival)

local Analytics = {}

local ticketMatch: { ticket: string, match: string }? = nil -- the first match of a ticket
local arrived: { [number]: boolean } = {}
local cleared, lord = false, false

local function matchId(): string
	return workspace:GetAttribute("MatchId") or ""
end

-- The funnel's session: the ticket's id for its first match (depart used it), else the match id.
local function session(): string
	local t, id = Arrival.ticket, matchId()
	if t and (not ticketMatch or ticketMatch.ticket ~= t.id) then
		ticketMatch = { ticket = t.id, match = id }
	end
	return if ticketMatch and ticketMatch.match == id then ticketMatch.ticket else id
end

local function path(): string
	local mode = workspace:GetAttribute("Mode")
	return `{workspace:GetAttribute("MapId")}_{if mode == "endless" then mode else workspace:GetAttribute("Difficulty")}`
end

local function arrive(e: Instance)
	local uid = Save.userIdOf(e)
	if Save.of(e) and not arrived[uid] then
		arrived[uid] = true
		Telemetry.funnel(e, "match", session(), "arrive")
	end
end

local function each(fn: (Instance) -> ())
	for _, e in Roster.list do
		fn(e)
	end
end

local function banner()
	local team = {}
	each(function(e)
		local prof = Save.of(e)
		if prof then
			table.insert(team, { name = e.Name, upgrades = prof.data.upgrades or {} })
		end
	end)
	local diff = workspace:GetAttribute("Difficulty")
	local b = Training.banner(team, diff)
	each(function(e)
		Telemetry.custom(e, "banner_set", b.steel, { diff, #team })
	end)
end

local function waveStarted(w: number)
	each(function(e)
		arrive(e)
		if w == 1 then
			-- AGAIN changes no player attribute, so a replay is counted here.
			local prof = Save.of(e)
			if prof and (prof.data.progress.stats.matches or 0) >= 1 then
				Telemetry.step(e, "second_match")
			end
			Telemetry.funnel(e, "match", session(), "wave1")
			Telemetry.progression(e, path(), "Start", 1)
		end
		if w == workspace:GetAttribute("WaveMax") then
			Telemetry.funnel(e, "match", session(), "final_wave")
		end
	end)
	if w == 1 then
		banner()
	end
end

-- One player's reward has been written (a result, or an early leave).
local function rewarded(e: Instance, result: any, won: boolean)
	local prof = Save.of(e)
	if not prof then
		return
	end
	local data = prof.data
	local stipend = result.clan.stipend or 0
	Telemetry.economy(e, "koban", result.koban, data.wallet.koban - stipend, "Gameplay", "match")
	Telemetry.economy(e, "koban", stipend, data.wallet.koban, "Gameplay", "level_up")
	Telemetry.economy(e, "iron", result.mats.iron or 0, data.items.stacks.iron or 0, "Gameplay", "match")
	local state = Waves.state()
	if state == "Won" or state == "Lost" then
		Telemetry.step(e, "first_match_end")
	end
	if won then
		Telemetry.step(e, "first_win")
		Telemetry.progression(e, path(), "Complete", Waves.cleared)
		Telemetry.funnel(e, "match", session(), "won")
	else
		Telemetry.progression(e, path(), "Fail", Waves.cleared + 1)
	end
end

local started = false
function Analytics.start()
	if started then
		return
	end
	started = true
	local reset = Waves.onReset
	Waves.onReset = function()
		reset()
		table.clear(arrived)
		cleared, lord = false, false
	end
	local wave = Waves.onWaveStart
	Waves.onWaveStart = function(w: number)
		wave(w)
		waveStarted(w)
	end
	local changed = Waves.onStateChanged
	Waves.onStateChanged = function(s: string)
		changed(s)
		if not cleared and Waves.cleared >= 1 then
			cleared = true
			each(function(e)
				Telemetry.step(e, "wave1_clear")
			end)
		end
	end
	local death = Enemies.onDeath
	Enemies.onDeath = function(enemy: any)
		death(enemy)
		if enemy.boss and not lord then
			lord = true
			each(function(e)
				Telemetry.funnel(e, "match", session(), "first_lord_down")
			end)
		end
	end
	local grant = Progression.grant
	Progression.grant = function(e: Instance, won: boolean, playtime: number?)
		local result, why = grant(e, won, playtime)
		if result then
			local ok, err = pcall(rewarded, e, result, won)
			if not ok then
				warn(`[analytics] reward: {err}`)
			end
		end
		return result, why
	end
	local function follow(p: Player)
		p:GetAttributeChangedSignal("ProfileReady"):Connect(function()
			if p:GetAttribute("ProfileReady") and p:GetAttribute("Scene") == "Match" then
				arrive(p)
			end
		end)
	end
	Players.PlayerAdded:Connect(follow)
	for _, p in Players:GetPlayers() do
		follow(p)
	end
end

return Analytics
