-- M7 S20 checks (m7-spec 16.13): invite welcome, the inviter's mail and cap, mail taken once,
-- welcome back and badges, on plain profile tables.
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Core = ServerScriptService.Server.Core
local Mail = require(Core.Mail)
local Badges = require(Core.Badges)
local Schema = require(Core.Profile.Schema)
local Template = require(Core.Profile.Template)

local line = Checks.line
local checks = {}

function checks.m7referral()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7referral/{name}`, detail))
	end
	local now = 2000000000

	local d = Template.new()
	d.meta.sessions = 1
	local yes = Mail.welcome(d, { ReferredByPlayerId = 777 }, 5, now)
	add(yes and d.social.referredBy == 777 and #d.inbox == 1 and d.inbox[1].payload.koban == 200, "SO1 invited", `referredBy {d.social.referredBy}, {#d.inbox} item`)

	local late, own = Template.new(), Template.new()
	late.meta.sessions, own.meta.sessions = 2, 1
	local a = Mail.welcome(late, { ReferredByPlayerId = 777 }, 5, now)
	local b = Mail.welcome(own, { ReferredByPlayerId = 5 }, 5, now)
	local c = Mail.welcome(own, { ReferredByPlayerId = "777" }, 5, now)
	add(not a and not b and not c and #late.inbox + #own.inbox == 0, "SO2 not recorded", "later session, own id, bad type")

	local inviter = Template.new()
	local items = {}
	for i = 1, 6 do
		table.insert(items, { id = `ref_{i}`, kind = "referral", payload = { koban = 300 }, t = now })
	end
	local done = Mail.take(inviter, items, now)
	local count = 0
	for _ in done do
		count += 1
	end
	Mail.take(inviter, items, now)
	add(inviter.social.referrals == 5 and #inviter.inbox == 5 and count == 6 and #inviter.ledger.mail == 6 and Schema.validate(inviter),
		"SO3 SO4 cap and once", `referrals {inviter.social.referrals}, {#inviter.inbox} items, {count} taken`)

	local gone = Template.new()
	gone.meta.prevSeen = now - 8 * 86400
	local first = Mail.back(gone, now)
	local second = Mail.back(gone, now)
	local near = Template.new()
	near.meta.prevSeen = now - 6 * 86400
	add(first and not second and not Mail.back(near, now) and #gone.inbox == 1 and gone.inbox[1].payload.boosts.drum == 1, "SO5 welcome back", `{#gone.inbox} item`)

	local w = Template.new()
	local none = #Badges.due(w)
	w.progress.maps.crow_pine_pass = { normal = { wins = 1, losses = 0, bestWave = 12, bestTime = 500, firstWin = 1 } }
	local keys = table.concat(Badges.due(w), ",")
	add(none == 0 and keys == "first_win", "SO8 badges", keys)
	return out
end

return { checks = checks, order = { "m7referral" } }
