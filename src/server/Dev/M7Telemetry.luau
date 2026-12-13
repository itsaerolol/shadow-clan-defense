-- M7 S21 checks (m7-spec 16.14): name limits, once-only onboarding, and the Guard listener that
-- turns a remote's wallet change into economy events. AN1 to AN3 are played by hand and read
-- with `analytics dump`.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Shared = ReplicatedStorage.Shared
local T = require(Shared.Telemetry)
local Training = require(Shared.Training)
local Oath = require(Shared.Oath)
local Cosmetics = require(Shared.Cosmetics)
local Core = ServerScriptService.Server.Core
local Services = require(Core.Services)
local Telemetry = require(Core.Telemetry)
local Guard = require(Core.Guard)
local Save = require(Core.Save)

local line = Checks.line
local checks = {}

function checks.m7telemetry()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7telemetry/{name}`, detail))
	end

	local funnels = 1 -- onboarding
	for _ in T.FUNNELS do
		funnels += 1
	end
	local skus = #T.SKUS + #Training.TRACKS + #Oath.ARTS + #Cosmetics.SLOTS
	add(#T.CURRENCIES <= 5 and #T.TRANSACTIONS <= 20 and skus <= 100 and funnels <= 10, "AN4 limits",
		`{#T.CURRENCIES} currencies, {#T.TRANSACTIONS} types, {skus} skus, {funnels} funnels`)

	local p = assert(Players:GetPlayers()[1], "no player")
	local prof = assert(Save.of(p), "no profile")
	local data = prof.data
	local A = Services.Analytics

	local ob = data.flags.ob
	data.flags.ob = nil
	A.clear()
	Telemetry.step(p, "first_call")
	Telemetry.step(p, "first_call")
	Telemetry.step(p, "lobby_ready")
	local log = A.dump()
	add(#log == 2 and log[1].step == 8 and log[2].step == 1 and data.flags.ob == 129, "onboarding once", `{#log} rows, ob {data.flags.ob}`)
	data.flags.ob = ob

	-- A stand-in for GiftClaim and one for TrainBuy, through the real Guard.
	local koban = data.wallet.koban
	ob = data.flags.ob
	A.clear()
	local gift = Guard.wrap("GiftClaim", { args = {}, member = false }, function()
		data.wallet.koban += 50
		return true
	end)
	local buy = Guard.wrap("TrainBuy", { args = { "string" }, member = false }, function()
		data.wallet.koban -= 30
		return true
	end)
	Guard.refill(p)
	gift(p)
	buy(p, "steel")
	local seen = {}
	for _, row in A.dump() do
		if row.kind == "economy" then
			table.insert(seen, `{row.flow} {row.sku} {row.amount} {row.balance}`)
		end
	end
	add(seen[1] == `source gift 50 {koban + 50}` and seen[2] == `sink train_steel 30 {koban + 20}`, "remote economy", table.concat(seen, "; "))
	data.wallet.koban = koban
	data.flags.ob = ob

	A.clear()
	Guard.refill(p)
	local forged = Guard.wrap("GiftClaim", { args = {}, member = false }, function()
		return false, "LOCKED"
	end)
	forged(p)
	local f = A.dump()[1]
	add(f ~= nil and f.name == "forged" and f.fields[1] == "LOCKED" and f.fields[2] == "GiftClaim", "forged", f and f.name or "nothing")
	A.clear()
	Save.main:touch(prof)
	return out
end

return { checks = checks, order = { "m7telemetry" } }
