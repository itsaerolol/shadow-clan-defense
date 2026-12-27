-- Analytics (m7-spec 15). The only caller of Services.Analytics. It listens where the game has
-- one door already (Guard for every remote, Market for receipts, the profile's arrival), so a
-- handler needs no analytics code. Lobby/Analytics and Match/Analytics add the moments with no
-- remote. Nothing here changes a profile except flags.ob (the onboarding steps sent, as bits).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage.Shared
local T = require(Shared.Telemetry)
local Cosmetics = require(Shared.Cosmetics)
local Core = script.Parent
local Services = require(Core.Services)
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Rewards = require(Core.Rewards)

local Telemetry = {}

local function profileOf(e: Instance): any
	return Save.of(e)
end

local function dataOf(e: Instance): any
	local prof = profileOf(e)
	return prof and prof.data
end

---------------------------------------------------------------------------
-- The calls

-- One onboarding step, once per player ever.
function Telemetry.step(e: Instance, name: string)
	local prof = profileOf(e)
	local i = T.ONBOARDING_STEP[name]
	if not prof or not i then
		return
	end
	local flags = prof.data.flags
	local sent = if type(flags.ob) == "number" then flags.ob else 0
	local bit = bit32.lshift(1, i - 1)
	if bit32.band(sent, bit) ~= 0 then
		return
	end
	flags.ob = bit32.bor(sent, bit)
	Save.main:touch(prof)
	Services.Analytics.onboarding(e, i, name)
end

function Telemetry.sent(e: Instance, name: string): boolean
	local data = dataOf(e)
	local i = T.ONBOARDING_STEP[name]
	local sent = data and data.flags.ob
	return i ~= nil and type(sent) == "number" and bit32.band(sent, bit32.lshift(1, i - 1)) ~= 0
end

function Telemetry.funnel(e: Instance, funnel: string, session: string, name: string)
	local i = table.find(T.FUNNELS[funnel] or {}, name)
	if i then
		Services.Analytics.funnel(e, funnel, session, i, name)
	end
end

-- amount above 0 is a source, below 0 a sink. balance: after the change.
function Telemetry.economy(e: Instance, currency: string, amount: number, balance: number, transaction: string, sku: string)
	if amount ~= 0 then
		Services.Analytics.economy(e, if amount > 0 then "source" else "sink", currency, math.abs(amount), balance, transaction, sku)
	end
end

function Telemetry.custom(e: Instance, name: string, value: number?, fields: { any }?)
	Services.Analytics.custom(e, name, value, fields)
end

function Telemetry.progression(e: Instance, path: string, status: string, level: number)
	Services.Analytics.progression(e, path, status, level)
end

---------------------------------------------------------------------------
-- Remotes (every one passes Core/Guard)

local shopSession: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any
local stipends: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any

local function shop(e: Instance, name: string)
	if not shopSession[e] then
		if name ~= "market_open" then
			return
		end
		shopSession[e] = `{Save.userIdOf(e)}-{HttpService:GenerateGUID(false)}`
		Telemetry.funnel(e, "shop", shopSession[e], name)
	elseif name ~= "market_open" then
		Telemetry.funnel(e, "shop", shopSession[e], name)
	end
end

local function snapshot(data: any): any
	local inbox = {}
	for _, item in data.inbox or {} do
		inbox[item.id] = item.kind
	end
	return {
		koban = data.wallet.koban or 0,
		iron = data.items.stacks.iron or 0,
		marks = data.clan.marks or 0,
		level = data.clan.level,
		slots = table.clone(data.loadout.slots),
		inbox = inbox,
	}
end

local INBOX = {
	welcome = { "Onboarding", "welcome" },
	order = { "Gameplay", "order" },
}

-- Where a gain came from: transaction type and SKU.
local function source(remote: string, args: { any }, before: any): (string?, string?)
	if remote == "GiftClaim" then
		return "TimedReward", "gift"
	elseif remote == "OrderClaim" then
		return "Gameplay", if args[1] == "story" then "path" else "order"
	elseif remote == "OrderClaimAll" then
		return "Gameplay", "order"
	elseif remote == "InboxClaim" then
		local row = INBOX[before.inbox[args[1]]]
		return if row then row[1] else "TimedReward", if row then row[2] else "gift"
	elseif remote == "OathRenew" then
		return "Gameplay", "oath"
	end
	return nil, nil
end

local function sink(remote: string, args: { any }): string?
	if remote == "TrainBuy" then
		return `train_{args[1]}`
	elseif remote == "ForgeCraft" or remote == "ForgeTemper" then
		return "forge"
	elseif remote == "ArtBuy" then
		return `art_{args[1]}`
	elseif remote == "LooksBuy" then
		local row = Cosmetics.byId[args[1]]
		return if row then `look_{row.slot}` else nil
	elseif remote == "GateReinforce" then
		return "gate_reinforce"
	elseif remote == "GatePostBuy" then
		return "gate_post"
	elseif remote == "GateChoose" then
		return "gate_choose"
	elseif remote == "RecruitChoose" then
		return "recruit_choose"
	end
	return nil
end

local function money(e: Instance, remote: string, args: { any }, before: any, data: any, result: any)
	local level = data.wallet.koban or 0
	local stipend = stipends[data] or 0
	stipends[data] = nil
	local koban = level - before.koban - stipend
	local running = before.koban
	local function log(currency: string, amount: number, balance: number, transaction: string?, sku: string?)
		if amount ~= 0 and transaction and sku then
			Telemetry.economy(e, currency, amount, balance, transaction, sku)
		end
	end
	if (remote == "RecruitCall" or remote == "GateCall") and result and result.spent then
		-- The price goes out, then the refund for extra copies comes back.
		running -= result.spent
		log("koban", -result.spent, running, "Shop", `{if remote == "GateCall" then "gate_call" else "call"}_{args[2]}`)
		log("koban", koban + result.spent, running + koban + result.spent, "Gameplay", "copy_refund")
	elseif koban < 0 then
		log("koban", koban, running + koban, "Shop", sink(remote, args))
	else
		log("koban", koban, running + koban, source(remote, args, before))
	end
	log("koban", stipend, level, "Gameplay", "level_up")
	for _, currency in { "iron", "marks" } do
		local now = if currency == "iron" then (data.items.stacks.iron or 0) else (data.clan.marks or 0)
		local delta = now - before[currency]
		if delta < 0 then
			log(currency, delta, now, "Shop", sink(remote, args))
		else
			log(currency, delta, now, source(remote, args, before))
		end
	end
end

local CLAIMS = { GiftClaim = true, OrderClaim = true, OrderClaimAll = true, InboxClaim = false }

local function after(e: Instance, remote: string, args: { any }, before: any, result: any)
	local data = dataOf(e)
	if not data then
		return
	end
	money(e, remote, args, before, data, result)
	if remote == "RecruitCall" or remote == "RecruitChoose" then
		Telemetry.step(e, "first_call")
	elseif remote == "LoadoutSet" then
		for _, uid in data.loadout.slots do
			if uid ~= "" and not table.find(before.slots, uid) then
				Telemetry.step(e, "squad_changed")
				break
			end
		end
	elseif remote == "PlaceUnit" then
		Telemetry.step(e, "first_place")
	elseif CLAIMS[remote] then
		if data.wallet.koban ~= before.koban or data.clan.level ~= before.level or (data.items.stacks.iron or 0) ~= before.iron then
			Telemetry.step(e, "first_order_claim")
		end
	elseif remote == "TrainBuy" then
		Telemetry.custom(e, "train_bought", (data.upgrades or {})[args[1]] or 0, { args[1] })
	elseif remote == "OathRenew" then
		Telemetry.custom(e, "oath_renewed", (data.clan.marks or 0) - before.marks, { args[1] })
	elseif remote == "OrderReroll" then
		Telemetry.custom(e, "order_reroll", 1, { args[1] })
	elseif remote == "BoostLight" then
		Telemetry.custom(e, "boost_lit", 1, { args[1], e:GetAttribute("Scene") or "", #Players:GetPlayers() })
	end
end

local WATCHED = {
	RecruitCall = true, RecruitChoose = true, LoadoutSet = true, PlaceUnit = true, GiftClaim = true, OrderClaim = true, OrderClaimAll = true,
	InboxClaim = true, TrainBuy = true, ArtBuy = true, OathRenew = true, OrderReroll = true, BoostLight = true,
	ForgeCraft = true, ForgeTemper = true, LooksBuy = true, MarketGet = true, ShopIntent = true,
	GateCall = true, GateChoose = true, GateReinforce = true, GatePostBuy = true,
}

local function watch(e: Instance, remote: string, args: { any }): ((boolean, any) -> ())?
	if not WATCHED[remote] then
		return nil
	end
	if remote == "ShopIntent" then
		shop(e, "card_tap")
	end
	local data = dataOf(e)
	local before = data and snapshot(data)
	if data then
		stipends[data] = nil
	end
	return function(ok: boolean, result: any)
		if not ok or not before then
			return
		end
		if remote == "MarketGet" then
			shop(e, "market_open")
		elseif remote == "ShopIntent" then
			shop(e, "prompt_shown")
		else
			after(e, remote, args, before, result)
		end
	end
end

---------------------------------------------------------------------------
-- Receipts, saves, arrivals

local function receipt(info: any, decision: any)
	local e = Players:GetPlayerByUserId(info.PlayerId)
	if not e then
		return
	end
	local key = Services.Market.keyOf(info.ProductId)
	if not key then
		Telemetry.custom(e, "receipt_unknown", 1, { "product" })
	elseif decision == Enum.ProductPurchaseDecision.PurchaseGranted then
		Telemetry.custom(e, "receipt_granted", 1, { key })
		shop(e, "granted")
	else
		Telemetry.custom(e, "receipt_deferred", 1, { key })
	end
end

local function utcDay(t: number): number
	return math.floor(t / 86400)
end

-- A player whose profile is in: the steps that only mark where they are.
function Telemetry.arrived(e: Instance)
	local data = dataOf(e)
	if not data then
		return
	end
	local scene = e:GetAttribute("Scene")
	if scene == "Lobby" then
		Telemetry.step(e, "lobby_ready")
	elseif scene == "Match" then
		if Telemetry.sent(e, "match_arrived") and (data.progress.stats.matches or 0) >= 1 then
			Telemetry.step(e, "second_match")
		end
		Telemetry.step(e, "match_arrived")
	end
	if (data.meta.sessions or 0) > 1 and utcDay(data.meta.created or 0) < utcDay(Services.Clock.now()) then
		Telemetry.step(e, "day2_return")
	end
end

local function follow(p: Player)
	local function ready()
		if p:GetAttribute("ProfileReady") then
			Telemetry.arrived(p)
		end
	end
	p:GetAttributeChangedSignal("ProfileReady"):Connect(ready)
	p:GetAttributeChangedSignal("Scene"):Connect(ready)
	p:GetAttributeChangedSignal("SaveState"):Connect(function()
		if p:GetAttribute("SaveState") == "failing" then
			Telemetry.custom(p, "save_failing")
		end
	end)
	ready()
end

local started = false
function Telemetry.start()
	if started then
		return
	end
	started = true
	Guard.watch = watch
	Guard.onForged = function(e: Instance, remote: string, code: string)
		Telemetry.custom(e, "forged", 1, { code, remote })
	end
	local paid = Rewards.onClanLevel
	Rewards.onClanLevel = function(data: any, from: number, to: number): number
		local n = paid(data, from, to)
		stipends[data] = (stipends[data] or 0) + n
		return n
	end
	local handle = Services.Market.setReceiptHandler
	Services.Market.setReceiptHandler = function(fn: (any) -> any)
		handle(function(info: any): any
			local decision = fn(info)
			local ok, err = pcall(receipt, info, decision)
			if not ok then
				warn(`[telemetry] receipt: {err}`)
			end
			return decision
		end)
	end
	Players.PlayerAdded:Connect(follow)
	for _, p in Players:GetPlayers() do
		follow(p)
	end
end

return Telemetry
