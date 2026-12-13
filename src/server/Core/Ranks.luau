-- The board write side (m7-spec 8.1, 8.2, 8.4). The profile is the truth and a board is a view
-- of it: a write sends the full value with SetAsync, never an increment. No remote carries a
-- score. progress.weekly = { week, honor }; progress.lb = the last value sent per board, plus
-- honorWeek. Reading is Lobby/RanksBoard.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Orders = require(Shared.Orders)
local Boards = require(Shared.Ranks)
local Block = require(Shared.RanksBlock)
local Services = require(script.Parent.Services)
local Save = require(script.Parent.Save)

local Ranks = {}
Ranks.testBlock = {} :: { [number]: boolean } -- Studio checks add ids here

local studio = RunService:IsStudio()
local held: { [number]: boolean } = {} -- [userId] = their last match here was tainted
local lastWrite: { [string]: number } = {} -- ["userId:board"] = clock
local writing: { [string]: boolean } = {}
local waiting: { [string]: boolean } = {}
local flagged: { [string]: boolean } = {}

function Ranks.week(now: number?): number
	return Orders.week(Orders.day(now or Services.Clock.now()))
end

function Ranks.store(boardId: string, week: number?): string
	return Boards.store(boardId, week or Ranks.week(), studio)
end

function Ranks.blocked(userId: number): boolean
	return Block[userId] == true or Ranks.testBlock[userId] == true
end

-- What a board should hold for this profile now.
function Ranks.value(data: any, boardId: string, week: number): number
	if boardId == "honor" then
		local w = data.progress.weekly
		return if w.week == week then w.honor else 0
	elseif boardId == "renown" then
		return data.clan.totalXp or 0
	elseif boardId == "endless" then
		return data.progress.endless.best
	end
	local n = 0
	for _, map in data.progress.maps do
		n += (map.nightfall and map.nightfall.wins) or 0
	end
	return n
end

-- Honor for a win, from Rewards.afterMatch: behind the match ledger, so it counts once. A loss,
-- a player who placed nothing and a tainted match add nothing.
function Ranks.afterMatch(data: any, info: any, result: any)
	if info.userId then
		held[info.userId] = info.tainted or nil
	end
	if info.tainted or not result.won or not info.placed or next(info.placed) == nil then
		return
	end
	local week = Ranks.week(info.now)
	local w = data.progress.weekly
	if w.week ~= week then
		w.week, w.honor = week, 0
	end
	w.honor += math.min(Boards.HONOR_MATCH_MAX, Boards.honor(result.mapId, result.difficultyId))
end

local function flag(profile: any, boardId: string, value: number)
	profile.data.flags.lbReview = true
	Save.main:touch(profile)
	local key = `{profile.userId}:{boardId}`
	if not flagged[key] then
		flagged[key] = true
		warn(`[ranks] user {profile.userId} {boardId} = {value} is past its bound, not written`)
		local entry = profile.entry or profile.userId
		pcall(function()
			-- Core/Telemetry (S21) is the one caller of analytics once it is in the build (A367).
			local telemetry = script.Parent:FindFirstChild("Telemetry")
			if telemetry then
				local mod: any = require(telemetry)
				mod.custom(entry, "rank_bound", 1, { boardId })
			else
				Services.Analytics.custom(entry, "rank_bound", 1, { boardId })
			end
		end)
	end
end

local function here(profile: any): boolean
	return not profile.released and not profile.lost and Save.main ~= nil and Save.main.profiles[profile.userId] == profile
end

-- Tries again once, after `wait` seconds.
local function later(profile: any, key: string, wait: number)
	if waiting[key] then
		return
	end
	waiting[key] = true
	task.delay(wait, function()
		waiting[key] = nil
		if here(profile) then
			Ranks.sync(profile)
		end
	end)
end

local function write(profile: any, boardId: string, value: number, week: number)
	local key = `{profile.userId}:{boardId}`
	if writing[key] then
		later(profile, key, Boards.WRITE_EVERY)
		return
	end
	writing[key] = true
	lastWrite[key] = Services.Clock.clock()
	task.spawn(function()
		local ok, err = pcall(Services.Ordered.set, Ranks.store(boardId, week), Boards.key(profile.userId), value)
		writing[key] = nil
		if not ok then
			warn(`[ranks] {key} write failed: {err}`)
			if here(profile) then
				later(profile, key, Boards.WRITE_EVERY)
			end
			return
		end
		if here(profile) then
			local lb = profile.data.progress.lb
			lb[boardId] = value
			if boardId == "honor" then
				lb.honorWeek = week
			end
			Save.main:touch(profile)
		end
	end)
end

-- Writes every board whose value changed since the last write, at most one per board per
-- WRITE_EVERY seconds unless `flush`. Never yields the caller and never errors into it.
function Ranks.sync(profile: any, flush: boolean?)
	local uid = profile.userId
	if held[uid] or Ranks.blocked(uid) then
		return
	end
	local data = profile.data
	local week = Ranks.week()
	for _, board in Boards.BOARDS do
		local value = Ranks.value(data, board.id, week)
		local sent = data.progress.lb[board.id]
		if board.id == "honor" and data.progress.lb.honorWeek ~= week then
			sent = nil
		end
		if value == 0 or value == sent then
			continue
		end
		if not Boards.inBounds(board.id, value, data.progress.stats, data.clan.totalXp or 0) then
			flag(profile, board.id, value)
			continue
		end
		local key = `{uid}:{board.id}`
		local wait = if lastWrite[key] then lastWrite[key] + Boards.WRITE_EVERY - Services.Clock.clock() else 0
		if wait > 0 and not flush then
			later(profile, key, wait)
		else
			write(profile, board.id, value, week)
		end
	end
end

-- A profile loaded in the lobby: a blocked id loses its keys (8.4), anyone else is brought up to date.
function Ranks.load(profile: any)
	local uid = profile.userId
	held[uid] = nil
	if not Ranks.blocked(uid) then
		Ranks.sync(profile)
		return
	end
	table.clear(profile.data.progress.lb)
	Save.main:touch(profile)
	task.spawn(function()
		for _, board in Boards.BOARDS do
			local ok, err = pcall(Services.Ordered.remove, Ranks.store(board.id), Boards.key(uid))
			if not ok then
				warn(`[ranks] {uid} {board.id} remove failed: {err}`)
			end
		end
	end)
end

-- Studio checks: forget the write throttle.
function Ranks.reset()
	table.clear(lastWrite)
	table.clear(flagged)
	table.clear(held)
	table.clear(Ranks.testBlock)
end

-- A pending value is flushed on leave (8.2).
table.insert(Save.beforeRelease, function(profile)
	Ranks.sync(profile, true)
end)

return Ranks
