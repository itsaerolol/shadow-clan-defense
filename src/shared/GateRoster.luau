-- The gate rows (gate-system-spec 3). Data only: tune here, never in logic.
-- cost: coins to place. hp: max HP at Level 0. add: max HP per fortify level. fortify: the first
-- fortify price (then Config.GATES.fortify.growth). rebuild: the first rebuild price.
-- power: a two number list runs from Level 0 to Level 5 in a straight line; a single number is
-- the same at every level.
local Config = require(script.Parent.Config)
local Strings = require(script.Parent.Strings)

local GateRoster = {}

GateRoster.STARTER = "clan_gate"

local function row(id, name, element, rarity, role, numbers, power)
	return {
		id = id, name = name, element = element, rarity = rarity, role = role,
		cost = numbers[1], hp = numbers[2], add = numbers[3], fortify = numbers[4], rebuild = numbers[5],
		power = power,
	}
end

-- Place cost, HP, HP per level, first fortify, first rebuild.
local PLAIN = { 150, 300, 100, 250, 300 }

GateRoster.list = {
	row("clan_gate", "Clan Gate", "None", "Common", "Plain and steady", PLAIN, {}),
	row("stake_wall", "Stake Wall", "Earth", "Common", "Shaves every hit", { 200, 380, 120, 250, 300 }, { guard = 1 }),
	row("stone_bar", "Stone Bar", "Earth", "Rare", "Shaves hits", { 350, 460, 150, 300, 380 }, { guard = { 2, 3 } }),
	row("bulwark", "Bulwark", "Earth", "Epic", "Shaves hits and mends", { 550, 540, 180, 350, 450 }, { guard = { 2, 4 }, mend = { 4, 10 }, mendDelay = 3 }),
	row("mountain_gate", "Mountain Gate", "Earth", "Legendary", "Stuns as it falls", { 850, 700, 230, 420, 560 }, { guard = { 3, 5 }, lastStand = { 2, 3.5 } }),
	row("brazier_fence", "Brazier Fence", "Fire", "Common", "Burns attackers", { 200, 280, 90, 250, 300 }, { burn = { 5, 15 }, burnTime = 2 }),
	row("spike_gate", "Spike Gate", "Fire", "Rare", "Hurts attackers", { 350, 340, 110, 300, 380 }, { thorns = { 3, 8 } }),
	row("forge_gate", "Forge Gate", "Fire", "Epic", "Burn and thorns", { 550, 400, 130, 350, 450 }, { burn = { 8, 20 }, burnTime = 2, thorns = { 3, 8 } }),
	row("dragon_kiln", "Dragon Kiln", "Fire", "Legendary", "Burns and flares", { 850, 520, 170, 420, 560 }, { burn = { 10, 24 }, burnTime = 2, flare = { 40, 120 }, flareEvery = 6 }),
	row("reed_weir", "Reed Weir", "Water", "Common", "Slows the road", { 200, 280, 90, 250, 300 }, { slow = { 0.2, 0.35 }, slowRange = 12, slowLinger = 3 }),
	row("fog_gate", "Fog Gate", "Water", "Rare", "Slows and soaks", { 350, 340, 110, 300, 380 }, { slow = { 0.25, 0.4 }, slowRange = 12, slowLinger = 3, soak = { 0.06, 0.12 } }),
	row("tide_lock", "Tide Lock", "Water", "Epic", "Heavy slow and soak", { 550, 400, 130, 350, 450 }, { slow = { 0.3, 0.45 }, slowRange = 12, slowLinger = 3, soak = { 0.1, 0.18 } }),
	row("stillwater_gate", "Stillwater Gate", "Water", "Legendary", "Its slow stays", { 850, 520, 170, 420, 560 }, { slow = { 0.35, 0.5 }, slowRange = 12, slowLinger = 3, soak = { 0.12, 0.22 }, pool = 8 }),
	row("rope_gate", "Rope Gate", "Wind", "Common", "Pushes back", { 200, 260, 80, 250, 300 }, { gust = { 9, 6 }, push = 4 }),
	row("net_gate", "Net Gate", "Wind", "Rare", "Catches a Tobi", { 350, 320, 100, 300, 380 }, { gust = { 9, 6 }, push = 4, net = { 3, 6 } }),
	row("gale_gate", "Gale Gate", "Wind", "Epic", "Pushes every row", { 550, 380, 120, 350, 450 }, { gust = { 7, 4 }, push = 6, everyRow = true }),
	row("storm_torii", "Storm Torii", "Wind", "Legendary", "Pushes and rallies", { 850, 500, 160, 420, 560 }, { gust = { 7, 4 }, push = 6, everyRow = true, rally = { 0.1, 0.2 }, rallyRange = 12 }),
}

GateRoster.byId = {}
GateRoster.POOL = {} -- the sixteen a call can give
for _, r in GateRoster.list do
	GateRoster.byId[r.id] = r
	if r.element ~= "None" then
		table.insert(GateRoster.POOL, r)
	end
end

function GateRoster.get(id: any)
	return GateRoster.byId[id]
end

-- The step each two number power is rounded to.
GateRoster.STEP = {
	guard = 1, mend = 1, lastStand = 0.1, burn = 1, thorns = 1, flare = 1, slow = 0.01, soak = 0.01,
	gust = 1, net = 1, rally = 0.01,
}

-- A gate's numbers at a fortify level.
function GateRoster.power(r: any, level: number): { [string]: any }
	local top = Config.GATES.fortify.levels
	local t = math.clamp(level or 0, 0, top) / top
	local out = {}
	for key, v in r.power do
		if type(v) == "table" then
			local step = GateRoster.STEP[key]
			out[key] = math.floor((v[1] + (v[2] - v[1]) * t) / step + 0.5) * step
		else
			out[key] = v
		end
	end
	return out
end

-- The panel's power line at a level. "" for a gate with no power.
function GateRoster.describe(r: any, level: number): string
	local p = GateRoster.power(r, level)
	local out = {}
	local function say(key: string, value: number?)
		if p[key] then
			table.insert(out, if value then Strings["gate.power." .. key]:format(value) else Strings["gate.power." .. key])
		end
	end
	local function percent(key: string): number?
		return p[key] and math.floor(p[key] * 100 + 0.5)
	end
	say("guard", p.guard)
	say("mend", p.mend)
	say("lastStand", p.lastStand)
	say("burn", p.burn)
	say("thorns", p.thorns)
	say("flare", p.flare)
	say("slow", percent("slow"))
	say("soak", percent("soak"))
	say("pool")
	say("gust", p.gust)
	say("net", p.net)
	say("rally", percent("rally"))
	return table.concat(out, " ")
end

return GateRoster
