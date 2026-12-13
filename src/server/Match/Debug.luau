-- Studio-only test hooks (m2-spec §15.1). Every function does nothing outside Studio.
-- Debug.call goes through Guard, so forged calls made this way are refused and logged
-- exactly like real ones.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Roster = require(script.Parent.Roster)
local Guard = require(script.Parent.Guard)
local Economy = require(script.Parent.Economy)

local ENABLED = RunService:IsStudio()

local Debug = {}
Debug.enabled = ENABLED
Debug.handlers = {} -- [remoteName] = guarded handler, set by Main
Debug.hooks = {} -- match hooks set by Main and the director (startMatch, gotoWave, spawn, ...)
Debug.god = false -- every unit hit deals 100x

function Debug.setCoins(e: Instance, n: number)
	Debug.tainted = true
	if ENABLED then
		e:SetAttribute("Coins", n)
	end
end

function Debug.addBot(name: string?): Instance?
	if not ENABLED then
		return nil
	end
	return Roster.addBot(name)
end

function Debug.removeBot(bot: Instance)
	if ENABLED then
		Roster.removeBot(bot)
	end
end

function Debug.moveBot(bot: Instance, pos: Vector3?)
	if ENABLED then
		bot:SetAttribute("Position", pos or Vector3.new(0, -1000, 0))
	end
end

-- Runs the same guarded handler a remote would, as that player or bot.
function Debug.call(e: Instance, remote: string, ...)
	if not ENABLED then
		return false, "DISABLED", "Debug is Studio only"
	end
	local h = Debug.handlers[remote]
	if not h then
		return false, "NO_REMOTE", remote
	end
	Guard.refill(e)
	return h(e, ...)
end

-- Same as call, but keeps the rate bucket (for rate tests).
function Debug.callRaw(e: Instance, remote: string, ...)
	if not ENABLED then
		return false
	end
	return Debug.handlers[remote](e, ...)
end

function Debug.setSpeed(x: number)
	if ENABLED then
		Config.DEV.timeScale = x
	end
end

function Debug.godUnits(on: boolean)
	if ENABLED then
		Debug.tainted = Debug.tainted or on == true
		Debug.god = on and true or false
	end
end

Debug.tainted = false -- a cheat hook was used since the match was set up

-- Hooks the match code provides (nil until that slice exists).
local function hook(name: string)
	return function(...)
		if not ENABLED then
			return nil
		end
		local fn = Debug.hooks[name]
		assert(fn, `Debug.{name} is not wired yet`)
		if name ~= "startMatch" and name ~= "state" then
			Debug.tainted = true -- this match writes no board (m7-spec 8.4)
		end
		return fn(...)
	end
end
Debug.startMatch = hook("startMatch")
Debug.gotoWave = hook("gotoWave")
Debug.spawn = hook("spawn")
Debug.killAll = hook("killAll")
Debug.damageGate = hook("damageGate")
Debug.state = hook("state")
Debug.finish = hook("finish") -- ends the match now as "Won" or "Lost" (results captures)
Debug.gateLevel = hook("gateLevel") -- fortifies a gate up to a level (art captures)
Debug.rebuildGate = hook("rebuildGate") -- finishes a rebuild now
Debug.linger = hook("linger") -- scales death and sell linger for slow-motion captures (X1, X2)

function Debug.timeScale(): number
	if not ENABLED then
		return 1
	end
	local s = Config.DEV.timeScale
	return if type(s) == "number" and s > 0 and s <= 20 then s else 1
end

Debug.Economy = Economy
return Debug
