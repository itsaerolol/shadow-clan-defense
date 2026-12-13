-- M7 S14, S15, S16, S22 hooks and checks (m7-spec 10.5 to 10.10, 16.9 to 16.12, 16.15): receipts,
-- passes, boosts and the fair-play audit. The checks run on the local player's profile and put
-- its shop, wallet and lifetime back afterwards. Hooks:
--   boost give <id> <n> | boost light <id> | boost state | boost clear | boost team
--   receipts                        the last decisions of the handler
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local Checks = require(script.Parent.Checks)
local Products = require(ReplicatedStorage.Shared.Products)
local Shop = require(ReplicatedStorage.Shared.Shop)
local BoostData = require(ReplicatedStorage.Shared.Boosts)
local Orders = require(ReplicatedStorage.Shared.Orders)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Recruit = require(ReplicatedStorage.Shared.Recruit)
local Core = ServerScriptService.Server.Core
local Services = require(Core.Services)
local Save = require(Core.Save)
local Rewards = require(Core.Rewards)
local Guard = require(Core.Guard)
local Schema = require(Core.Profile.Schema)
local Template = require(Core.Profile.Template)
local Receipts = require(Core.Market.Receipts)
local Passes = require(Core.Market.Passes)
local Boosts = require(Core.Boosts)
local Catalog = require(Core.Market.Catalog)

local line = Checks.line
local api, checks = {}, {}

local GRANTED = Enum.ProductPurchaseDecision.PurchaseGranted
local NOT_YET = Enum.ProductPurchaseDecision.NotProcessedYet

local function me(name: string?): Player
	local p = if name then Players:FindFirstChild(name) else Players:GetPlayers()[1]
	return assert(p, "no player") :: Player
end

local function mine(name: string?): any
	return assert(Save.of(me(name)), "no profile")
end

-- What a check may change, put back after it.
local function keep(prof: any): () -> ()
	local shop = Schema.copy(prof.data.shop)
	local wallet = Schema.copy(prof.data.wallet)
	local lifetime = Schema.copy(prof.data.lifetime)
	local rerolls = prof.data.flags.rerollBank
	return function()
		local d = prof.data
		d.shop, d.wallet, d.lifetime = shop, wallet, lifetime
		d.flags.rerollBank = rerolls
		Save.main:touch(prof)
	end
end

local seq = 0
local function pid(): string
	seq += 1
	return `chk-{seq}-{HttpService:GenerateGUID(false)}`
end

function api.boost(op: string, id: string?, n: any, name: string?)
	local p = me(name)
	local prof = mine(name)
	if op == "give" then
		return Rewards.deliver(prof, { boosts = { [id :: string] = tonumber(n) or 1 } }, "dev")
	elseif op == "light" then
		Guard.refill(p)
		local ok, code = Boosts.handler(p, id)
		return { ok = ok, code = code, row = prof.data.shop.boosts[id :: string] }
	elseif op == "clear" then
		table.clear(prof.data.shop.boosts)
		Save.main:touch(prof)
		return "cleared"
	elseif op == "team" then
		local ok, MatchRewards = pcall(require, ServerScriptService.Server.Match.Rewards)
		return if ok then MatchRewards.teamBonus() else "no match here"
	end
	local out = {}
	for _, b in BoostData.list do
		out[b.id] = { charges = Boosts.charges(prof.data, b.id), left = Boosts.left(prof.data, b.id) }
	end
	return out
end

function api.receipts()
	return Receipts.log
end

---------------------------------------------------------------------------
-- RC (16.9). RC6, RC7 and RC10 need a second load or a foreign lock: by hand with `store`,
-- `rejoin` and `storeLock` (testing.md). RC14 is the market panel slice's (DevPurchase).

function checks.m7receipts()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7receipts/{name}`, detail))
	end
	local M = Services.Market
	local p = me()
	local prof = mine()
	local restore = keep(prof)
	local function drum(): number
		return Boosts.charges(prof.data, "drum")
	end
	table.clear(prof.data.shop.boosts)

	local id1 = pid()
	local d1 = M.deliver(M.receipt(p.UserId, "drum_1", id1))
	local env = Services.Store:dump(Save.key(p.UserId))
	local stored = env and table.find(env.data.shop.receipts, id1) ~= nil
	add(d1 == GRANTED and drum() == 1 and table.find(prof.data.shop.receipts, id1) ~= nil and stored, "RC1 granted and stored", `{d1}, drum {drum()}, stored {stored}`)

	local d2 = M.deliver(M.receipt(p.UserId, "drum_1", id1))
	add(d2 == GRANTED and drum() == 1, "RC2 same receipt once", `{d2}, drum {drum()}`)

	-- RC3: the store fails past the whole retry ladder (6 tries). Clock at x20 so it takes ~2 s.
	Services.Clock.setScale(20)
	Services.Store:failNext(6)
	local id3 = pid()
	local d3 = M.deliver(M.receipt(p.UserId, "drum_1", id3))
	local held = drum()
	local d3b = M.deliver(M.receipt(p.UserId, "drum_1", id3))
	Services.Clock.setScale(1)
	add(d3 == NOT_YET and held == 2 and d3b == GRANTED and drum() == 2, "RC3 save fails, then once", `{d3} with drum {held}, again {d3b}, drum {drum()}`)

	local d4 = M.deliver(M.receipt(987654321, "drum_1", pid()))
	add(d4 == NOT_YET, "RC4 user not here", tostring(d4))

	local bad = M.receipt(p.UserId, "drum_1", pid())
	bad.ProductId = 12345
	Services.Analytics.clear()
	local d5 = M.deliver(bad)
	local logged = false
	for _, row in Services.Analytics.dump() do
		if row.name == "receipt_unknown" then
			logged = true
		end
	end
	add(d5 == NOT_YET and drum() == 2 and logged, "RC5 unknown product", `{d5}, logged {logged}`)

	-- RC11: two in the same frame.
	local a, b = nil, nil
	task.spawn(function()
		a = M.deliver(M.receipt(p.UserId, "drum_1", pid()))
	end)
	task.spawn(function()
		b = M.deliver(M.receipt(p.UserId, "drum_1", pid()))
	end)
	local t0 = os.clock()
	while (a == nil or b == nil) and os.clock() - t0 < 10 do
		task.wait(0.1)
	end
	add(a == GRANTED and b == GRANTED and drum() == 4, "RC11 two at once", `{a}, {b}, drum {drum()}`)

	local d12 = M.deliver(M.receipt(p.UserId, "drum_3", pid()))
	add(d12 == GRANTED and drum() == 7, "RC12 drum_3", `{d12}, drum {drum()}`)

	local row = Products.byKey.drum_1
	row.retired = true
	local d13 = M.deliver(M.receipt(p.UserId, "drum_1", pid()))
	row.retired = nil
	add(d13 == GRANTED and drum() == 8, "RC13 retired row still grants", `{d13}, drum {drum()}`)

	-- PK2's receipt half: a koban product still grants (FP8) and counts as paid koban.
	local paid0 = prof.data.lifetime.paidKoban or 0
	local dk = M.deliver(M.receipt(p.UserId, "koban_s", pid()))
	add(dk == GRANTED and (prof.data.lifetime.paidKoban or 0) == paid0 + 1000, "PK2 koban receipt", `{dk}, paidKoban {prof.data.lifetime.paidKoban}`)

	-- A pass id is never a product.
	local dp = M.deliver(M.receipt(p.UserId, "patron", pid()))
	add(dp == NOT_YET, "pass id refused", tostring(dp))

	-- RC9: 101 receipts, each once; the list holds 100.
	local spent0 = prof.data.shop.spent
	local all = true
	for _ = 1, 101 do
		if M.deliver(M.receipt(p.UserId, "reroll_5", pid())) ~= GRANTED then
			all = false
		end
	end
	add(all and #prof.data.shop.receipts == Template.CAPS.receipts and prof.data.shop.spent == spent0 + 101, "RC9 101 receipts", `list {#prof.data.shop.receipts}, spent +{prof.data.shop.spent - spent0}`)

	restore()
	Save.main:saveNow(prof)
	return out
end

---------------------------------------------------------------------------
-- PS (16.10). PS5 (Blessing in a match) and PS1's rerolls need the match and Orders: by hand.

function checks.m7passes()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7passes/{name}`, detail))
	end
	local M = Services.Market
	local p = me()
	local prof = mine()
	local restore = keep(prof)
	M.reset()

	M.setOwns(p.UserId, "patron", true)
	Passes.refresh(p)
	add(p:GetAttribute("Patron") == true and Passes.has(prof.data, "patron") and Passes.rerollBonus(prof.data) == 1
		and Passes.mayWear(prof.data, "crest_goldcrow"), "PS1 owned", `seal {p:GetAttribute("Patron")}`)

	-- PS3: the pass goes; the worn id stays saved, shown as the default.
	prof.data.shop.cosmetics.equipped.crest = "crest_goldcrow"
	M.setOwns(p.UserId, "patron", false)
	Passes.refresh(p)
	local worn = Passes.worn(prof.data)
	add(p:GetAttribute("Patron") == false and worn.crest == "" and prof.data.shop.cosmetics.equipped.crest == "crest_goldcrow",
		"PS3 gone, id kept", `worn "{worn.crest}", saved {prof.data.shop.cosmetics.equipped.crest}`)
	M.setOwns(p.UserId, "patron", true)
	Passes.refresh(p)
	add(Passes.worn(prof.data).crest == "crest_goldcrow", "PS3 back with the pass", Passes.worn(prof.data).crest)

	-- PS4: a failed call keeps the last answer; a successful false clears it.
	M.failOwns(5)
	local owned, worked = Passes.check(p, "patron")
	M.failOwns(0)
	M.setOwns(p.UserId, "patron", false)
	local owned2 = Passes.check(p, "patron")
	add(owned and not worked and not owned2 and not Passes.has(prof.data, "patron"), "PS4 outage keeps, false clears", `during {owned}, after {owned2}`)

	-- PS2: a prompt that says bought, while Roblox says not owned, grants nothing.
	local saveGap = Passes.GAP
	Passes.GAP = 0.05
	Passes.finished(p, M.idOf("patron"), true)
	local before = Passes.has(prof.data, "patron")
	M.setOwns(p.UserId, "patron", true)
	Passes.finished(p, M.idOf("patron"), true)
	Passes.GAP = saveGap
	add(not before and Passes.has(prof.data, "patron"), "PS2 only on Roblox's word", `before {before}, after {Passes.has(prof.data, "patron")}`)

	-- PS7's rule: a pass look without the pass may not be worn.
	M.setOwns(p.UserId, "looks_ink", false)
	Passes.check(p, "looks_ink")
	add(not Passes.mayWear(prof.data, "crest_ink_koi") and Passes.mayWear(prof.data, ""), "PS7 pass look needs the pass", "")

	M.reset()
	restore()
	Passes.refresh(p)
	return out
end

---------------------------------------------------------------------------
-- BO (16.11). BO4 to BO10 and BO12 need a match, a bot and `rejoin`: by hand (testing.md).

function checks.m7boosts()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7boosts/{name}`, detail))
	end
	local p = me()
	local prof = mine()
	local restore = keep(prof)
	table.clear(prof.data.shop.boosts)
	local state = workspace:GetAttribute("MatchState")
	workspace:SetAttribute("MatchState", nil)
	local function light(id: any, ...): (boolean, string?)
		Guard.refill(p)
		local ok, code = Boosts.handler(p, id, ...)
		return ok, code
	end

	Rewards.give(prof.data, { boosts = { drum = 1 } })
	local now = Boosts.now()
	local ok1 = light("drum")
	local row = prof.data.shop.boosts.drum
	add(ok1 and row.charges == 0 and math.abs(row["until"] - (now + 1800)) <= 1, "BO1 lit", `charges {row.charges}, until +{row["until"] - now}`)

	local ok2, c2 = light("drum")
	add(not ok2 and c2 == "NO_CHARGE", "BO2 no charge", tostring(c2))

	table.clear(prof.data.shop.boosts)
	Rewards.give(prof.data, { boosts = { drum = 5 } })
	local n = 0
	local last
	for _ = 1, 5 do
		local ok, code = light("drum")
		n += if ok then 1 else 0
		last = code
	end
	add(n == 4 and last == "MAX_TIME" and prof.data.shop.boosts.drum.charges == 1, "BO3 two hours at most", `{n} lit, then {last}, {prof.data.shop.boosts.drum.charges} kept`)

	-- One of a kind per team: a teammate (here a fake entry carrying the same profile id) lit it.
	local mate = Instance.new("Folder")
	mate.Name = "BoostMate"
	local provider = function(_e)
		return { mate }
	end
	table.insert(Boosts.teamOf, provider)
	local saveOf = Save.of
	Save.of = function(e)
		if e == mate then
			return { data = { shop = { boosts = { wind = { ["until"] = Boosts.now() + 600, charges = 0 } } } } }
		end
		return saveOf(e)
	end
	Rewards.give(prof.data, { boosts = { wind = 1 } })
	local ok6, c6 = light("wind")
	Save.of = saveOf
	table.remove(Boosts.teamOf, table.find(Boosts.teamOf, provider))
	add(not ok6 and c6 == "ALREADY_LIT" and prof.data.shop.boosts.wind.charges == 1, "BO6 teammate's lit one", `{c6}, charge kept {prof.data.shop.boosts.wind.charges}`)

	workspace:SetAttribute("MatchState", "Won")
	local okR, cR = light("wind")
	workspace:SetAttribute("MatchState", state)
	add(not okR and cR == "BAD_STATE", "results refuse", tostring(cR))

	-- FG1 for BoostLight: wrong types, long strings, NaN, extra arguments.
	local refusals = {}
	-- `n` is how many arguments the call sends (a nil counts).
	for _, args in { { n = 1, 5 }, { n = 1, string.rep("x", 10000) }, { n = 1, 0 / 0 }, { n = 1, nil }, { n = 2, "drum", "extra" }, { n = 1, "nope" } } do
		local _, code = light(table.unpack(args, 1, args.n))
		table.insert(refusals, tostring(code))
	end
	local allBad = refusals[1] == "BAD_ARGS" and refusals[2] == "BAD_ARGS" and refusals[3] == "BAD_ARGS" and refusals[4] == "BAD_ARGS" and refusals[5] == "BAD_ARGS" and refusals[6] == "BAD_BOOST"
	add(allBad, "FG1 BoostLight forged", table.concat(refusals, ","))

	-- FG3: 50 calls at once. The rate limit answers, charges never go negative.
	table.clear(prof.data.shop.boosts)
	Rewards.give(prof.data, { boosts = { bell = 2 } })
	Guard.refill(p)
	local rate, lit = 0, 0
	for _ = 1, 50 do
		local ok, code = Boosts.handler(p, "bell")
		if ok then
			lit += 1
		elseif code == "RATE" then
			rate += 1
		end
	end
	add(rate > 0 and lit <= 2 and prof.data.shop.boosts.bell.charges >= 0, "FG3 fifty calls", `{lit} lit, {rate} RATE, charges {prof.data.shop.boosts.bell.charges}`)

	restore()
	Guard.refill(p)
	return out
end

---------------------------------------------------------------------------
-- FP, PK, FG (16.12, 16.15). FP1 and FP5 need two matches; FP2 and AN5 are greps (testing.md).

local function boostsIn(t: any, found: { [string]: boolean })
	if type(t) ~= "table" then
		return
	end
	for k, v in t do
		if k == "boosts" and type(v) == "table" then
			for id in v do
				found[id] = true
			end
		else
			boostsIn(v, found)
		end
	end
end

function checks.m7fair()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7fair/{name}`, detail))
	end

	local ok, bad = Shop.validate()
	add(ok, "validate shipped", table.concat(bad, "; "))
	local okOn, badOn = Shop.validate(nil, true)
	add(okOn, "validate with paid koban", table.concat(badOn, "; "))
	local forged = { { key = "drum_1", effects = { { kind = "damage", value = 1 } } }, { key = "drum_3", effects = { { kind = "reward_bonus", field = "range", value = 1 } } } }
	local okF, badF = Shop.validate(forged)
	add(not okF and #badF == 2, "FP1 rule: no in-match effect", `{#badF} refused`)
	local kobanSold = { { key = "koban_s", effects = { { kind = "reward_bonus", field = "koban", value = 1000 } } } }
	local okK = Shop.validate(kobanSold, false)
	add(not okK, "FP4 rule: koban never sold with the switch off", "")
	local okL = Shop.validate(kobanSold, true)
	add(not okL, "FP4 rule: koban sold only behind the policy flag", "")

	-- FP3: every boost a product sells is also earned by play.
	local earned = {}
	boostsIn({ Orders.DAILY, Orders.WEEKLY, Orders.WEEKLY_BONUS, Orders.PATH, Orders.GIFT, Orders.DAILY_BONUS }, earned)
	local missing = {}
	for _, row in Shop.rows do
		for _, e in row.effects do
			if e.kind == "boost_charges" and Shop.sold(row, true) and not earned[e.boost] then
				table.insert(missing, e.boost)
			end
		end
	end
	add(#missing == 0, "FP3 sold boosts are earned too", table.concat(missing, ","))

	-- FP4 with shipped data: every offered row that gives koban carries the policy flag, the Bell
	-- is not offered, and with all ids 0 nothing is live.
	local unflagged, live = {}, {}
	for _, row in Shop.rows do
		if Shop.sold(row) then
			for _, e in row.effects do
				if (e.field == "koban" and not row.paidKoban) or (e.kind == "boost_charges" and e.boost == "bell") then
					table.insert(unflagged, row.key)
				end
			end
		end
		local p = Products.byKey[row.key]
		if Shop.sold(row) and p and p.id ~= 0 then -- real ids only: Studio's mock gives every key one
			table.insert(live, row.key)
		end
	end
	local nonzero = {}
	for _, r in Products.list do
		if r.id ~= 0 then
			table.insert(nonzero, r.key)
		end
	end
	local packs = Shop.sold(Shop.byKey.koban_s) and Shop.sold(Shop.byKey.koban_m) and Shop.sold(Shop.byKey.koban_l)
	add(#unflagged == 0 and #live == 0 and #nonzero == 0 and Shop.PAID_KOBAN and packs and not Shop.sold(Shop.byKey.bell_1), "FP4 shipped catalog",
		`unflagged or bell {#unflagged}, packs sold {packs}, live {#live}, ids set {table.concat(nonzero, ",")}`)

	-- Every look a pass covers names a pass in the catalog; no paid look has a stat (FP6: data has none).
	local stat = {}
	for _, look in Cosmetics.list do
		for k in look do
			if k == "damage" or k == "range" or k == "hp" or k == "speed" or k == "cooldown" then
				table.insert(stat, look.id)
			end
		end
	end
	add(#stat == 0, "FP6 looks carry no stat", table.concat(stat, ","))

	-- FG5: nothing the client can see is named like a grant.
	local named = {}
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	for _, r in if remotes then remotes:GetChildren() else {} do
		local n = string.lower(r.Name)
		if string.find(n, "grant", 1, true) and r.Name ~= "ShopGranted" then
			table.insert(named, r.Name)
		elseif string.find(n, "give", 1, true) or string.find(n, "addkoban", 1, true) or string.find(n, "setscore", 1, true) then
			table.insert(named, r.Name)
		end
	end
	add(#named == 0, "FG5 no grant remotes", table.concat(named, ","))

	-- FG6: the client's view has no receipts and no ledger.
	local view = Schema.view(Template.new())
	add(view.ledger == nil and (view.shop == nil or view.shop.receipts == nil), "FG6 view hides receipts and ledger", "")
	return out
end

---------------------------------------------------------------------------
-- The Market's remotes (13.1): MarketGet, ShopIntent, DevPurchase, on the Studio mock.

function checks.m7catalog()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7catalog/{name}`, detail))
	end
	local M = Services.Market
	local p = me()
	local prof = mine()
	local restore = keep(prof)
	M.reset()
	local function call(h: any, ...): (boolean, string?, any)
		Guard.refill(p)
		local ok, code, _, data = h(p, ...)
		return ok, code, data
	end
	local getH = assert(Catalog.getHandler, "Catalog not started (lobby place only)")

	local ok, _, data = call(getH)
	local keys = {}
	for _, r in data.rows do
		keys[r.key] = r.kind
	end
	add(ok and keys.patron == "pass" and keys.drum_1 == "product" and keys.koban_s == "product" and keys.bell_1 == nil and keys.looks_storm == nil and keys.reroll_5 == nil,
		"MarketGet mock rows", `{#data.rows} rows`)

	local okI, _, dI = call(Catalog.intentHandler, "drum_1")
	add(okI and dI.kind == "product" and dI.id == M.idOf("drum_1"), "ShopIntent product", `id {dI and dI.id}`)
	local _, cBad = call(Catalog.intentHandler, "nope")
	local _, cLive = call(Catalog.intentHandler, "bell_1")
	add(cBad == "BAD_KEY" and cLive == "NOT_LIVE", "ShopIntent bad and not sold", `{cBad}, {cLive}`)

	M.setOwns(p.UserId, "patron", true)
	local _, cOwned = call(Catalog.intentHandler, "patron")
	M.setOwns(p.UserId, "patron", false)
	Passes.check(p, "patron")
	add(cOwned == "OWNED", "PS6 owned pass", tostring(cOwned))

	prof.data.shop.boosts.drum = { ["until"] = 0, charges = BoostData.BANK_CAP }
	local _, cFull = call(Catalog.intentHandler, "drum_1")
	add(cFull == "BANK_FULL", "bank full", tostring(cFull))
	table.clear(prof.data.shop.boosts)

	-- PK1: a restricted player sees no koban pack and gets POLICY.
	local was = Shop.PAID_KOBAN
	Shop.PAID_KOBAN = true
	-- The policy gated rows: three koban packs, 2x Koban and Luck. 2x Speed is not one.
	local function packs(data: any): number
		local n = 0
		for _, r in data.rows do
			if Shop.policyGated(Shop.byKey[r.key]) then
				n += 1
			end
		end
		return n
	end
	local function has(data: any, key: string): boolean
		for _, r in data.rows do
			if r.key == key then
				return true
			end
		end
		return false
	end
	Services.Policy.set(p.UserId, "ArePaidRandomItemsRestricted", true)
	local _, _, dR = call(getH)
	local _, cPol = call(Catalog.intentHandler, "koban_s")
	Services.Policy.set(p.UserId, "ArePaidRandomItemsRestricted", false)
	local _, _, dU = call(getH)
	add(packs(dR) == 0 and has(dR, "speed_2x") and cPol == "POLICY" and packs(dU) == 5, "PK1 restricted", `{cPol}, gated rows {packs(dR)} then {packs(dU)}`)

	-- PK3: a failed lookup counts as restricted.
	Services.Policy.fail(true)
	local _, _, dF = call(getH)
	local _, cFail = call(Catalog.intentHandler, "koban_s")
	Services.Policy.fail(false)
	add(packs(dF) == 0 and cFail == "POLICY", "PK3 failed lookup", `{cFail}, packs {packs(dF)}`)

	-- PK2: restricted and holding bought koban, a call is refused and nothing is charged.
	local RecruitServer = require(ServerScriptService.Server.Lobby.Recruit)
	local paidWas = prof.data.lifetime.paidKoban
	prof.data.lifetime.paidKoban = 1000
	Services.Policy.set(p.UserId, "ArePaidRandomItemsRestricted", true)
	local kobanWas = prof.data.wallet.koban
	local sceneWas = p:GetAttribute("Scene") -- DevChecks runs as Match; a call is a lobby request
	p:SetAttribute("Scene", "Lobby")
	local _, cCall = call(RecruitServer.callHandler, "scroll_fire", 1)
	p:SetAttribute("Scene", sceneWas)
	Services.Policy.set(p.UserId, "ArePaidRandomItemsRestricted", false)
	prof.data.lifetime.paidKoban = paidWas
	add(cCall == "POLICY" and prof.data.wallet.koban == kobanWas, "PK2 call refused", `{cCall}, koban {kobanWas} to {prof.data.wallet.koban}`)
	Shop.PAID_KOBAN = was

	-- DevPurchase: a product through the real handler, a pass through the real finish path.
	local devH = Catalog.devHandler
	if devH then
		local before = Boosts.charges(prof.data, "drum")
		Guard.refill(p)
		devH(p, "drum_1", true)
		Guard.refill(p)
		devH(p, "drum_3", false)
		local saveGap = Passes.GAP
		Passes.GAP = 0.05
		Guard.refill(p)
		devH(p, "looks_ink", true)
		local t0 = os.clock()
		while (Boosts.charges(prof.data, "drum") == before or not Passes.has(prof.data, "looks_ink")) and os.clock() - t0 < 5 do
			task.wait(0.1)
		end
		Passes.GAP = saveGap
		add(Boosts.charges(prof.data, "drum") == before + 1 and Passes.has(prof.data, "looks_ink"), "DevPurchase", `drum +{Boosts.charges(prof.data, "drum") - before}, ink {Passes.has(prof.data, "looks_ink")}`)
	else
		add(false, "DevPurchase", "not created (needs Studio and the mock market)")
	end

	M.reset()
	restore()
	Passes.refresh(p)
	return out
end

---------------------------------------------------------------------------
-- The owner's passes (MON-2, A460 to A462): Luck, 2x Koban, 2x Speed, on the Studio mock. Dev
-- place (it uses both the lobby's recruit and the match's speed).

function checks.m7paid()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7paid/{name}`, detail))
	end
	local M = Services.Market
	local p = me()
	local prof = mine()
	local restore = keep(prof)
	local sceneWas = p:GetAttribute("Scene")
	M.reset()

	local stray = Shop.validate({ { key = "patron", effects = { { kind = "match_speed" } } } }, true)
	local bare = Shop.validate({ { key = "luck", tab = "passes", effects = { { kind = "luck" } } } }, true)
	add(not stray and not bare and (Shop.validate()), "each override on its own row only", `stray {stray}, unflagged luck {bare}`)

	local fine, txt = true, {}
	for _, id in Recruit.TABLE_IDS do
		local base, up = Recruit.TABLES[id], Recruit.weightsOf(id, true)
		local sum = 0
		for _, w in up do
			sum += w
			fine = fine and w >= 0
		end
		fine = fine and sum == Recruit.TOTAL and up.Legendary >= base.Legendary
		table.insert(txt, `{id} E {up.Epic} L {up.Legendary}`)
	end
	add(fine and Recruit.weightsOf("standard", true).Legendary == 450, "luck weights", table.concat(txt, ", "))

	-- The odds the server sends are the holder's, and never the boosted ones when restricted.
	local RecruitServer = require(ServerScriptService.Server.Lobby.Recruit)
	p:SetAttribute("Scene", "Lobby")
	local function get(): any
		Guard.refill(p)
		local _, _, _, data = RecruitServer.getHandler(p)
		return data
	end
	local function shows(state: any, lucky: boolean): boolean
		local want = Recruit.oddsList(state.next, state.scrollId, lucky)
		for i, o in want do
			if math.abs(o.bp - state.odds[i].bp) > 1e-9 then
				return false
			end
		end
		return state.lucky == lucky
	end
	M.setOwns(p.UserId, "luck", true)
	local holder = get()
	Services.Policy.set(p.UserId, "ArePaidRandomItemsRestricted", true)
	local restricted = get()
	Services.Policy.set(p.UserId, "ArePaidRandomItemsRestricted", false)
	M.setOwns(p.UserId, "luck", false)
	local plain = get()
	add(shows(holder, true) and shows(restricted, false) and shows(plain, false), "luck odds shown", `holder {holder.lucky}, restricted {restricted.lucky}, none {plain.lucky}`)

	local function grant(double: boolean): (any, any)
		local d = Template.new()
		local result = Rewards.grant(d, { matchId = pid(), mapId = "crow_pine_pass", difficultyId = "normal", wavesCleared = 12, waveMax = 12, won = true, friends = 0, placed = {}, playtime = 500, kobanDouble = double })
		return result, d
	end
	local one, d1 = grant(false)
	local two, d2 = grant(true)
	add(two.koban == one.koban * 2 and two.passKoban == one.koban and d2.wallet.koban - d1.wallet.koban == one.koban
		and d2.lifetime.paidKoban == one.koban and (d1.lifetime.paidKoban or 0) == 0, "2x koban", `{one.koban} then {two.koban}, paid {d2.lifetime.paidKoban}`)

	local Speed = require(ServerScriptService.Server.Match.Speed)
	Speed.reset()
	local okNo, codeNo = Speed.request(p, true)
	M.setOwns(p.UserId, "speed_2x", true)
	local okYes = Speed.request(p, true)
	local fast = workspace:GetAttribute("MatchSpeed")
	local inWave, inVote = Speed.steps("Wave"), Speed.steps("Vote")
	M.setOwns(p.UserId, "speed_2x", false)
	Passes.check(p, "speed_2x")
	Speed.recheck({ p })
	add(not okNo and codeNo == "NO_PASS" and okYes and fast == 2 and inWave == 2 and inVote == 1 and workspace:GetAttribute("MatchSpeed") == 1,
		"2x speed", `no pass {codeNo}, on {fast}, steps wave {inWave} vote {inVote}, last holder gone {workspace:GetAttribute("MatchSpeed")}`)

	M.reset()
	restore()
	Passes.refresh(p)
	p:SetAttribute("Scene", sceneWas)
	return out
end

return { api = api, checks = checks, order = { "m7receipts", "m7passes", "m7boosts", "m7fair", "m7catalog", "m7paid" } }
