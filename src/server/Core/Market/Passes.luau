-- Game passes and what they entitle (m7-spec 10.7). Nothing is written as owned for good:
-- `shop.passes[key] = true` is only the last known answer, used when the web call fails, so a
-- Roblox outage does not strip a Patron. A successful `false` clears it, so a refund or the end of
-- a trial takes the pass away cleanly. Entitlements are read live from that answer:
--   patron      the seal (attribute Patron), the Blessing (Match/Rewards), one more Order reroll
--               a day (rerollBonus), the patron looks
--   looks_*     the right to wear that pass's looks
--   luck        better call odds (Lobby/Recruit), never for a restricted player
--   koban_2x    double match reward koban (Match/Rewards)
--   speed_2x    the match speed switch (Match/Speed; attribute Speed2x shows the button)
-- Checked on join and again at each use that matters: match end (Match/Rewards refreshes it each
-- wave), an Order reroll and equipping a pass look (callers use `check`).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Shared.Products)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Core = script.Parent.Parent
local Services = require(Core.Services)
local Save = require(Core.Save)
local Remotes = require(Core.Remotes)

local Passes = {}

Passes.TRIES = 3 -- a pass bought while playing: ownership asked again up to this many times
Passes.GAP = 2 -- s between those tries
-- fn(profile, key, owned): the cached answer changed.
Passes.onChanged = {} :: { (any, string, boolean) -> () }
-- fn(profile, key, entry): a pass was bought while playing (the team feed may say so).
Passes.onBought = {} :: { (any, string, Instance?) -> () }

Passes.keys = {} :: { string }
for _, row in Products.list do
	if row.kind == "pass" then
		table.insert(Passes.keys, row.key)
	end
end

local ShopGranted = Remotes.event("ShopGranted") -- (key, got) server to client

local function userIdOf(entry: Instance): number
	return Save.userIdOf(entry)
end

-- Passes the client is told about by an attribute on the player.
local FLAGS = { patron = "Patron", speed_2x = "Speed2x" }

local function setCached(prof: any, key: string, owned: boolean)
	local was = prof.data.shop.passes[key] == true
	prof.data.shop.passes[key] = if owned then true else nil
	if FLAGS[key] and prof.entry and prof.entry.Parent then
		prof.entry:SetAttribute(FLAGS[key], owned)
	end
	if was ~= owned then
		Save.main:touch(prof)
		for _, fn in Passes.onChanged do
			local ok, err = pcall(fn, prof, key, owned)
			if not ok then
				warn(`[passes] onChanged: {err}`)
			end
		end
	end
end

-- The last known answer, no yield.
function Passes.has(data: any, key: string): boolean
	return data ~= nil and data.shop.passes[key] == true
end

-- Asks Roblox (yields), updates the cache, and returns the answer. A failed call keeps the cache.
-- Returns owned, and whether the call worked.
function Passes.check(entry: Instance, key: string): (boolean, boolean)
	local id = Services.Market.idOf(key)
	local ok, owns = pcall(Services.Market.ownsPass, userIdOf(entry), id)
	local prof = Save.of(entry) -- after the call: it yields, and the profile may have gone
	if not prof then
		return false, ok
	end
	if not ok then
		return Passes.has(prof.data, key), false
	end
	setCached(prof, key, owns == true)
	return owns == true, true
end

-- Every pass, on join and when asked.
function Passes.refresh(entry: Instance)
	for _, key in Passes.keys do
		Passes.check(entry, key)
	end
	local prof = Save.of(entry)
	if prof and entry.Parent then
		for key, attribute in FLAGS do
			entry:SetAttribute(attribute, Passes.has(prof.data, key))
		end
	end
end

-- Extra free Order rerolls a day from passes (the Orders slice reads it).
function Passes.rerollBonus(data: any): number
	return if Passes.has(data, "patron") then 1 else 0
end

-- May this profile wear this look now? Owned, unlocked, or covered by a pass it holds. Pass
-- looks are never written as owned. "" (the default) always may.
function Passes.mayWear(data: any, lookId: string): boolean
	if lookId == "" then
		return true
	end
	local look = Cosmetics.byId[lookId]
	if not look then
		return false
	end
	if look.source == "pass" then
		return Passes.has(data, look.pass)
	end
	return data.shop.cosmetics.owned[lookId] == true
end

-- What is worn, slot by slot: a pass look whose pass is gone shows as the default, while its id
-- stays saved in `equipped`, so it returns with the pass (PS3).
function Passes.worn(data: any): { [string]: string }
	local out = {}
	for slot, id in data.shop.cosmetics.equipped do
		out[slot] = if type(id) == "string" and Passes.mayWear(data, id) then id else ""
	end
	return out
end

-- A pass prompt closed (PromptGamePassPurchaseFinished, or the mock's finishPass). Never grants
-- on the client's word: only on Roblox's own answer, asked up to TRIES times.
function Passes.finished(player: any, passId: number, bought: boolean)
	if not bought or typeof(player) ~= "Instance" then
		return
	end
	local key = Services.Market.keyOf(passId)
	if not key or not table.find(Passes.keys, key) then
		return
	end
	for i = 1, Passes.TRIES do
		local owned = Passes.check(player, key)
		if owned then
			local prof = Save.of(player)
			if prof then
				if player:IsA("Player") and player.Parent then
					ShopGranted:FireClient(player, key, { pass = key })
				end
				for _, fn in Passes.onBought do
					pcall(fn, prof, key, player)
				end
			end
			return
		end
		if i < Passes.TRIES then
			task.wait(Passes.GAP)
		end
	end
end

local started = false
function Passes.start()
	if started then
		return
	end
	started = true
	Services.Market.onPassPrompt(Passes.finished)
	-- On join: once the profile is in.
	local Players = game:GetService("Players")
	local function watch(p: Player)
		local function go()
			if p:GetAttribute("ProfileReady") then
				task.spawn(Passes.refresh, p)
			end
		end
		p:GetAttributeChangedSignal("ProfileReady"):Connect(go)
		go()
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
end

return Passes
