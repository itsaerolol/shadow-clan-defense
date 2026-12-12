-- M6 new oni (m6-spec 13.3 P7, P8): Tobi leaps gates, Kanabo breaks them.
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Checks = require(script.Parent.Checks)
local Match = ServerScriptService.Server.Match
local Debug = require(Match.Debug)
local Enemies = require(Match.Enemies)
local Gates = require(Match.Gates)
local Waves = require(Match.Waves)

local line = Checks.line
local H = Checks.helpers
local checks = {}

function checks.m6oni()
	local out = {}
	local A = Checks.api

	-- P7 Tobi: no units, one Tobi and one Gaki on Bamboo Marsh.
	A.scene("Match", "bamboo_marsh", "normal")
	Waves.lockTeam()
	local reed = Gates.byId.reed
	local hp0 = reed.hp
	local tobi = Debug.hooks.spawn("tobi", "Wind")
	local gaki = Debug.hooks.spawn("gaki", "Water")
	local tobiStopped, leapAt, gakiStop = false, {}, nil
	local hits, gakiHits = 0, 0
	local oldHit = Gates.onHit
	Gates.onHit = function(g)
		if g == reed then
			hits += 1
		end
		oldHit(g)
	end
	local c = RunService.Heartbeat:Connect(function()
		if tobi.stopped then
			tobiStopped = true
		end
		if tobi.alive and tobi.model:GetAttribute("Leaping") then
			table.insert(leapAt, tobi.d)
		end
		if gaki.stopped and not gakiStop then
			gakiStop = gaki.d
		end
	end)
	H.waitFor(function()
		return not tobi.alive and gakiStop ~= nil
	end, H.realTime(45))
	c:Disconnect()
	Gates.onHit = oldHit
	gakiHits = math.floor((hp0 - reed.hp) / gaki.def.gateHit + 0.5)
	local nearReed, nearMist = 0, 0
	for _, d in leapAt do
		nearReed += if d >= 70.5 and d <= 77 then 1 else 0
		nearMist += if d >= 160.5 and d <= 167 then 1 else 0
	end
	local leaked = tobi.model and tobi.model:GetAttribute("Leaked") == true
	table.insert(out, line(gakiStop and math.abs(gakiStop - 70.5) < 0.01 and not tobiStopped and nearReed > 0 and nearMist > 0 and leaked
		and hits == gakiHits and (hp0 - reed.hp) % gaki.def.gateHit == 0, "m6oni/P7 Tobi",
		`Gaki stopped at d {gakiStop}, Tobi stopped {tobiStopped}, Leaping frames near Reed {nearReed} and Mist {nearMist}, leaked {leaked}, Reed hits {hits} all of {gaki.def.gateHit} ({hp0 - reed.hp} HP)`))

	-- P8 Kanabo: three at the West Gate of Ember Pass, 30 every 1.5 s each = 60 per second.
	A.scene("Match", "ember_pass", "normal")
	local west = Gates.byId.west
	Waves.lockTeam() -- a roster change would reset gate HP mid-test
	west.max, west.hp = 100000, 100000
	local ks = {}
	for i = 1, 3 do
		ks[i] = Debug.hooks.spawn("kanabo", "Earth", 1, 50, "west")
	end
	H.waitFor(function()
		return ks[1].stopped == "west" and ks[2].stopped == "west" and ks[3].stopped == "west"
	end, H.realTime(10))
	local h0, t0 = west.hp, Enemies.time
	H.waitFor(function()
		return Enemies.time - t0 >= 30
	end, H.realTime(40))
	local rate = (h0 - west.hp) / (Enemies.time - t0)
	table.insert(out, line(math.abs(rate - 60) <= 6, "m6oni/P8 Kanabo", `{string.format("%.1f", rate)} gate HP per second from 3 Kanabo (60 wanted, within 10%)`))

	A.scene("Match")
	return out
end

return { checks = checks, order = { "m6oni" } }
