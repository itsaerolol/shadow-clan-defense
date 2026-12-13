-- M7 S17 and S18 hooks and checks (m7-spec 11, 9.2, 10.3): the team feed and looks.
--   feed               the last 20 lines sent
--   feed thanks <seq>  FeedThanks as the local player
--   looks [buy <id> | equip <slot> <id>]   the real handlers, then the saved looks
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Shared = require(ReplicatedStorage.Shared.Feed)
local Core = ServerScriptService.Server.Core
local Feed = require(Core.Feed)
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Schema = require(Core.Profile.Schema)
local Template = require(Core.Profile.Template)
local Wardrobe = require(Core.Wardrobe)

local line = Checks.line
local api, checks = {}, {}

local function me(): Player
	return assert(Players:GetPlayers()[1], "no player")
end

function api.feed(op: string?, n: any)
	if op == "thanks" then
		Guard.refill(me())
		local ok, code = Feed.handler(me(), tonumber(n))
		return { ok = ok, code = code }
	end
	local out = {}
	for _, l in Feed.sent do
		table.insert(out, { seq = l.seq, kind = l.kind, userId = l.userId, args = l.args, team = l.team })
	end
	return out
end

function api.looks(op: string?, a: string?, b: string?)
	local shop = ServerScriptService.Server:FindFirstChild("Lobby")
	local reply: any = nil
	if op and shop then
		local LooksShop = require(shop.LooksShop)
		Guard.refill(me())
		local ok, code
		if op == "buy" then
			ok, code = LooksShop.buyHandler(me(), a :: string)
		elseif op == "equip" then
			ok, code = LooksShop.equipHandler(me(), a :: string, b or "")
		end
		reply = { ok = ok, code = code }
	end
	local prof = assert(Save.of(me()), "no profile")
	return { reply = reply, koban = prof.data.wallet.koban, cosmetics = prof.data.shop.cosmetics, worn = Wardrobe.worn(prof.data) }
end

function checks.m7social()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `m7social/{name}`, detail))
	end
	local function nameOf(id: number): string
		return `P{id}`
	end

	-- Every feed kind writes a sentence; unknown kinds and boosts write nothing.
	local bad = {}
	local args = { steel = 1, gates = 2, chest = 3, ceiling = 10, other = 2, boost = "drum", n = 3, minutes = 30, to = 2, map = "ember_pass", difficulty = "hard", level = 12 }
	for _, kind in Shared.KINDS do
		local text = Shared.text({ kind = kind, userId = 1, args = args }, nameOf)
		if not text or string.find(text, "%", 1, true) and kind ~= "friends" and kind ~= "boost" and kind ~= "patron" then
			table.insert(bad, kind)
		end
	end
	add(#bad == 0 and Shared.text({ kind = "nope", userId = 1 }, nameOf) == nil and Shared.text({ kind = "boost", userId = 1, args = { boost = "nope" } }, nameOf) == nil,
		"feed text", `bad: {table.concat(bad, ", ")}`)

	-- Buy and equip on a plain profile table.
	local d = Template.new()
	d.wallet.koban = 2000
	local ok1, c1 = Wardrobe.buy(d, "crest_wave")
	local ok2, c2 = Wardrobe.buy(d, "crest_wave")
	local ok3, c3 = Wardrobe.buy(d, "crest_flame")
	local ok4, c4 = Wardrobe.buy(d, "crest_pines")
	local ok5, c5 = Wardrobe.buy(d, "nope")
	add(ok1 and d.wallet.koban == 500 and c1 == nil and not ok2 and c2 == "OWNED" and not ok3 and c3 == "NO_KOBAN" and not ok4 and c4 == "NOT_FOR_SALE" and not ok5 and c5 == "BAD_LOOK",
		"looks buy", `koban {d.wallet.koban}, {c2} {c3} {c4} {c5}`)

	local e1 = Wardrobe.equip(d, "crest", "crest_wave")
	local e2, k2 = Wardrobe.equip(d, "crest", "crest_flame")
	local e3, k3 = Wardrobe.equip(d, "title", "crest_wave")
	local e4, k4 = Wardrobe.equip(d, "hat", "crest_wave")
	local e5, k5 = Wardrobe.equip(d, "crest", "crest_goldcrow")
	add(e1 and not e2 and k2 == "NOT_OWNED" and not e3 and k3 == "BAD_LOOK" and not e4 and k4 == "BAD_SLOT" and not e5 and k5 == "NOT_OWNED" and Schema.validate(d),
		"looks equip", `{k2} {k3} {k4} {k5}`)

	-- PS3: a pass look shows only while the pass does; the saved id stays.
	d.shop.passes.patron = true
	local e6 = Wardrobe.equip(d, "crest", "crest_goldcrow")
	local on = Wardrobe.worn(d).crest
	d.shop.passes.patron = nil
	local off = Wardrobe.worn(d).crest
	add(e6 and on == "crest_goldcrow" and off == "" and d.shop.cosmetics.equipped.crest == "crest_goldcrow",
		"pass look", `on {on}, off '{off}'`)

	-- Every crest shape has a glyph on the client (names match Marks "Crest_<shape>").
	local shapes = { wave = true, flame = true, peak = true, fan = true, leaf = true, star = true, pines = true, crow = true, oath = true, sun = true, moon = true, seal = true, thorn = true, ink = true, brush = true }
	local missing = {}
	for _, row in Cosmetics.list do
		if row.slot == "crest" and not shapes[row.shape] then
			table.insert(missing, row.id)
		end
	end
	add(#missing == 0, "crest shapes", table.concat(missing, ", "))

	-- Rate: 6 lines at once, 4 sent; a fifth "thanks" is dropped, the others wait.
	local before = #Feed.sent
	Feed.clear()
	local ids = {}
	for i = 1, 5 do
		table.insert(ids, Feed.post("level", -999, { level = i }))
	end
	local dropped = Feed.post("thanks", -999, { to = -998 })
	local sentNow = 0
	for _, l in Feed.sent do
		if l.userId == -999 then
			sentNow += 1
		end
	end
	Feed.clear()
	add(sentNow == 4 and #ids == 5 and dropped == nil, "feed rate", `sent {sentNow} of 5, thanks dropped {tostring(dropped == nil)}, was {before}`)
	return out
end

return { api = api, checks = checks, order = { "m7social" } }
