-- The match speed (2x Speed pass, A460). One switch for the whole match, held here: any player in
-- the match who holds the pass can turn it on or off, everyone sees it (workspace MatchSpeed).
-- A fast frame is simulated `steps()` times, so waves, cooldowns and movement step exactly as at
-- 1x. Only waves and breaks run fast: the start vote keeps its real seconds.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shop = require(ReplicatedStorage.Shared.Shop)
local Core = script.Parent.Parent.Core
local Passes = require(Core.Market.Passes)
local Save = require(Core.Save)

local Speed = {}

local KEY = "speed_2x"
local on = false

-- fn(on, by): the switch moved. by: the entry that moved it, nil for a reset.
Speed.onChanged = {} :: { (boolean, Instance?) -> () }

local function set(value: boolean, by: Instance?)
	if on == value then
		return
	end
	on = value
	workspace:SetAttribute("MatchSpeed", if on then Shop.SPEED else 1)
	for _, fn in Speed.onChanged do
		fn(on, by)
	end
end
workspace:SetAttribute("MatchSpeed", 1)

function Speed.on(): boolean
	return on
end

-- How many times a frame is simulated in this match state.
function Speed.steps(state: string): number
	return if on and (state == "Wave" or state == "Break") then Shop.SPEED else 1
end

local function holds(entry: Instance): boolean
	local prof = Save.of(entry)
	return prof ~= nil and Passes.has(prof.data, KEY)
end

-- A player asks. Returns ok, code, detail, text. May yield once, to ask Roblox about the pass.
function Speed.request(entry: Instance, want: boolean)
	if not Save.of(entry) then
		return false, "NO_PROFILE"
	end
	if not holds(entry) and not Passes.check(entry, KEY) then
		return false, "NO_PASS", KEY, "You need the 2x Speed pass"
	end
	set(want, entry)
	return true
end

-- A player left: with no holder in the match nobody could turn it off, so it goes off.
function Speed.recheck(entries: { Instance })
	for _, e in entries do
		if holds(e) then
			return
		end
	end
	set(false, nil)
end

function Speed.reset()
	set(false, nil)
end

return Speed
