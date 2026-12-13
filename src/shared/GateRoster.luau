-- The gate rows (gate-system-spec 3). Data only: tune here, never in logic.
-- cost: coins to place. hp: max HP at Level 0. add: max HP per fortify level. fortify: the first
-- fortify price (then Config.GATES.fortify.growth). rebuild: the first rebuild price.
-- S1 ships the plain starter; the sixteen element gates come with the data slice.
local GateRoster = {}

GateRoster.STARTER = "clan_gate"

GateRoster.list = {
	{ id = "clan_gate", name = "Clan Gate", element = "None", rarity = "Common", role = "Plain and steady", cost = 150, hp = 300, add = 100, fortify = 250, rebuild = 300, power = {} },
}

GateRoster.byId = {}
for _, row in GateRoster.list do
	GateRoster.byId[row.id] = row
end

function GateRoster.get(id: any)
	return GateRoster.byId[id]
end

return GateRoster
