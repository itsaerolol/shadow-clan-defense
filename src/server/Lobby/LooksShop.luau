-- LooksBuy and LooksEquip (m7-spec 13.1): lobby only. Nothing from the client carries a price.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Core = script.Parent.Parent.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Scene = require(Core.Scene)
local Wardrobe = require(Core.Wardrobe)
local Passes = require(Core.Market.Passes)

local LooksShop = {}

local function profileOf(e: Instance): (any, string?)
	if Scene.get(e) ~= "Lobby" then
		return nil, "BAD_STATE"
	end
	local prof = Save.of(e)
	if not prof then
		return nil, "NO_PROFILE"
	end
	if prof.releaseQueued or prof.lost or Save.main.closing then
		return nil, "BAD_STATE" -- would not be saved
	end
	return prof, nil
end

local function reply(e: Instance, prof: any)
	Save.main:touch(prof)
	Wardrobe.publish(e)
	return true, nil, nil, nil, { cosmetics = table.clone(prof.data.shop.cosmetics), koban = prof.data.wallet.koban }
end

function LooksShop.buy(e: Instance, id: string)
	local prof, code = profileOf(e)
	if not prof then
		return false, code
	end
	local ok, why, text = Wardrobe.buy(prof.data, id)
	if not ok then
		return false, why, id, text
	end
	Save.main:enqueue(prof, "checkpoint")
	return reply(e, prof)
end

function LooksShop.equip(e: Instance, slot: string, id: string)
	local prof, code = profileOf(e)
	if not prof then
		return false, code
	end
	-- A pass look asks Roblox again (10.7). The call yields, so the profile is read again after.
	local row = Cosmetics.byId[id]
	if row and row.source == "pass" then
		Passes.check(e, row.pass)
		prof, code = profileOf(e)
		if not prof then
			return false, code
		end
	end
	local ok, why, text = Wardrobe.equip(prof.data, slot, id)
	if not ok then
		return false, why, `{slot} {id}`, text
	end
	return reply(e, prof)
end

LooksShop.buyHandler = Guard.wrap("LooksBuy", { args = { "string" }, member = false, profile = true }, LooksShop.buy)
LooksShop.equipHandler = Guard.wrap("LooksEquip", { args = { "string", "string" }, member = false, profile = true }, LooksShop.equip)

return LooksShop
