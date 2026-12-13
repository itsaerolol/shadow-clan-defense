--!strict
-- Real purchases (m7-spec 14.4). Only Core calls MarketplaceService on the server. A key with
-- id 0 is not live: nothing is asked of Roblox for it.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Shared.Products)

local Market = {}

function Market.idOf(key: string): number
	local row = Products.byKey[key]
	return if row then row.id else 0
end

function Market.keyOf(id: number): string?
	for _, row in Products.list do
		if row.id == id and id ~= 0 then
			return row.key
		end
	end
	return nil
end

-- May throw, as the web call does: callers use pcall.
function Market.ownsPass(userId: number, passId: number): boolean
	if passId == 0 or userId <= 0 then
		return false
	end
	return MarketplaceService:UserOwnsGamePassAsync(userId, passId)
end

-- One handler for the whole game. fn(receiptInfo) returns an Enum.ProductPurchaseDecision.
function Market.setReceiptHandler(fn: (any) -> any)
	MarketplaceService.ProcessReceipt = fn
end

-- fn(player, passId, wasPurchased), when a pass prompt closes.
function Market.onPassPrompt(fn: (Player, number, boolean) -> ())
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(fn)
end

return Market
