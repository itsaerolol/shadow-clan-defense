-- The Market's server side (m7-spec 10.4, 13.1): MarketGet, ShopIntent and, in Studio with the
-- mock market only, DevPurchase. Started by Lobby/Start: the Market is not on the match HUD.
--   MarketGet()          ok, code, text, { rows = { { key, id, kind } } }: rows offered now (sold,
--                        a live id, or a mock id in Studio), less the policy gated rows (koban, Luck) for a restricted player
--   ShopIntent(key)      ok, code, text, { id, kind }: a courtesy check, not a gate. The receipt
--                        handler accepts any valid product at any time (10.5)
--   DevPurchase(key, accept)  Studio mock only: stands in for Roblox's dialog. A product goes
--                        through the real receipt handler; a pass is owned in the mock, then the
--                        real prompt-finished path asks the mock again
-- Looks, banked boosts and owned passes come to the client in the ProfileSync view.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Products = require(ReplicatedStorage.Shared.Products)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Core = script.Parent.Parent
local Services = require(Core.Services)
local Save = require(Core.Save)
local Guard = require(Core.Guard)
local Remotes = require(Core.Remotes)
local Policy = require(Core.Policy)
local Boosts = require(Core.Boosts)
local Passes = require(script.Parent.Passes)
local Receipts = require(script.Parent.Receipts)

local Catalog = {}

-- Is the row offered to this player now? (no yield)
local function offered(entry: Instance, row: any): boolean
	if not Receipts.sold(row.key) then
		return false
	end
	if Shop.policyGated(row) and entry:IsA("Player") and Policy.paidRandomRestricted(entry) then
		return false
	end
	return true
end

function Catalog.get(entry: Instance): (boolean, string?, string?, string?, any)
	local rows = {}
	for _, row in Shop.rows do
		if offered(entry, row) then
			local p = Products.byKey[row.key]
			table.insert(rows, { key = row.key, id = Services.Market.idOf(row.key), kind = p.kind })
		end
	end
	return true, nil, nil, nil, { rows = rows }
end

function Catalog.intent(entry: Instance, key: string): (boolean, string?, string?, string?, any)
	local row = Shop.byKey[key]
	local p = Products.byKey[key]
	if not row or not p or p.retired then
		return false, "BAD_KEY", key
	end
	if not Receipts.sold(key) then
		return false, "NOT_LIVE", key
	end
	if Shop.policyGated(row) and entry:IsA("Player") and Policy.paidRandomRestricted(entry) then
		return false, "POLICY", key
	end
	local prof = Save.of(entry)
	if not prof then
		return false, "NO_PROFILE"
	end
	if p.kind == "pass" then
		local owned = Passes.check(entry, key) -- yields: Roblox's answer, or the cache on failure
		if owned then
			return false, "OWNED", key
		end
	else
		for _, e in row.effects do
			if e.kind == "boost_charges" and Boosts.bankFull(prof.data, e.boost) then
				return false, "BANK_FULL", e.boost
			end
		end
	end
	return true, nil, nil, nil, { id = Services.Market.idOf(key), kind = p.kind }
end

-- Studio, mock market only.
function Catalog.devPurchase(entry: Instance, key: string, accept: boolean): (boolean, string?, string?)
	local p = Products.byKey[key]
	if not p then
		return false, "BAD_KEY", key
	end
	if not accept then
		return true -- the player cancelled: nothing happens, as with Roblox's dialog
	end
	local M = Services.Market :: any
	if p.kind == "pass" then
		M.setOwns(Save.userIdOf(entry), key, true)
		M.finishPass(entry, key, true)
	else
		task.spawn(M.deliver, M.receipt(Save.userIdOf(entry), key))
	end
	return true
end

-- Whether DevPurchase may exist here: Studio and the mock market, never a published game (FG5).
function Catalog.devAllowed(): boolean
	return RunService:IsStudio() and Services.mock.rest == true
end

local started = false
function Catalog.start()
	if started then
		return
	end
	started = true
	local getH = Guard.wrap("MarketGet", { args = {}, member = false, profile = true }, Catalog.get)
	local intentH = Guard.wrap("ShopIntent", { args = { "string" }, member = false, profile = true }, Catalog.intent)
	Catalog.getHandler, Catalog.intentHandler = getH, intentH
	Remotes.func("MarketGet").OnServerInvoke = function(player, ...)
		return getH(player, ...)
	end
	Remotes.func("ShopIntent").OnServerInvoke = function(player, ...)
		return intentH(player, ...)
	end
	if Catalog.devAllowed() then
		local devH = Guard.wrap("DevPurchase", { args = { "string", "boolean" }, member = false, profile = true }, Catalog.devPurchase)
		Catalog.devHandler = devH
		Remotes.event("DevPurchase").OnServerEvent:Connect(function(player, ...)
			devH(player, ...)
		end)
	end
end

return Catalog
