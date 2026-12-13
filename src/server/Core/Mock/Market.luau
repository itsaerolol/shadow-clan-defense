--!strict
-- Mock purchases (m7-spec 14.4): every key with id 0 gets a fake id so the whole flow runs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Products = require(ReplicatedStorage.Shared.Products)

local Market = {}

local FAKE = 9100000
local handler: ((any) -> any)? = nil
local passHandlers: { (any, number, boolean) -> () } = {}
local owned: { [string]: boolean } = {}
local failing = 0

function Market.idOf(key: string): number
	for i, row in Products.list do
		if row.key == key then
			return if row.id ~= 0 then row.id else FAKE + i
		end
	end
	return 0
end

function Market.keyOf(id: number): string?
	for _, row in Products.list do
		if Market.idOf(row.key) == id then
			return row.key
		end
	end
	return nil
end

function Market.ownsPass(userId: number, passId: number): boolean
	if failing > 0 then
		failing -= 1
		error("mock ownsPass failed", 0)
	end
	return owned[`{userId}:{passId}`] == true
end

function Market.setReceiptHandler(fn: (any) -> any)
	handler = fn
end

function Market.onPassPrompt(fn: (any, number, boolean) -> ())
	table.insert(passHandlers, fn)
end

-- Test extras.
function Market.receipt(userId: number, key: string, purchaseId: string?): any
	return {
		PlayerId = userId, ProductId = Market.idOf(key), PurchaseId = purchaseId or HttpService:GenerateGUID(false),
		CurrencySpent = 0, PlaceIdWherePurchased = game.PlaceId,
	}
end

-- Calls the registered handler and returns its decision, or "no handler".
function Market.deliver(receipt: any): any
	if not handler then
		return "no handler"
	end
	return handler(receipt)
end

function Market.setOwns(userId: number, key: string, on: boolean)
	owned[`{userId}:{Market.idOf(key)}`] = if on then true else nil
end

function Market.failOwns(n: number)
	failing = n
end

function Market.finishPass(player: any, key: string, bought: boolean)
	for _, fn in passHandlers do
		task.spawn(fn, player, Market.idOf(key), bought)
	end
end

function Market.reset()
	table.clear(owned)
	failing = 0
end

return Market
