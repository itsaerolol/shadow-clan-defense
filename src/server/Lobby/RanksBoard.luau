-- Reading the boards (m7-spec 8.3). Lobby only: a match server never reads one.
--   RanksGet(boardId, scope)  scope world | server | friends
--   data = { board, scope, week, at, rows = { { rank, userId, name, score, oaths } }, own = { rank?, score }? }
-- own is nil with no score; own.rank is nil outside the list (the panel shows "50+"). oaths is known for players in this
-- server and 0 for the rest: an ordered store holds one integer (A364).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = script.Parent.Parent.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Services = require(Core.Services)
local Quests = require(Core.Quests)
local Ranks = require(Core.Ranks)
local Boards = require(ReplicatedStorage.Shared.Ranks)

local Board = {}

local world: { [string]: any } = {} -- [boardId] = { week, at, rows }
local reading: { [string]: boolean } = {}
local friends: { [string]: any } = {} -- ["userId:board"] = { week, at, rows }
local lastAsk: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

local function namesOf(ids: { number }): { [number]: string }
	local ok, names = pcall(Services.Social.names, ids)
	if not ok then
		warn(`[ranks] names failed: {names}`)
		return {}
	end
	return names
end

local function oathsOf(userId: number): number
	local prof = Save.main and Save.main.profiles[userId]
	return prof and prof.data.clan.prestige or 0
end

-- Sorts { userId, score } rows, ranks them and fills names and oaths.
local function ranked(rows: { any }, names: { [number]: string }?): { any }
	table.sort(rows, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.userId < b.userId
	end)
	local ids = {}
	for _, row in rows do
		table.insert(ids, row.userId)
	end
	local got = names or namesOf(ids)
	for i, row in rows do
		row.rank = i
		row.name = got[row.userId] or row.name or `Player{row.userId}`
		row.oaths = oathsOf(row.userId)
	end
	return rows
end

-- One WORLD read of a board: the top 50, names once (8.3).
function Board.refresh(boardId: string)
	if reading[boardId] then
		return
	end
	reading[boardId] = true
	local week = Ranks.week()
	local ok, top = pcall(Services.Ordered.top, Ranks.store(boardId, week), Boards.TOP)
	if ok then
		local rows = {}
		for _, entry in top do
			local uid = tonumber(string.match(entry.key, "^u(-?%d+)$"))
			if uid and not Ranks.blocked(uid) then
				table.insert(rows, { userId = uid, score = entry.value })
			end
		end
		world[boardId] = { week = week, at = Services.Clock.now(), rows = ranked(rows) }
	else
		warn(`[ranks] {boardId} read failed: {top}`)
	end
	reading[boardId] = false
end

local function worldRows(boardId: string, week: number): { any }
	local c = world[boardId]
	if not c or (boardId == "honor" and c.week ~= week) then
		Board.refresh(boardId)
		c = world[boardId]
	end
	-- A board whose first read is still out, or a new week that could not be read, is empty.
	if not c or (boardId == "honor" and c.week ~= week) then
		return {}
	end
	local rows = {}
	for _, row in c.rows do
		if not Ranks.blocked(row.userId) then
			local out = table.clone(row)
			out.rank = #rows + 1 -- a row blocked since the read leaves no gap
			table.insert(rows, out)
		end
	end
	return rows
end

local function serverRows(boardId: string, week: number): { any }
	local rows, names = {}, {}
	for _, p in Players:GetPlayers() do
		local prof = Save.of(p)
		if prof and not Ranks.blocked(prof.userId) then
			local score = Ranks.value(prof.data, boardId, week)
			if score > 0 then
				table.insert(rows, { userId = prof.userId, score = score })
				names[prof.userId] = p.DisplayName
			end
		end
	end
	return ranked(rows, names)
end

-- First 30 friend ids, one ordered read each, cached 10 minutes; own score from the profile.
local function friendRows(userId: number, boardId: string, week: number, mine: number): { any }
	local key = `{userId}:{boardId}`
	local c = friends[key]
	if not c or c.week ~= week or Services.Clock.clock() - c.at > Boards.FRIEND_CACHE then
		local rows = {}
		local ok, ids = pcall(Services.Social.friends, userId)
		if ok then
			local store = Ranks.store(boardId, week)
			for i = 1, math.min(#ids, Boards.FRIENDS) do
				local got, value = pcall(Services.Ordered.get, store, Boards.key(ids[i]))
				if got and value and ids[i] ~= userId then
					table.insert(rows, { userId = ids[i], score = value })
				end
			end
		else
			warn(`[ranks] friends of {userId} failed: {ids}`)
		end
		local list = {}
		for _, row in rows do
			table.insert(list, row.userId)
		end
		local names = namesOf(list)
		for _, row in rows do
			row.name = names[row.userId]
		end
		c = { week = week, at = Services.Clock.clock(), rows = rows }
		friends[key] = c
	end
	local out, names = {}, {}
	for _, row in c.rows do
		if not Ranks.blocked(row.userId) then
			table.insert(out, { userId = row.userId, score = row.score })
			names[row.userId] = row.name
		end
	end
	if mine > 0 and not Ranks.blocked(userId) then
		local p = Players:GetPlayerByUserId(userId)
		table.insert(out, { userId = userId, score = mine })
		names[userId] = p and p.DisplayName or namesOf({ userId })[userId]
	end
	return ranked(out, names)
end

-- The reply for one player's profile. Can yield (friends, or a board not yet read).
function Board.view(data: any, userId: number, boardId: string, scope: string): any
	local week = Ranks.week()
	local mine = Ranks.value(data, boardId, week)
	local rows
	if scope == "server" then
		rows = serverRows(boardId, week)
	elseif scope == "friends" then
		rows = friendRows(userId, boardId, week, mine)
	else
		rows = worldRows(boardId, week)
	end
	local rank = nil
	for _, row in rows do
		if row.userId == userId then
			rank = row.rank
			break
		end
	end
	local c = world[boardId]
	return {
		board = boardId, scope = scope, week = week,
		at = if scope == "world" and c then c.at else Services.Clock.now(),
		rows = rows, own = if mine > 0 then { rank = rank, score = mine } else nil,
	}
end

local function get(e: Instance, boardId: string, scope: string)
	local scene = e:GetAttribute("Scene")
	if scene ~= nil and scene ~= "Lobby" then
		return false, "BAD_STATE", `scene {scene}`
	end
	local prof = Save.of(e)
	if not prof then
		return false, "NO_PROFILE"
	end
	-- The Endless sheet shows its own board to anyone who can walk into the gate.
	if boardId ~= "endless" and not Quests.unlocked(prof.data, "ranks") then
		return false, "LOCKED", "ranks"
	end
	if not Boards.byId[boardId] then
		return false, "BAD_BOARD", `board {boardId}`
	end
	if not Boards.SCOPES[scope] then
		return false, "BAD_SCOPE", `scope {scope}`
	end
	local t = os.clock()
	if lastAsk[e] and t - lastAsk[e] < Boards.ASK_EVERY then
		return false, "BUSY"
	end
	lastAsk[e] = t
	return true, nil, nil, nil, Board.view(prof.data, prof.userId, boardId, scope)
end

Board.handlers = {
	RanksGet = Guard.wrap("RanksGet", { args = { "string16", "string16" }, member = false, profile = true }, get),
}

-- Studio checks: drop every cached read and the per player floor.
function Board.reset()
	table.clear(world)
	table.clear(friends)
	table.clear(lastAsk)
end

-- The WORLD refresh loop, the three boards staggered, and the write on profile load (8.2).
function Board.start()
	for i, board in Boards.BOARDS do
		task.delay((i - 1) * Boards.STAGGER, function()
			while true do
				Board.refresh(board.id)
				task.wait(Boards.REFRESH)
			end
		end)
	end
	local function watch(p: Player)
		local function load()
			local prof = p:GetAttribute("ProfileReady") and Save.of(p)
			if prof then
				Ranks.load(prof)
			end
		end
		p:GetAttributeChangedSignal("ProfileReady"):Connect(load)
		load()
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
end

return Board
