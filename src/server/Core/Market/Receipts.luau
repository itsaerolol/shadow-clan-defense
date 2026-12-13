-- The receipt handler (m7-spec 10.5). One for the whole game, set once by Boot on every place.
-- The grant and the record of the grant are in the same profile and are saved by the same write,
-- under the session lock: that is what makes a repeat delivery safe.
--
--   1 the player is in this server, else NotProcessedYet (Roblox calls again on their next join)
--   2 wait up to WAIT seconds for the profile
--   3 the ProductId is a known row (retired rows still resolve), else NotProcessedYet and a warn
--   4 PurchaseId already recorded and saved: PurchaseGranted
--   5 recorded but not yet saved: straight to the save (8)
--   6 one frame, no yield: grant the bundle, record the id (oldest dropped past 100), spent + 1.
--     The profile must still validate, else it is put back and NotProcessedYet
--   7 ShopGranted to the player and the onGranted hooks (the team feed)
--   8 force a save and wait: anything but "ok" is NotProcessedYet (the id in memory stops a second
--     grant in this session; a lost lock means another server grants it once)
--   9 PurchaseGranted
-- Nothing here reads the price, the scene, the party, a cap or a policy flag (FP8).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Shared.Products)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Core = script.Parent.Parent
local Services = require(Core.Services)
local Save = require(Core.Save)
local Rewards = require(Core.Rewards)
local Remotes = require(Core.Remotes)
local Schema = require(Core.Profile.Schema)
local Template = require(Core.Profile.Template)

local Receipts = {}

Receipts.WAIT = 30 -- s for the profile (step 2)
Receipts.POLL = 0.25
-- fn(profile, key, got, entry?): after a grant (step 7). The team feed adds its `bought` line here.
Receipts.onGranted = {} :: { (any, string, any, Instance?) -> () }
-- The last decisions, newest last (checks read them).
Receipts.log = {} :: { { purchaseId: string, key: string?, decision: string, why: string? } }

local GRANTED = Enum.ProductPurchaseDecision.PurchaseGranted
local NOT_YET = Enum.ProductPurchaseDecision.NotProcessedYet

-- [profile] = { [purchaseId] = true }: granted in this session, the save not yet confirmed.
local unsaved = setmetatable({}, { __mode = "k" }) :: { [any]: { [string]: boolean } }

local ShopGranted = Remotes.event("ShopGranted") -- (key, got) server to client

local function note(purchaseId: string, key: string?, decision: string, why: string?)
	table.insert(Receipts.log, { purchaseId = purchaseId, key = key, decision = decision, why = why })
	if #Receipts.log > 50 then
		table.remove(Receipts.log, 1)
	end
end

-- The entry of a player or bot on this server, or nil.
local function entryOf(userId: number): Instance?
	local p = Players:GetPlayerByUserId(userId)
	if p then
		return p
	end
	local prof = Save.main and Save.main:get(userId)
	return prof and prof.entry
end

-- Steps 1 and 2. A profile that is leaving or lost takes no new grant: its last write may already
-- be on its way without it.
local function profileOf(userId: number): any
	local t0 = os.clock()
	while true do
		local prof = Save.main and Save.main:get(userId)
		if prof then
			if prof.lost or prof.releaseQueued or prof.leaving then
				return nil
			end
			return prof
		end
		if not entryOf(userId) or os.clock() - t0 >= Receipts.WAIT then
			return nil
		end
		task.wait(Receipts.POLL)
	end
end

local function recorded(data: any, purchaseId: string): boolean
	return table.find(data.shop.receipts, purchaseId) ~= nil
end

-- Step 6, in one frame. Returns what was added, or nil and why.
local function grant(prof: any, row: any, purchaseId: string): (any, string?)
	local before = Schema.copy(prof.data)
	local data = prof.data
	local got = Rewards.give(data, row.bundle or {}, "receipt")
	local koban = row.bundle and row.bundle.koban
	if type(koban) == "number" and koban > 0 then
		-- 10.9: only ever written by a koban product, which only sells with the switch on.
		data.lifetime.paidKoban = (data.lifetime.paidKoban or 0) + math.floor(koban)
	end
	local list = data.shop.receipts
	table.insert(list, purchaseId)
	while #list > Template.CAPS.receipts do
		table.remove(list, 1)
	end
	data.shop.spent = (data.shop.spent or 0) + 1
	local ok, why = Schema.validate(data)
	if not ok then
		prof.data = before
		return nil, why or "invalid"
	end
	return got, nil
end

-- The handler. Never throws on bad input: a fault is NotProcessedYet, and Roblox delivers again.
function Receipts.process(info: any): Enum.ProductPurchaseDecision
	local purchaseId = tostring(info and info.PurchaseId or "")
	local userId = tonumber(info and info.PlayerId) or 0
	local productId = tonumber(info and info.ProductId) or 0
	if purchaseId == "" then
		note(purchaseId, nil, "NotProcessedYet", "no purchase id")
		return NOT_YET
	end

	local prof = profileOf(userId)
	if not prof then
		note(purchaseId, nil, "NotProcessedYet", "no profile here")
		return NOT_YET
	end

	local key = Services.Market.keyOf(productId)
	local row = key and Products.byKey[key]
	if not key or not row or row.kind ~= "product" then
		warn(`[receipt] unknown product {productId} for user {userId} ({purchaseId}): nothing granted`)
		pcall(Services.Analytics.custom, entryOf(userId), "receipt_unknown", productId, nil)
		note(purchaseId, nil, "NotProcessedYet", "unknown product")
		return NOT_YET
	end

	local pending = unsaved[prof]
	if recorded(prof.data, purchaseId) and not (pending and pending[purchaseId]) then
		note(purchaseId, key, "PurchaseGranted", "already saved")
		return GRANTED -- step 4
	end

	if not recorded(prof.data, purchaseId) then
		local got, why = grant(prof, row, purchaseId)
		if not got then
			warn(`[receipt] {key} for user {userId} ({purchaseId}) refused: the profile would not validate ({why})`)
			note(purchaseId, key, "NotProcessedYet", `invalid {why}`)
			return NOT_YET
		end
		pending = pending or {}
		unsaved[prof] = pending
		pending[purchaseId] = true
		-- Step 7: the player has it now.
		Save.main:touch(prof)
		local entry = prof.entry
		if entry and entry:IsA("Player") and entry.Parent then
			ShopGranted:FireClient(entry, key, got)
		end
		for _, fn in Receipts.onGranted do
			local ok, err = pcall(fn, prof, key, got, entry)
			if not ok then
				warn(`[receipt] onGranted: {err}`)
			end
		end
		if entry and entry:IsA("Player") and got.koban then
			pcall(Services.Analytics.economy, entry, "source", "koban", got.koban, prof.data.wallet.koban or 0, "IAP", key)
		end
	end

	-- Step 8.
	local result = Save.main:saveNow(prof, "checkpoint")
	if result ~= "ok" then
		note(purchaseId, key, "NotProcessedYet", `save {result}`)
		return NOT_YET
	end
	if pending then
		pending[purchaseId] = nil
	end
	note(purchaseId, key, "PurchaseGranted", nil)
	return GRANTED
end

-- A key offered for sale right now: in the shop, sold, not retired, with a live id (in Studio
-- the mock market's fake id counts). Catalog's MarketGet and ShopIntent read it.
function Receipts.sold(key: string): boolean
	local row = Shop.byKey[key]
	local p = Products.byKey[key]
	return row ~= nil and p ~= nil and not p.retired and Shop.sold(row) and Services.Market.idOf(key) ~= 0
end

local started = false
function Receipts.start()
	if started then
		return
	end
	started = true
	Services.Market.setReceiptHandler(function(info)
		local ok, decision = pcall(Receipts.process, info)
		if not ok then
			warn(`[receipt] handler error: {decision}`)
			return NOT_YET
		end
		return decision
	end)
end

return Receipts
