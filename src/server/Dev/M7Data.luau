-- M7 S1 checks (m7-spec 16.2 D1 to D10 and RG4): pure data and the profile pipeline.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local Checks = require(script.Parent.Checks)
local Shared = ReplicatedStorage.Shared
local Clan = require(Shared.Clan)
local Training = require(Shared.Training)
local Oath = require(Shared.Oath)
local Orders = require(Shared.Orders)
local Ranks = require(Shared.Ranks)
local Boosts = require(Shared.Boosts)
local Products = require(Shared.Products)
local Shop = require(Shared.Shop)
local Cosmetics = require(Shared.Cosmetics)
local ClanNames = require(Shared.ClanNames)
local Telemetry = require(Shared.Telemetry)
local Core = ServerScriptService.Server.Core
local Schema = require(Core.Profile.Schema)
local Template = require(Core.Profile.Template)

local line = Checks.line
local api, checks = {}, {}

-- shop validate
function api.shop(op: string?)
	local ok, bad = Shop.validate()
	return { ok = ok, problems = bad, paidKoban = Shop.PAID_KOBAN, op = op }
end

function checks.m7data()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7data/{name}`, detail))
	end

	local t = { Clan.total(2), Clan.total(5), Clan.total(10), Clan.total(20) }
	add(t[1] == 150 and t[2] == 900 and t[3] == 3150 and t[4] == 11400, "D1 clan totals", table.concat(t, ","))

	add(Clan.stipend(2) == 140 and Clan.stipend(25) == 600 and Clan.stipend(60) == 600, "D2 stipend", `{Clan.stipend(2)},{Clan.stipend(25)},{Clan.stipend(60)}`)

	local c = { Training.cost("steel", 0), Training.cost("steel", 4), Training.cost("steel", 9), Training.cost("steel", 24), Training.cost("purse", 0),
		Training.cost("steel", 0, Oath.thrift({ art_thrift = 5 })) }
	add(c[1] == 300 and c[2] == 440 and c[3] == 710 and c[4] == 2950 and c[5] == 200 and c[6] == 240, "D3 training cost", table.concat(c, ","))

	local function team(...)
		local list = {}
		for i, r in { ... } do
			table.insert(list, { name = `p{i}`, upgrades = { steel = r } })
		end
		return list
	end
	local b = { Training.banner(team(12, 3, 0), "normal").steel, Training.banner(team(12, 3, 0), "hard").steel,
		Training.banner(team(12, 3, 0), "nightfall").steel, Training.banner(team(40), "hard").steel, Training.banner({}, "normal").steel }
	add(b[1] == 10 and b[2] == 12 and b[3] == 12 and b[4] == 25 and b[5] == 0, "D4 banner", table.concat(b, ","))

	add(Oath.marks(20) == 5 and Oath.marks(31) == 16, "D5 marks", `{Oath.marks(20)},{Oath.marks(31)}`)

	local ctx = { element = "Fire", ownsElement = true, forgeSeen = true, hard = false, map2 = true }
	local same, grouped, noHard = true, true, true
	for day = 20000, 20199 do
		local a, z = Orders.pickDaily(123456, day, ctx), Orders.pickDaily(123456, day, ctx)
		same = same and table.concat(a, ",") == table.concat(z, ",") and #a == 3
		local seen = {}
		for _, id in a do
			local row = Orders.byId[id]
			grouped = grouped and not seen[row.group]
			seen[row.group] = true
			noHard = noHard and id ~= "d_hard"
		end
	end
	add(same and grouped and noHard, "D6 picker", `same {same}, one per group {grouped}, never d_hard {noHard}`)

	add(Orders.week(4) == 1 and Orders.week(10) == 1 and Orders.week(11) == 2 and Orders.weekEnds(1) == 11 * Orders.DAY, "D7 week math", `{Orders.week(4)},{Orders.week(10)},{Orders.week(11)}`)

	local ok1 = Shop.validate()
	local damage = { { key = "drum_1", effects = { { kind = "damage" } } } }
	local coins = { { key = "koban_s", effects = { { kind = "reward_bonus", field = "koban", value = 1 } } } }
	local ok2 = Shop.validate(damage)
	local ok3 = Shop.validate(coins, false)
	local ok4 = Shop.validate(nil, true)
	add(ok1 and not ok2 and not ok3 and ok4, "D8 shop validate", `shipped {ok1}, damage row {ok2}, sold koban row {ok3}, switch on {ok4}`)

	local seen, unique, zero = {}, true, true
	for _, row in Products.list do
		unique = unique and not seen[row.key]
		seen[row.key] = true
		zero = zero and row.id == 0
	end
	for _, id in Products.BADGES do
		zero = zero and id == 0
	end
	add(unique and zero, "D9 product keys", `unique {unique}, every id 0 {zero}, {#Products.list} rows`)

	local unl, once, looks = {}, true, {}
	for _, u in Clan.UNLOCKS do
		once = once and not unl[u.id]
		unl[u.id] = true
		if u.look and not Cosmetics.byId[u.look] then
			table.insert(looks, u.look)
		end
	end
	for _, row in Orders.PATH do
		for _, id in row.reward.looks or {} do
			if not Cosmetics.byId[id] then
				table.insert(looks, id)
			end
		end
	end
	for _, tr in Training.TRACKS do
		once = once and unl[tr.unlock] == true
	end
	add(once and #looks == 0, "D10 unlock ids", `once and known {once}, missing looks {table.concat(looks, ",")}`)

	-- FP3 as data: every sold boost can also be earned.
	local earned = {}
	for _, list in { Orders.WEEKLY, Orders.PATH, Orders.GIFT, { { reward = Orders.DAILY_BONUS }, { reward = Orders.WEEKLY_BONUS } } } do
		for _, row in list do
			for id in (row.reward or row).boosts or {} do
				earned[id] = true
			end
		end
	end
	add(earned.drum == true and earned.wind == true and earned.bell == true, "FP3 boosts earned", `drum {earned.drum}, wind {earned.wind}, bell {earned.bell}`)

	add(#ClanNames.first == 24 and #ClanNames.second == 24 and ClanNames.label("crow|pine") == "Crow Pine Clan" and ClanNames.label("crow|<script>") == nil,
		"clan names", `{#ClanNames.first} x {#ClanNames.second}`)
	add(#Ranks.BOARDS == 3 and Ranks.honor("ember_pass", "nightfall") == 5 and Ranks.store("honor", 7, true) == "LBS_honor_w7_v1" and #Boosts.list == 3 and #Telemetry.ONBOARDING == 12,
		"tables", `honor top {Ranks.honor("ember_pass", "nightfall")}`)

	-- RG4: an M6 save with no M7 fields loads, reconciles, validates and stays v1.
	local old = Template.new()
	old.quests, old.upgrades, old.shop, old.progress.weekly, old.progress.lb = nil, nil, nil, nil, nil
	old.social.referrals, old.ledger.mail, old.inbox = nil, nil, nil
	old.clan.marks, old.clan.unlocks = nil, nil
	old.wallet.koban = 4321
	local loaded, why = Schema.load(HttpService:JSONDecode(HttpService:JSONEncode(old)), 1)
	add(loaded ~= nil and loaded.wallet.koban == 4321 and loaded.quests.daily.rerolls == 0 and loaded.quests.daily.bonus == false
		and loaded.progress.weekly.honor == 0 and loaded.shop.spent == 0 and loaded.social.referrals == 0 and Template.VERSION == 1,
		"RG4 M6 save", why or "loaded")

	-- A bad M7 value gets the smallest fix and the profile still loads.
	local bad = Template.new()
	bad.upgrades = { steel = -3, art_order = 9, made_up = 2 }
	bad.quests.gift.day = 12
	bad.shop.boosts = { drum = { ["until"] = -1, charges = 100000 } }
	local fixed, fwhy = Schema.load(bad, 1)
	add(fixed ~= nil and fixed.upgrades.steel == 0 and fixed.upgrades.art_order == 1 and fixed.upgrades.made_up == 2 and fixed.quests.gift.day == 6
		and fixed.shop.boosts.drum.charges == 9999 and fixed.shop.boosts.drum["until"] == 0, "repair", fwhy or "fixed")

	local v = Schema.view(Template.new())
	add(v.quests ~= nil and v.upgrades ~= nil and v.inbox ~= nil and v.shop.boosts ~= nil and v.shop.receipts == nil and v.ledger == nil, "FG6 view", "no receipts, no ledger")
	return out
end

return { api = api, checks = checks, order = { "m7data" } }
