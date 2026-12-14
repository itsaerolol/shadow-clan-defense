-- Rejoin after a disconnect (QL-1). This owns profile.data.rejoin: { server, ticket, at }, or {}.
-- server is the reserved server, ticket the match ticket, at the server time the window started:
-- departure, then each disconnect from the match. 0 once the player has used it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Services = require(script.Parent.Services)
local Save = require(script.Parent.Save)
local Schema = require(script.Parent.Profile.Schema)

local Rejoin = {}

local function write(profile: any, row: any)
	profile.data.rejoin = row
	Save.main:touch(profile)
end

-- Departure: every traveller with a profile remembers where the team went.
function Rejoin.remember(entries: { Instance }, server: string, ticket: any)
	for _, e in entries do
		local profile = Save.of(e)
		if profile then
			write(profile, { server = server, ticket = Schema.copy(ticket), at = Services.Clock.now() })
		end
	end
end

-- A deliberate way out of the mission, or the mission is over.
function Rejoin.clearProfile(profile: any)
	if next(profile.data.rejoin) ~= nil then
		write(profile, {})
	end
end

function Rejoin.clear(entry: Instance)
	local profile = Save.of(entry)
	if profile then
		Rejoin.clearProfile(profile)
	end
end

-- Disconnected mid-match: the window starts now.
function Rejoin.touch(profile: any)
	local row = profile.data.rejoin
	if row.ticket then
		row.at = Services.Clock.now()
		Save.main:touch(profile)
	end
end

-- One try for each disconnect.
function Rejoin.spend(entry: Instance)
	local profile = Save.of(entry)
	if profile and profile.data.rejoin.ticket then
		profile.data.rejoin.at = 0
		Save.main:touch(profile)
	end
end

-- Seconds left to return, 0 when there is nothing to return to.
function Rejoin.left(data: any): number
	local row = data.rejoin
	if not row.ticket or (row.at or 0) <= 0 then
		return 0
	end
	return math.max(0, row.at + Config.TRAVEL.rejoinSeconds - Services.Clock.now())
end

return Rejoin
