-- M5 S1 data checks (m5-spec 13.2 C1 to C4, C6; 13.6 B7): pure, no match needed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Checks = require(script.Parent.Checks)
local Shared = ReplicatedStorage.Shared
local Units = require(Shared.Units)
local Rarity = require(Shared.Rarity)
local Strings = require(Shared.Strings)

local line = Checks.line
local api, checks = {}, {}

-- The 3.4 tables as the spec prints them: { buy, {upgrade costs}, {damage}, {range}, {cooldown},
-- trait per tier as text, {Coins per Ref or false} }. Commons keep M2's rows (m2-spec 4.2).
local SPEC = {
	okibi = { 350, { 250, 400, 700 }, { 10, 14, 20, 28 }, { 15, 16, 17, 19 }, { 1.2, 1.1, 1.0, 0.9 }, { "burn 12 3", "burn 18 3", "burn 26 3.5", "burn 36 4" }, { 13.3, 14.2, 13.4, 13.4 } },
	noroshi = { 600, { 450, 650, 950 }, { 14, 20, 28, 40 }, { 16, 17, 18, 20 }, { 1.0, 0.95, 0.9, 0.8 }, { "aura 0.1 10", "aura 0.13 11", "aura 0.16 12", "aura 0.2 14" }, false },
	hinowa = { 950, { 700, 1000, 1400 }, { 40, 58, 82, 115 }, { 17, 18, 19, 21 }, { 1.5, 1.4, 1.3, 1.2 }, { "splash 7 burn 14 3", "splash 7.5 burn 20 3", "splash 8 burn 28 3.5", "splash 9 burn 38 4" }, { 8.7, 9.8, 9.8, 9.4 } },
	oroshi = { 450, { 300, 450, 800 }, { 64, 96, 146, 230 }, { 26, 28, 30, 32 }, { 2.4, 2.3, 2.2, 2.0 }, { "", "", "", "" }, { 16.9, 18.0, 18.1, 17.4 } },
	tsumuji = { 600, { 450, 650, 950 }, { 22, 33, 46, 66 }, { 15, 16, 17, 18 }, { 0.8, 0.75, 0.7, 0.6 }, { "chain 2", "chain 2", "chain 3", "chain 3" }, { 11.9, 13.0, 12.5, 11.6 } },
	nowaki = { 900, { 650, 900, 1300 }, { 13, 19, 28, 42 }, { 16, 17, 18, 19 }, { 0.3, 0.27, 0.24, 0.2 }, { "chain 2", "chain 2", "chain 3", "chain 3" }, { 12.4, 13.2, 11.5, 9.8 } },
	tsubute = { 400, { 300, 450, 750 }, { 62, 94, 144, 224 }, { 13, 14, 15, 16 }, { 1.7, 1.6, 1.5, 1.4 }, { "", "", "", "" }, { 11.0, 11.9, 12.0, 11.9 } },
	jinari = { 550, { 400, 600, 900 }, { 24, 34, 48, 68 }, { 15, 16, 17, 18 }, { 1.6, 1.5, 1.4, 1.2 }, { "stun 0.6", "stun 0.7", "stun 0.8", "stun 1" }, false },
	ishizue = { 1000, { 700, 1000, 1400 }, { 44, 64, 92, 130 }, { 16, 17, 18, 19 }, { 1.8, 1.7, 1.6, 1.5 }, { "splash 8 stun 0.5", "splash 8.5 stun 0.6", "splash 9 stun 0.7", "splash 10 stun 0.8" }, { 16.4, 18.1, 18.8, 18.9 } },
	sazanami = { 450, { 300, 450, 800 }, { 18, 26, 38, 56 }, { 15, 16, 17, 18 }, { 0.9, 0.85, 0.8, 0.7 }, { "splash 5.5", "splash 6", "splash 6.5", "splash 7" }, { 10.2, 11.1, 11.5, 11.4 } },
	mizore = { 550, { 400, 600, 900 }, { 14, 20, 28, 40 }, { 17, 18, 19, 20 }, { 1.1, 1.0, 0.9, 0.8 }, { "mark 0.1 4", "mark 0.13 4", "mark 0.16 5", "mark 0.2 5" }, false },
	yunagi = { 900, { 650, 900, 1300 }, { 20, 29, 41, 58 }, { 18, 19, 20, 22 }, { 1.2, 1.1, 1.0, 0.9 }, { "splash 7 slow 0.4 3", "splash 7.5 slow 0.45 3.5", "splash 8 slow 0.5 4", "splash 9 slow 0.55 4" }, { 21.6, 23.5, 23.9, 23.3 } },
}

local function g(x: number): string
	return string.format("%g", x)
end

-- The trait words of a tier, in the SPEC column's form.
local function traitText(t): string
	local parts = {}
	if t.splash then
		table.insert(parts, `splash {g(t.splash)}`)
	end
	if t.slow then
		table.insert(parts, `slow {g(t.slow)} {g(t.slowTime)}`)
	end
	if t.burn then
		table.insert(parts, `burn {g(t.burn)} {g(t.burnTime)}`)
	end
	if t.chain then
		table.insert(parts, `chain {t.chain}`)
	end
	if t.stun then
		table.insert(parts, `stun {g(t.stun)}`)
	end
	if t.mark then
		table.insert(parts, `mark {g(t.mark)} {g(t.markTime)}`)
	end
	if t.aura then
		table.insert(parts, `aura {g(t.aura)} {g(t.auraRadius)}`)
	end
	return table.concat(parts, " ")
end

-- 3.4's measures. Single: DPS on one oni, burn always on. Ref: splash counts 2.5 oni (Wave 2.2),
-- a chain jump lands 70% of the time, a burn lands 60% of the time on each oni it can reach.
local function measures(u, tier: number): (number, number, number)
	local t = u.levels[tier]
	local hit = t.damage / t.cooldown
	local single = hit + (t.burn or 0)
	local targets = if t.splash then (if u.role == "Wave" then 2.2 else 2.5) else 1
	local ref = hit * targets
	if t.chain then
		local f, sum = u.chainFalloff or 0.7, 0
		for j = 1, t.chain do
			sum += f ^ j * 0.7
		end
		ref = hit * (1 + sum)
	end
	if t.burn then
		ref += t.burn * targets * (t.burnTime / t.cooldown) * 0.6
	end
	local spent = u.cost
	for i = 2, tier do
		spent += u.levels[i].cost
	end
	return single, ref, spent
end
api.unitMeasures = measures

-- B7: 3.4's Ref and Coins per Ref from data, one line per unit and tier.
function api.balancePrint(): string
	local out = {}
	for _, u in Units.list do
		for tier = 1, 4 do
			local single, ref, spent = measures(u, tier)
			table.insert(out, string.format("%s T%d single %.1f ref %.1f spent %d coins/ref %.1f", u.id, tier, single, ref, spent, spent / ref))
		end
	end
	return table.concat(out, "\n")
end

function checks.m5data()
	local out = {}
	-- C1 roster shape
	local grid, ids, tiersOk = {}, {}, true
	for _, u in Units.list do
		grid[u.element .. ":" .. u.rarity] = (grid[u.element .. ":" .. u.rarity] or 0) + 1
		ids[u.id] = (ids[u.id] or 0) + 1
		if #u.levels ~= 4 then
			tiersOk = false
		end
		for i = 2, 4 do
			if type(u.levels[i].cost) ~= "number" then
				tiersOk = false
			end
		end
	end
	local gridOk, uniq = true, true
	for _, el in { "Fire", "Wind", "Earth", "Water" } do
		for _, r in Rarity.ORDER do
			if grid[el .. ":" .. r] ~= 1 then
				gridOk = false
			end
		end
	end
	for _, n in ids do
		if n ~= 1 then
			uniq = false
		end
	end
	-- Every unit with a chain names its falloff (no default in Towers; review L6).
	local chainOk = true
	for _, u in Units.list do
		for _, lv in u.levels do
			if lv.chain and type(u.chainFalloff) ~= "number" then
				chainOk = false
			end
		end
	end
	table.insert(out, line(#Units.list == 16 and gridOk and uniq and tiersOk and chainOk, "m5data/C1 roster shape", `{#Units.list} units, grid {gridOk}, unique {uniq}, tiers {tiersOk}, chain falloff named {chainOk}`))

	-- C2 stat tables equal 3.4, and B7 Coins per Ref equal 3.4 to one place
	local bad = {}
	for id, row in SPEC do
		local u = Units.get(id)
		if not u then
			table.insert(bad, `{id} missing`)
			continue
		end
		if u.cost ~= row[1] then
			table.insert(bad, `{id} buy {u.cost}`)
		end
		for tier = 1, 4 do
			local t = u.levels[tier]
			if tier > 1 and t.cost ~= row[2][tier - 1] then
				table.insert(bad, `{id} T{tier} cost {t.cost}`)
			end
			if t.damage ~= row[3][tier] or t.range ~= row[4][tier] or math.abs(t.cooldown - row[5][tier]) > 1e-9 then
				table.insert(bad, `{id} T{tier} stats`)
			end
			if traitText(t) ~= row[6][tier] then
				table.insert(bad, `{id} T{tier} trait "{traitText(t)}"`)
			end
			if row[7] then
				local _, ref, spent = measures(u, tier)
				local cpr = math.floor(spent / ref * 10 + 0.5) / 10
				if math.abs(cpr - row[7][tier]) > 0.051 then
					table.insert(bad, `{id} T{tier} coins/ref {cpr} want {row[7][tier]}`)
				end
			end
		end
	end
	table.insert(out, line(#bad == 0, "m5data/C2 stat tables", if #bad == 0 then "12 new units match 3.4, Coins per Ref too" else table.concat(bad, "; ")))

	-- C3 cost shape
	local shape = {}
	for _, u in Units.list do
		for i = 3, 4 do
			if u.levels[i].cost <= u.levels[i - 1].cost then
				table.insert(shape, u.id)
			end
		end
	end
	table.insert(out, line(#shape == 0, "m5data/C3 cost shape", if #shape == 0 then "every upgrade costs more than the last" else table.concat(shape, ", ")))

	-- C4 field limits
	local lim = {}
	local m2 = { kaen = 6, soyo = 6, iwao = 4, shizuku = 3 }
	for _, u in Units.list do
		local ok = if m2[u.id] then u.cap == m2[u.id]
			elseif u.rarity == "Legendary" then u.cap == 1
			elseif u.rarity == "Epic" then u.cap == (if u.role == "Rally" then 1 else 2)
			elseif u.rarity == "Rare" then u.cap == 3 or u.cap == 4
			else false
		if not ok then
			table.insert(lim, `{u.id} {u.cap}`)
		end
	end
	table.insert(out, line(#lim == 0, "m5data/C4 field limits", if #lim == 0 then "Legendary 1, Epic 2 (Rally 1), Rare 3 or 4, M2's four unchanged" else table.concat(lim, ", ")))

	-- C5 looks: a Look for all 16, every `on` is a body part or an earlier piece, inside the 4.1
	-- budget (kit and trim add at most 6 / 6 / 9 / 12; Commons and Rares stay at 14), no Neon.
	local UnitLooks = require(Shared.UnitLooks)
	local Looks = require(Shared.Looks)
	local BODY = {}
	for _, n in { "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart" } do
		BODY[n] = true
	end
	for _, side in { "Left", "Right" } do
		for _, part in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
			BODY[side .. part] = true
		end
	end
	local lookBad, counts = {}, {}
	for _, u in Units.list do
		local ok, l = pcall(UnitLooks.get, u.id)
		if not ok or type(l) ~= "table" then
			table.insert(lookBad, `{u.id} no look`)
			continue
		end
		local seen = {}
		for _, piece in l.pieces do
			if not BODY[piece.on] and not seen[piece.on] then
				table.insert(lookBad, `{u.id}.{piece.name} on {piece.on}`)
			end
			if piece.mat == "Neon" then
				table.insert(lookBad, `{u.id}.{piece.name} Neon`)
			end
			seen[piece.name] = true
		end
		local built = #Looks.built(l)
		local base = #Looks.built(Looks.ninja(u.name, u.element)) - #Looks.WEAPON_NAMES[u.element]
		local added = built - base
		local cap = if u.rarity == "Common" or u.rarity == "Rare" then 14 else 14 + Rarity.PIECES[u.rarity]
		if built > cap or (u.rarity ~= "Common" and added > Rarity.PIECES[u.rarity]) then
			table.insert(lookBad, `{u.id} {built} pieces (adds {added})`)
		end
		table.insert(counts, `{u.id} {built}`)
	end
	table.insert(out, line(#lookBad == 0, "m5data/C5 looks", if #lookBad == 0 then table.concat(counts, ", ") else table.concat(lookBad, "; ")))

	-- C6 strings
	local missing = {}
	local function need(key: string)
		if Strings[key] == nil then
			table.insert(missing, key)
		end
	end
	for _, u in Units.list do
		need("role." .. u.role)
		if u.rarity == "Legendary" then
			need("flavour." .. u.id)
		end
	end
	for _, r in Rarity.ORDER do
		need("rarity." .. r)
	end
	for _, c in { "NO_KOBAN", "STALE_SCROLL", "BUSY", "BAD_STATE", "EMPTY_SQUAD", "NO_STARTER", "NOT_OWNED", "DUPLICATE", "BAD_SCROLL", "ERROR" } do
		need("code." .. c)
	end
	table.insert(out, line(#missing == 0, "m5data/C6 strings", if #missing == 0 then "every role, rarity, code and flavour key" else table.concat(missing, ", ")))
	return out
end

return { api = api, checks = checks, order = { "m5data" } }
