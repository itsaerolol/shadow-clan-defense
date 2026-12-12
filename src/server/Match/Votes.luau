-- Votes (m2-spec §7.5). One vote open at a time: Start, Skip or Replay.
-- Needed votes by players in the match: 1, 2, 2, 3. A vote cannot be taken back.
-- A player who leaves loses their vote; the need is worked out again and may pass at once.
-- Attributes: workspace VoteKind ("" when none), VoteYes, VoteNeed, VotePlayers; each entry Voted.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Roster = require(script.Parent.Roster)

local Votes = {}
Votes.KINDS = { Start = true, Skip = true, Replay = true }
Votes.onPass = function(_kind: string) end

local kind = ""
local voters = {} -- [entry] = true

-- Waves requires Votes, so it is looked up late.
local function Waves(): any
	return require(script.Parent.Waves)
end

local function need(): number
	return Config.VOTE.need[math.clamp(Roster.count(), 1, 4)]
end

local function yes(): number
	local n = 0
	for e in voters do
		if Roster.has(e) then
			n += 1
		end
	end
	return n
end

local function sync()
	workspace:SetAttribute("VoteKind", kind)
	workspace:SetAttribute("VoteYes", if kind == "" then 0 else yes())
	workspace:SetAttribute("VoteNeed", if kind == "" then 0 else need())
	workspace:SetAttribute("VotePlayers", Roster.count())
	for _, e in Roster.list do
		e:SetAttribute("Voted", kind ~= "" and voters[e] == true)
	end
end

function Votes.current(): string
	return kind
end

function Votes.open(k: string)
	if kind == k then
		return
	end
	kind = k
	table.clear(voters)
	sync()
end

function Votes.close(k: string?)
	if k and kind ~= k then
		return
	end
	kind = ""
	table.clear(voters)
	sync()
end

local function check()
	if kind ~= "" and yes() >= need() then
		local passed = kind
		Votes.close()
		Votes.onPass(passed)
	end
end

-- Guarded handler for the Vote remote: (entry, kind) -> ok, code, detail.
function Votes.cast(e: Instance, k: string)
	if not Votes.KINDS[k] then
		return false, "BAD_KIND", `kind {k}`
	end
	if kind ~= k then
		return false, "VOTE_CLOSED", `kind {k}, open {if kind == "" then "none" else kind}`
	end
	if k == "Start" and Waves().gathering then
		return false, "VOTE_CLOSED", "team still arriving"
	end
	if voters[e] then
		return false, "ALREADY_VOTED", `kind {k}`
	end
	voters[e] = true
	sync()
	check()
	return true
end

-- Roster changed: drop votes of leavers, recount, maybe pass.
function Votes.recount()
	for e in voters do
		if not Roster.has(e) then
			voters[e] = nil
		end
	end
	sync()
	check()
end

return Votes
