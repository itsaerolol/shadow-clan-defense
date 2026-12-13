-- M4 S2 checks (m4-spec 6.6 to 6.8): the load pipeline as pure functions. P8, P9, P11 here;
-- the same ids run again through the store in S3.
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Profile = ServerScriptService.Server.Core.Profile
local Template = require(Profile.Template)
local Schema = require(Profile.Schema)

local line = Checks.line
local checks = {}

function checks.schema()
	local out = {}
	local t = Template.new()
	local ok, why = Schema.validate(t)
	table.insert(out, line(ok, "schema/template validates", why or "ok"))
	table.insert(out, line(t.wallet.koban == 200 and t.units.owned.u1.id == "kaen" and t.loadout.slots[5] == "", "schema/template values", `koban {t.wallet.koban}, slots {table.concat(t.loadout.slots, ",")}`))
	local text = HttpService:JSONEncode(t)
	table.insert(out, line(#text < 4000, "schema/template size", `{#text} characters`))

	-- P8: version 0 fixture, coins at the top and no clan.
	local v0 = { coins = 350, units = Template.new().units, loadout = Template.new().loadout }
	local d8, w8 = Schema.load(v0, 0)
	table.insert(out, line(d8 ~= nil and d8.wallet.koban == 350 and d8.coins == nil and d8.clan and d8.clan.level == 1 and d8.quests and d8.shop, "schema/P8 migration", w8 or `koban {d8 and d8.wallet.koban}`))

	-- P9: unknown key kept, missing flags filled.
	local v1 = Template.new()
	v1.future = { x = 1 }
	v1.flags = nil
	local d9, w9 = Schema.load(v1, 1)
	table.insert(out, line(d9 ~= nil and d9.future and d9.future.x == 1 and type(d9.flags) == "table", "schema/P9 reconcile keeps unknown keys", w9 or "ok"))

	-- P11: broken wallet refused.
	local bad = Template.new()
	bad.wallet = "lots"
	local d11, w11 = Schema.load(bad, 1)
	table.insert(out, line(d11 == nil and w11 ~= nil, "schema/P11 broken data refused", w11 or "accepted"))

	-- Loadout naming a unit not owned: validate refuses it, load empties the slot (M5 repair,
	-- A127); a released starter is not put back.
	local lo = Template.new()
	lo.loadout.slots[1] = "u99"
	local refused = not Schema.validate(lo)
	local dl0 = Schema.load(lo, 1)
	local dl = if refused and dl0 and dl0.loadout.slots[1] == "" then nil else dl0
	local rel = Template.new()
	rel.units.owned.u4 = nil
	rel.loadout.slots[4] = ""
	local dr = Schema.load(rel, 1)
	table.insert(out, line(dl == nil and dr ~= nil and dr.units.owned.u4 == nil, "schema/loadout and collections", `bad slot refused by validate, emptied by load {dl == nil}, released unit stays gone {dr and dr.units.owned.u4 == nil}`))

	-- Fractional or negative counts refused; newer migration missing refused.
	local frac = Template.new()
	frac.wallet.koban = 10.5
	local neg = Template.new()
	neg.clan.xp = -1
	table.insert(out, line(Schema.load(frac, 1) == nil and Schema.load(neg, 1) == nil, "schema/whole counts", "10.5 koban and -1 xp refused"))

	-- View (6.7): wallet and units in, ledger, meta and receipts out.
	local view = Schema.view(Template.new())
	table.insert(out, line(view.wallet and view.units and view.ledger == nil and view.meta == nil and (view.shop == nil or view.shop.receipts == nil), "schema/view", "no ledger, meta or shop"))
	return out
end

return { checks = checks, order = { "schema" } }
