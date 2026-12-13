-- M7 S2 hooks and checks (m7-spec 14.4, 16.1): the mocks behind Services.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local Checks = require(script.Parent.Checks)
local Core = ServerScriptService.Server.Core
local Services = require(Core.Services)
local Policy = require(Core.Policy)

local line = Checks.line
local api, checks = {}, {}

local function me(name: string?): Player
	local p = if name then Players:FindFirstChild(name) else Players:GetPlayers()[1]
	return assert(p, "no player") :: Player
end

local function bool(v: any): boolean
	return v == true or v == "true"
end

-- day <n>: the mock clock moves n days.
function api.day(n: any)
	Services.Clock.advance((tonumber(n) or 1) * 86400)
	return { now = Services.Clock.now(), day = math.floor(Services.Clock.now() / 86400) }
end

-- policy set <field> true|false [player] | policy fail true|false
function api.policy(op: string, a: any, b: any, name: string?)
	if op == "set" then
		Services.Policy.set(me(name).UserId, a, bool(b))
	elseif op == "fail" then
		Services.Policy.fail(bool(a))
	end
	return { restricted = Policy.paidRandomRestricted(me(name)) }
end

-- analytics dump | clear
function api.analytics(op: string?)
	if op == "clear" then
		Services.Analytics.clear()
		return "cleared"
	end
	return Services.Analytics.dump()
end

-- market owns <key> true|false | failOwns <n> | finishPass <key> true|false | buy <key> [purchaseId]
-- | deliver <json> | state
function api.market(op: string, a: any, b: any, name: string?)
	local Market = Services.Market
	if op == "owns" then
		Market.setOwns(me(name).UserId, a, bool(b))
	elseif op == "failOwns" then
		Market.failOwns(tonumber(a) or 1)
	elseif op == "finishPass" then
		Market.finishPass(me(name), a, bool(b))
	elseif op == "buy" then
		return tostring(Market.deliver(Market.receipt(me(name).UserId, a, b)))
	elseif op == "deliver" then
		return tostring(Market.deliver(HttpService:JSONDecode(a)))
	elseif op == "state" then
		local out = {}
		for _, key in { "patron", "looks_ink", "drum_1" } do
			local id = Market.idOf(key)
			local ok, owns = pcall(Market.ownsPass, me(name).UserId, id)
			out[key] = { id = id, owns = ok and owns }
		end
		return out
	end
	return "ok"
end

-- ordered dump <store> | failNext <n> | budget <n>
function api.ordered(op: string, a: any)
	local Ordered = Services.Ordered
	if op == "failNext" then
		Ordered.failNext(tonumber(a) or 1)
	elseif op == "budget" then
		return Ordered.budget(tonumber(a))
	elseif op == "dump" then
		return Ordered.dump(a)
	end
	return "ok"
end

-- mail seed <json array> [userId] | dump [userId]
function api.mail(op: string, a: any, b: any)
	if op == "seed" then
		Services.Mail:seed(tonumber(b) or me().UserId, HttpService:JSONDecode(a))
		return "seeded"
	end
	return Services.Mail:read(tonumber(a) or me().UserId)
end

function api.badges()
	return Services.Badges.dump()
end

function checks.m7services()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7services/{name}`, detail))
	end
	local p = me()
	local M, O, A = Services.Market, Services.Ordered, Services.Analytics

	local id = M.idOf("patron")
	local before = M.ownsPass(p.UserId, id)
	M.setOwns(p.UserId, "patron", true)
	local after = M.ownsPass(p.UserId, id)
	M.failOwns(1)
	local threw = not pcall(M.ownsPass, p.UserId, id)
	M.setOwns(p.UserId, "patron", false)
	add(id > 9100000 and M.keyOf(id) == "patron" and not before and after and threw, "market", `id {id}, owns {before} then {after}, fail {threw}`)

	local store = "LBS_check_v1"
	O.set(store, "u1", 5)
	O.set(store, "u2", 9)
	O.set(store, "u3", 7)
	local top = O.top(store, 2)
	local fraction = not pcall(O.set, store, "u4", 1.5)
	O.failNext(1)
	local failed = not pcall(O.set, store, "u4", 1)
	O.remove(store, "u1")
	add(top[1].key == "u2" and top[2].key == "u3" and #top == 2 and fraction and failed and O.dump(store).u1 == nil, "ordered", `{top[1].key},{top[2].key}; fraction refused {fraction}`)

	A.clear()
	A.economy(p, "source", "koban", 10, 210, "Gameplay", "match")
	local log = A.dump()
	add(#log == 1 and log[1].sku == "match" and log[1].userId == p.UserId, "analytics", `{#log} rows`)
	A.clear()

	Services.Badges.award(p, "first_win")
	add(Services.Badges.dump()[tostring(p.UserId)].first_win == true, "badges", "requested")

	Services.Mail:add(424242, { id = "a", kind = "test", payload = { koban = 1 }, t = 0 })
	Services.Mail:add(424242, { id = "a", kind = "test", payload = { koban = 1 }, t = 0 })
	local n1 = #Services.Mail:read(424242)
	Services.Mail:remove(424242, { a = true })
	add(n1 == 1 and #Services.Mail:read(424242) == 0, "mail", `added twice, {n1} held, then removed`)

	Services.Policy.set(p.UserId, "ArePaidRandomItemsRestricted", true)
	local r1 = Policy.paidRandomRestricted(p)
	Services.Policy.set(p.UserId, "ArePaidRandomItemsRestricted", false)
	local r2 = Policy.paidRandomRestricted(p)
	Services.Policy.fail(true)
	local r3 = Policy.paidRandomRestricted(p)
	Services.Policy.fail(false)
	add(r1 and not r2 and r3, "policy", `set {r1}, clear {r2}, failed lookup {r3}`)

	local S = Services.Social
	S.setFriendList(p.UserId, { 11, 12 })
	local f = S.friends(p.UserId)
	add(#f == 2 and S.names(f)[11] == "Player11", "social", `{#f} friends`)
	S.setFriendList(p.UserId, {})
	return out
end

return { api = api, checks = checks, order = { "m7services" } }
