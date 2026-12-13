-- The only client file that calls MarketplaceService (m7-spec 10.4, 14.3): the price a player
-- sees and Roblox's own purchase dialog. It grants nothing: the server's receipt handler does.
-- In Studio with the mock market (Remotes.DevPurchase exists) the dialog is skipped.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Prompt = {}

local prices: { [number]: string } = {} -- per session
local cancelled = {} -- listeners: fn(id) when a dialog closes without a purchase

local function mock(): RemoteEvent?
	if not RunService:IsStudio() then
		return nil
	end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	return remotes and remotes:FindFirstChild("DevPurchase") :: RemoteEvent?
end

-- done(text) with the Robux glyph and the player's own price. kind: "pass" | "product".
function Prompt.price(id: number, kind: string, done: (string) -> ())
	if mock() then
		done("TEST")
		return
	end
	if prices[id] then
		done(prices[id])
		return
	end
	task.spawn(function()
		local ok, info = pcall(function()
			local t = if kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
			return MarketplaceService:GetProductInfoAsync(id, t)
		end)
		if ok and type(info) == "table" and info.PriceInRobux then
			prices[id] = `{utf8.char(0xE002)} {info.PriceInRobux}`
			done(prices[id])
		end
	end)
end

function Prompt.buy(key: string, id: number, kind: string)
	local dev = mock()
	if dev then
		dev:FireServer(key, true)
		return
	end
	if kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, id)
	else
		MarketplaceService:PromptProductPurchase(Players.LocalPlayer, id)
	end
end

function Prompt.onCancel(fn: (number) -> ())
	table.insert(cancelled, fn)
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, bought)
	if userId == Players.LocalPlayer.UserId and not bought then
		for _, fn in cancelled do
			task.spawn(fn, productId)
		end
	end
end)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who, passId, bought)
	if who == Players.LocalPlayer and not bought then
		for _, fn in cancelled do
			task.spawn(fn, passId)
		end
	end
end)

return Prompt
