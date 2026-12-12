-- M4 S1 test hooks and checks (m4-spec 6.5, 12.1): mock store, clock, bus controls, and a check
-- that the mock store refuses what the real one refuses.
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Services = require(ServerScriptService.Server.Core.Services)

local line = Checks.line
local api, checks = {}, {}

-- store seed <key> <json> | store fail <n> [code] | store latency <s> | store budget <n|off>
-- | store dump <key> | store stats | store reset | store foreignLock <age> [userId]
function api.store(op: string, a: any, b: any)
	local S = Services.Store
	if op == "seed" then
		S:seed(a, if b then HttpService:JSONDecode(b) else nil)
		return "seeded"
	elseif op == "fail" then
		S:failNext(tonumber(a) or 1, b)
		return `next {a} fail`
	elseif op == "latency" then
		S:setLatency(tonumber(a) or 0)
		return `latency {a}`
	elseif op == "keyLatency" then -- store keyLatency <userId> <s|off>: one player's loads and saves slow
		S:setKeyLatency(require(ServerScriptService.Server.Core.Save).key(tonumber(a) :: number), if b == "off" then nil else tonumber(b))
		return `key latency {a} {b}`
	elseif op == "budget" then
		S:setBudget(if a == "off" then nil else tonumber(a))
		return `budget {a}`
	elseif op == "dump" then
		return S:dump(a)
	elseif op == "stats" then
		return S.stats
	elseif op == "foreignLock" then
		local storeLock = Checks.api and Checks.api.storeLock
		return if storeLock then storeLock(tonumber(a) or 0, tonumber(b)) else "needs M4Save"
	elseif op == "reset" then
		S:reset()
		return "reset"
	end
	return "store seed|fail|latency|budget|dump|stats|reset"
end

function api.clock(seconds: number?, scale: number?)
	if seconds then
		Services.Clock.advance(tonumber(seconds) or 0)
	end
	if scale and Services.Clock.setScale then
		Services.Clock.setScale(tonumber(scale) or 1)
	end
	return { now = Services.Clock.now(), offset = Services.Clock.offset, scale = Services.Clock.scale }
end

function api.bus(op: string, on: any)
	if op == "drop" then
		Services.Bus.drop(on == true or on == "true")
		return `drop {on}`
	end
	return { sent = Services.Bus.sent, delivered = Services.Bus.delivered, dropping = Services.Bus.dropping }
end

-- S1 verify: JSON round trip, nil cancels, failNext, latency, budget count, size limit.
function checks.services()
	local out = {}
	local S = Services.MockStore.new("Check")
	local function refused(name: string, value: any)
		local ok, err = pcall(function()
			S:UpdateAsync("k", function()
				return value
			end)
		end)
		table.insert(out, line(not ok and S:dump("k") == nil, `services/rejects {name}`, if ok then "accepted" else tostring(err)))
	end
	refused("NaN", { x = 0 / 0 })
	refused("infinity", { x = math.huge })
	refused("mixed table", { 1, 2, x = 3 })
	refused("sparse array", { [1] = 1, [3] = 3 })
	refused("Instance", { x = workspace })
	refused("function", { x = print })
	refused("too big", { x = string.rep("a", 4194304) })

	S:UpdateAsync("k", function()
		return { a = 1, list = { "x", "" }, nested = { b = true } }
	end)
	local back = S:dump("k")
	table.insert(out, line(back and back.a == 1 and back.list[2] == "" and back.nested.b == true, "services/round trip", HttpService:JSONEncode(back)))

	local writes = S.stats.writes
	S:UpdateAsync("k", function()
		return nil
	end)
	table.insert(out, line(S.stats.writes == writes and S:dump("k").a == 1, "services/nil cancels", `writes {S.stats.writes - writes}`))

	S:failNext(2, "502")
	local f1 = pcall(S.UpdateAsync, S, "k", function(o)
		return o
	end)
	local f2 = pcall(S.UpdateAsync, S, "k", function(o)
		return o
	end)
	local f3 = pcall(S.UpdateAsync, S, "k", function(o)
		return o
	end)
	table.insert(out, line(not f1 and not f2 and f3, "services/failNext", `{f1} {f2} {f3}`))

	S:setLatency(0.3)
	local t0 = os.clock()
	S:GetAsync("k")
	local waited = os.clock() - t0
	S:setLatency(0)
	table.insert(out, line(waited >= 0.28, "services/latency", string.format("%.2f s", waited)))

	local before = S:GetRequestBudget()
	S:GetAsync("k")
	local after = S:GetRequestBudget()
	S:setBudget(2)
	S:GetAsync("k")
	table.insert(out, line(after == before - 1 and S:GetRequestBudget() == 1, "services/budget", `{before} -> {after}; override 2 -> {S:GetRequestBudget()}`))

	local C = Services.Clock
	local n0 = C.now()
	C.advance(100)
	local adv = C.now() - n0
	C.advance(-100)
	table.insert(out, line(adv >= 100 and adv <= 101, "services/clock advance", `+{adv}`))

	local got = nil
	local conn = Services.Bus.subscribe("CheckTopic", function(m)
		got = m.Data
	end)
	Services.Bus.publish("CheckTopic", { x = 1 })
	task.wait()
	local delivered = got and got.x == 1
	Services.Bus.drop(true)
	got = nil
	Services.Bus.publish("CheckTopic", { x = 2 })
	task.wait()
	local dropped = got == nil
	Services.Bus.drop(false)
	conn:Disconnect()
	table.insert(out, line(delivered and dropped, "services/bus", `delivered {delivered}, dropped {dropped}`))

	Services.Social.setFriends(1, 2, true)
	local fr = Services.Social.isFriend(2, 1)
	Services.Social.setFriends(1, 2, false)
	table.insert(out, line(fr and not Services.Social.isFriend(1, 2), "services/social", `friend {fr}`))
	return out
end

return { api = api, checks = checks, order = { "services" } }
