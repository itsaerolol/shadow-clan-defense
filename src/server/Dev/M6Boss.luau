-- M6 boss rules (m6-spec 13.3 P9, P10, P11, P14): Tailwind, Tide Shell, Gan on Ember Pass, co-op scale.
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
local api, checks = {}, {}

local function f(x: number): string
	return string.format("%.2f", x)
end

-- bossState (13.1): boss HP, shell, shell max, seconds since damage, hasted oni count.
function api.bossState()
	return Debug.hooks.bossState()
end

-- Waits until `gameSeconds` of match time have passed.
local function gameWait(gameSeconds: number)
	local t0 = Enemies.time
	H.waitFor(function()
		return Enemies.time - t0 >= gameSeconds
	end, H.realTime(gameSeconds + 5))
end

function checks.m6boss()
	local out = {}
	local A = Checks.api

	-- P9 Tailwind: Arashi from the wave 7 row, a Gaki 6 studs behind him, one 40 ahead.
	A.scene("Match", "bamboo_marsh", "normal")
	Waves.lockTeam() -- a roster change would reset gate HP mid-test
	for _, g in Gates.list do
		g.max, g.hp = 100000, 100000
	end
	local arashi = Debug.hooks.spawnBoss(7, "arashi", 10)
	-- Near starts 6 studs behind him: a hasted Gaki gains about 4 studs a second on Arashi, so
	-- from 6 ahead it could leave the 14 stud aura inside the window on a slow frame (suite flake).
	local near = Debug.hooks.spawn("gaki", "Wind", 1, 4)
	local far = Debug.hooks.spawn("gaki", "Wind", 1, 50)
	task.wait(0.1)
	local d0n, d0f, t0 = near.d, far.d, Enemies.time
	gameWait(0.8)
	local dt = Enemies.time - t0
	local vNear, vFar = (near.d - d0n) / dt, (far.d - d0f) / dt
	local hastedOk = near.model:GetAttribute("Hasted") == true and far.model:GetAttribute("Hasted") ~= true
	local st = Debug.hooks.bossState()
	Enemies.damage(arashi, arashi.hp + arashi.shield)
	task.wait(0.1)
	local d1, t1 = near.d, Enemies.time
	gameWait(0.8)
	local vAfter = (near.d - d1) / (Enemies.time - t1)
	local p9 = math.abs(vNear - 9.1) <= 9.1 * 0.05 and math.abs(vFar - 7.0) <= 0.35 and math.abs(vAfter - 7.0) <= 0.35 and hastedOk
		and near.model:GetAttribute("Hasted") == false and st.hasted == 1
	table.insert(out, line(p9, "m6boss/P9 Tailwind", `near {f(vNear)} (9.1), far {f(vFar)} (7.0), after Arashi {f(vAfter)} (7.0), Hasted near/far {hastedOk}, bossState hasted {st.hasted}`))

	-- P10 Tide Shell: Uzu from the wave 14 row beside one Kaen.
	A.scene("Match", "bamboo_marsh", "normal")
	local uzu = Debug.hooks.spawnBoss(14, "uzu")
	uzu.fixedPos = Vector3.new(0, 0, -41)
	uzu.model:PivotTo(CFrame.new(uzu.fixedPos + Vector3.new(0, uzu.standY, 0)))
	local shellMax = uzu.shieldMax
	local tower = A.unitAt("kaen", 0, -46)
	local hpWhileShell = true
	local watch = RunService.Heartbeat:Connect(function()
		if uzu.shield > 0 and uzu.hp < uzu.maxHp then
			hpWhileShell = false
		end
	end)
	H.waitFor(function()
		return uzu.shield < shellMax
	end, H.realTime(15))
	gameWait(3)
	local shellHit = uzu.shield < shellMax
	watch:Disconnect()
	A.sell(tower)
	-- When the shell comes back, how long had he gone without damage?
	local regrowIdle = nil
	local seenLast = uzu.lastHurt
	local w2 = RunService.Heartbeat:Connect(function()
		if not regrowIdle and uzu.shield >= shellMax then
			regrowIdle = Enemies.time - seenLast
		end
		seenLast = uzu.lastHurt
	end)
	H.waitFor(function()
		return regrowIdle ~= nil
	end, H.realTime(12))
	w2:Disconnect()
	-- Burn: no regrow while it lasts.
	Enemies.damage(uzu, 100)
	local burnStart = Enemies.time
	Enemies.applyBurn(uzu, 2, 6, nil, "Fire", "weak")
	local regrowAt = nil
	local w3 = RunService.Heartbeat:Connect(function()
		if not regrowAt and uzu.shield >= shellMax then
			regrowAt = Enemies.time
		end
	end)
	H.waitFor(function()
		return regrowAt ~= nil
	end, H.realTime(16))
	w3:Disconnect()
	local burnGap = if regrowAt then regrowAt - burnStart else -1
	local p10 = hpWhileShell and shellHit and regrowIdle and regrowIdle >= 4.0 and regrowIdle <= 4.15 and burnGap >= 6 + 4 - 0.55
	table.insert(out, line(p10 == true, "m6boss/P10 Tide Shell",
		`shell {shellMax} hit first, HP untouched while shell {hpWhileShell}; regrew after {f(regrowIdle or -1)} s idle (4.0); with a 6 s burn it regrew {f(burnGap)} s after the burn began (10 less one tick)`))

	-- P11 Gan on Ember Pass: wave 5, no units, every West Gate hit from him is 80.
	A.scene("Match", "ember_pass", "normal")
	local west = Gates.byId.west
	local drops = {}
	local last = nil
	local w4 = RunService.Heartbeat:Connect(function()
		for i = #Enemies.list, 1, -1 do
			local e = Enemies.list[i]
			if e and e.alive and not e.boss then
				Enemies.damage(e, e.hp)
			end
		end
		if last and west.hp < last then
			table.insert(drops, last - west.hp)
		end
		last = west.hp
	end)
	Debug.hooks.gotoWave(5) -- locks the team, which sets gate HP: make the gate strong after it
	west.max, west.hp = 100000, 100000
	last = west.hp
	H.waitFor(function()
		return #drops >= 3
	end, H.realTime(60))
	w4:Disconnect()
	local all80 = #drops >= 3
	for _, d in drops do
		all80 = all80 and d == 80
	end
	table.insert(out, line(all80, "m6boss/P11 Gan on Ember Pass", `{#drops} West Gate hits: {table.concat(drops, ", ")} (80 each)`))

	-- P14 co-op scale: 3 bots, Bamboo Marsh wave 14. Uzu HP 11,700 (3,600 solo), shell 1,950, shrine 56.
	A.scene("Match", "bamboo_marsh", "normal")
	H.team(4)
	local big = Debug.hooks.spawnBoss(14, "uzu")
	local shrine = workspace:GetAttribute("BaseMax")
	table.insert(out, line(big.maxHp == 11700 and big.shieldMax == 1950 and shrine == 56, "m6boss/P14 co-op scale",
		`team {workspace:GetAttribute("TeamSize")}: Uzu HP {big.maxHp}, shell {big.shieldMax}, shrine {shrine}`))
	H.clearBots()

	A.scene("Match")
	return out
end

return { api = api, checks = checks, order = { "m6boss" } }
