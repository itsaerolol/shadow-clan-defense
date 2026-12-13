-- Team boosts (m7-spec 10.6): the bank and lighting. Rewards only, whole team, limited time.
--   shop.boosts[id] = { ["until"] = server seconds, charges = n }
-- Charges are banked and never expire. Nothing starts by itself. `BoostLight(id)` works in the
-- lobby and in a match (before results). One of a kind per team: a teammate's lit drum refuses a
-- second one, and the charge is kept. What counts for a match is Match/Rewards' business.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoostData = require(ReplicatedStorage.Shared.Boosts)
local Core = script.Parent
local Services = require(Core.Services)
local Save = require(Core.Save)
local Guard = require(Core.Guard)
local Remotes = require(Core.Remotes)

local Boosts = {}

-- fn(entry) -> { Instance }: the caller's team, the caller included. Match sets the roster, the
-- lobby its party. Every provider is asked; the answers are joined.
Boosts.teamOf = {} :: { (Instance) -> { Instance } }
-- fn(profile, id, entry): a boost was lit (the team feed adds its `boost` line here).
Boosts.onLit = {} :: { (any, string, Instance) -> () }

-- Match states in which lighting is refused (results are on screen).
local DONE_STATES = { Won = true, Lost = true, Results = true, Ended = true }

function Boosts.now(): number
	return Services.Clock.now()
end

-- Is this boost lit on this profile at `now`?
function Boosts.active(data: any, id: string, now: number?): boolean
	local row = data and data.shop.boosts[id]
	return row ~= nil and (row["until"] or 0) > (now or Boosts.now())
end

-- Seconds left, 0 when not lit.
function Boosts.left(data: any, id: string, now: number?): number
	local row = data and data.shop.boosts[id]
	return if row then math.max(0, (row["until"] or 0) - (now or Boosts.now())) else 0
end

function Boosts.charges(data: any, id: string): number
	local row = data and data.shop.boosts[id]
	return if row then row.charges or 0 else 0
end

-- The Market stops offering a boost at the bank cap (a receipt that arrives anyway is granted).
function Boosts.bankFull(data: any, id: string): boolean
	return Boosts.charges(data, id) >= BoostData.BANK_CAP
end

-- The caller's team, the caller first, no repeats.
function Boosts.team(entry: Instance): { Instance }
	local out, seen = { entry }, { [entry] = true }
	for _, fn in Boosts.teamOf do
		local ok, list = pcall(fn, entry)
		if ok and type(list) == "table" then
			for _, e in list do
				if typeof(e) == "Instance" and not seen[e] then
					seen[e] = true
					table.insert(out, e)
				end
			end
		end
	end
	return out
end

-- The boost kinds lit on anyone in this list of entries, { [id] = true }.
function Boosts.litOn(entries: { Instance }, now: number?): { [string]: boolean }
	local t = now or Boosts.now()
	local out = {}
	for _, e in entries do
		local prof = Save.of(e)
		if prof then
			for _, b in BoostData.list do
				if Boosts.active(prof.data, b.id, t) then
					out[b.id] = true
				end
			end
		end
	end
	return out
end

-- Lights one charge. Returns ok, code, detail (Guard's handler shape). No yield.
function Boosts.light(entry: Instance, id: string): (boolean, string?, string?)
	local def = BoostData.byId[id]
	if not def then
		return false, "BAD_BOOST", id
	end
	local st = workspace:GetAttribute("MatchState")
	if type(st) == "string" and DONE_STATES[st] then
		return false, "BAD_STATE", `state {st}`
	end
	local prof = Save.of(entry)
	if not prof then
		return false, "NO_PROFILE"
	end
	-- A leaving or lost profile: its last write may already be on its way without this (A300).
	if prof.lost or prof.releaseQueued or prof.leaving or Save.main.closing then
		return false, "BAD_STATE", "profile leaving"
	end
	local data = prof.data
	local row = data.shop.boosts[id]
	if not row or (row.charges or 0) < 1 then
		return false, "NO_CHARGE"
	end
	local now = Boosts.now()
	for i, e in Boosts.team(entry) do
		if i > 1 then
			local other = Save.of(e)
			if other and Boosts.active(other.data, id, now) then
				return false, "ALREADY_LIT", `lit by {Save.userIdOf(e)}`
			end
		end
	end
	local untilNew = math.max(now, row["until"] or 0) + BoostData.MINUTES * 60
	if untilNew - now > BoostData.MAX_AHEAD then
		return false, "MAX_TIME"
	end
	row.charges -= 1
	row["until"] = math.floor(untilNew)
	Save.main:touch(prof)
	Save.main:enqueue(prof, "checkpoint")
	for _, fn in Boosts.onLit do
		local ok, err = pcall(fn, prof, id, entry)
		if not ok then
			warn(`[boosts] onLit: {err}`)
		end
	end
	return true
end

local started = false
function Boosts.start()
	if started then
		return
	end
	started = true
	local handler = Guard.wrap("BoostLight", { args = { "string" }, member = false, profile = true }, Boosts.light)
	Boosts.handler = handler
	Remotes.func("BoostLight").OnServerInvoke = function(player, ...)
		local ok, code, text = handler(player, ...)
		return ok, code, text
	end
end

return Boosts
