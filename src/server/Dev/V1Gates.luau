-- v1 owner round: the gate panel request (grill Q3) and the team limit (grill Q2).
--   D:Invoke("run", "v1gate,v1refuse,v1team")
--   D:Invoke("v1fill", 12)   -- the player's team filled to 12, for the counter captures
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Units = require(ReplicatedStorage.Shared.Units)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Checks = require(script.Parent.Checks)
local Match = script.Parent.Parent.Match
local Towers = require(Match.Towers)
local Gates = require(Match.Gates)
local Guard = require(Match.Guard)
local Debug = require(Match.Debug)

local line = Checks.line
local H = Checks.helpers
local A = Checks.api
local api, checks = {}, {}

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function gate(id: string)
	return Debug.state().gates[id]
end

-- The next legal spot, clear of every unit already down.
local function nextSpot(): Vector3
	local others = {}
	for _, t in Towers.list do
		table.insert(others, t.pos)
	end
	for _, v in H.spots(H.SPOT) do
		if Placement.check(v, others) then
			return v
		end
	end
	error("no free spot")
end

-- Places the player's ninjas until `n` are down (never past what the server allows). Coins are put
-- back afterwards.
function api.v1fill(n: number, unitId: string?): string
	local p = me()
	local bank = H.coins(p)
	Debug.setCoins(p, 1e6)
	local why = nil
	while Towers.owned(p) < n do
		local ok, code = Debug.call(p, "PlaceUnit", unitId or "kaen", nextSpot(), 0)
		if not ok then
			why = code
			break
		end
	end
	Debug.setCoins(p, bank)
	return `{Towers.owned(p)} placed{if why then ", then " .. why else ""}`
end

function checks.v1gate()
	local p = me()
	local out = {}
	A.newMatch()
	A.coins(2000)
	local price = gate("outer").price
	local ok, code = Debug.call(p, "GateAct", "outer", "Fortify", price)
	local g = gate("outer")
	table.insert(out, line(ok and g.level == 1 and g.hp == g.max and H.coins(p) == 2000 - price and (p:GetAttribute("GatePaid") or 0) == price, "v1gate/fortify",
		`{ok} {code or ""}, level {g.level}, hp {g.hp}/{g.max}, paid {2000 - H.coins(p)} of {price}`))

	Gates.damage(Gates.byId.outer, 120)
	local bank, price2 = H.coins(p), gate("outer").price
	local ok2 = Debug.call(p, "GateAct", "outer", "Fortify", price2)
	g = gate("outer")
	table.insert(out, line(ok2 and g.level == 2 and g.hp == g.max and H.coins(p) == bank - price2, "v1gate/repair hurt",
		`level {g.level}, hp {g.hp}/{g.max}, paid {bank - H.coins(p)} of {price2}`))

	Gates.damage(Gates.byId.outer, 1e6)
	bank, price = H.coins(p), gate("outer").rebuildPrice
	local ok3 = Debug.call(p, "GateAct", "outer", "Rebuild", price)
	g = gate("outer")
	table.insert(out, line(ok3 and not g.broken and g.level == 2 and g.hp == g.max and H.coins(p) == bank - price, "v1gate/rebuild",
		`broken {g.broken}, level {g.level}, hp {g.hp}/{g.max}, paid {bank - H.coins(p)} of {price}`))

	local pads = {}
	for _, m in workspace.Match.Gates:GetChildren() do
		for _, name in { "FortifyPad", "RebuildPad" } do
			if m:FindFirstChild(name) then
				table.insert(pads, `{m.Name}.{name}`)
			end
		end
	end
	table.insert(out, line(#pads == 0, "v1gate/no pads", if #pads == 0 then "none" else table.concat(pads, ", ")))
	return out
end

-- Refused requests: nothing charged, no gate changed, one log line with the code.
function checks.v1refuse()
	local p = me()
	local out = {}
	A.newMatch()
	A.coins(5000)
	local function snap()
		local g = gate("outer")
		return `{H.coins(p)} {g.level} {g.hp} {g.broken}`
	end
	local function expect(name: string, want: string, fn: () -> (boolean, string?))
		local before, logged = snap(), Guard.logged
		local ok, code = fn()
		local last = Guard.log[#Guard.log]
		local same = snap() == before
		table.insert(out, line(not ok and code == want and same and Guard.logged == logged + 1 and last.code == want, `v1refuse/{name}`,
			`-> {code or "ACCEPTED"}{if same then "" else ", state changed"}`))
	end
	local price = gate("outer").price
	local function act(...)
		return Debug.call(p, "GateAct", ...)
	end
	expect("unknown gate", "UNKNOWN_GATE", function() return act("moon", "Fortify", price) end)
	expect("bad kind", "BAD_KIND", function() return act("outer", "Steal", price) end)
	expect("rebuild a standing gate", "GATE_CHANGED", function() return act("outer", "Rebuild", price) end)
	expect("wrong price", "GATE_CHANGED", function() return act("outer", "Fortify", 1) end)
	expect("price as text", "BAD_ARGS", function() return act("outer", "Fortify", tostring(price)) end)
	expect("price NaN", "BAD_ARGS", function() return act("outer", "Fortify", 0 / 0) end)
	expect("extra arg", "BAD_ARGS", function() return act("outer", "Fortify", price, 1) end)
	expect("no gate id", "BAD_ARGS", function() return act() end)
	A.coins(price - 1)
	expect("short on coins", "NO_COINS", function() return act("outer", "Fortify", price) end)
	A.coins(5000)

	local g = Gates.byId.outer
	while not g.model:GetAttribute("Repair") do
		Gates.fortify(g, nil)
	end
	expect("full at the last level", "MAX_LEVEL", function() return act("outer", "Fortify", g.fortify.cost) end)

	local state = workspace:GetAttribute("MatchState")
	workspace:SetAttribute("MatchState", "Won")
	expect("after the match", "BAD_STATE", function() return act("outer", "Fortify", g.fortify.cost) end)
	workspace:SetAttribute("MatchState", state)

	local bot = Debug.addBot("Aki")
	Debug.removeBot(bot)
	expect("not in the match", "NOT_IN_MATCH", function() return Debug.call(bot, "GateAct", "outer", "Fortify", g.fortify.cost) end)

	-- Rate: a flood without refills runs out of tokens.
	Guard.refill(p)
	local limited = 0
	for _ = 1, 40 do
		local _, code = Debug.callRaw(p, "GateAct", "outer", "Fortify", 1)
		if code == "RATE" then
			limited += 1
		end
	end
	Guard.refill(p)
	table.insert(out, line(limited >= 40 - Config.RATE_LIMIT.burst - 1, "v1refuse/rate limit", `{limited} of 40 refused RATE`))
	return out
end

function checks.v1team()
	local p = me()
	local out = {}
	A.newMatch()
	local capped = {}
	for _, u in Units.list do
		if (u :: any).cap ~= nil then
			table.insert(capped, u.id)
		end
	end
	table.insert(out, line(#capped == 0, "v1team/no unit caps", if #capped == 0 then `{#Units.list} ninjas, none capped` else table.concat(capped, ", ")))

	-- All of one ninja: the old Common cap was 6.
	local filled = api.v1fill(Config.TEAM_LIMIT)
	table.insert(out, line(Towers.owned(p) == Config.TEAM_LIMIT and p:GetAttribute("UnitCount") == Config.TEAM_LIMIT, "v1team/30 of one ninja",
		`{filled}, counter {p:GetAttribute("UnitCount")}`))

	A.coins(1000)
	local ok, code, text = Debug.call(p, "PlaceUnit", "kaen", nextSpot(), 0)
	table.insert(out, line(not ok and code == "TOTAL_CAP" and Towers.owned(p) == Config.TEAM_LIMIT and H.coins(p) == 1000 and string.find(string.lower(text or ""), "counter") ~= nil, "v1team/31st refused",
		`{code or "ACCEPTED"} "{text or ""}", coins {H.coins(p)}, units {Towers.owned(p)}`))

	-- The limit is per player: a teammate still places.
	local bot = Debug.addBot("Aki")
	Debug.setCoins(bot, 1000)
	local okBot, codeBot = Debug.call(bot, "PlaceUnit", "kaen", nextSpot(), 0)
	table.insert(out, line(okBot, "v1team/per player", `teammate places with the player full: {okBot} {codeBot or ""}`))
	Debug.removeBot(bot)

	-- Selling frees a place.
	local mineId = nil
	for _, t in Towers.list do
		if t.ownerId == p.UserId then
			mineId = t.id
			break
		end
	end
	Debug.call(p, "SellUnit", mineId)
	local down = p:GetAttribute("UnitCount")
	local again = Debug.call(p, "PlaceUnit", "kaen", nextSpot(), 0)
	table.insert(out, line(down == Config.TEAM_LIMIT - 1 and again and p:GetAttribute("UnitCount") == Config.TEAM_LIMIT, "v1team/sell frees a place",
		`after selling {down}, then {p:GetAttribute("UnitCount")}`))
	return out
end

return { api = api, checks = checks, order = { "v1gate", "v1refuse", "v1team" } }
